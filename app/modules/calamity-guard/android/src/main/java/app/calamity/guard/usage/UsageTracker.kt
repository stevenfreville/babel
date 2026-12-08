package app.calamity.guard.usage

import android.app.usage.UsageEvents
import android.app.usage.UsageStats
import android.app.usage.UsageStatsManager
import android.content.Context
import android.os.Build
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Single source of truth for querying per-app foreground time from the OS.
 *
 * Uses `UsageStatsManager.queryUsageStats(...)` — the same aggregated API
 * that powers Android's Digital Wellbeing. This replaces an earlier
 * event-parsing approach (`queryEvents` + manual RESUMED/PAUSED session
 * reconstruction) that drifted from DW because Android unreliably drops
 * ACTIVITY_PAUSED events on app switches, task-switcher navigation, OEM
 * launchers, split-screen, and PIP. The old parser left phantom open
 * sessions credited with trailing time until end-of-stream, silently
 * killing fries from usage that never happened.
 *
 * On API 29+ we read `totalTimeVisible` (falling back to
 * `totalTimeInForeground` below Q). DW uses the visible value, which
 * includes PIP and background-audio visibility.
 *
 * ── INTERVAL_DAILY vs INTERVAL_BEST ───────────────────────────────────
 * `IntervalStats` daily-bucket rotation is lazy and tied to system
 * events, not wall-clock midnight. In the first few hours after midnight
 * on some devices, the daily bucket hasn't rotated yet — yesterday's
 * bucket is still live (absorbing post-midnight foreground time) and
 * today's bucket is empty. Effect: `queryUsageStats(INTERVAL_DAILY, ...)`
 * for today returns 0 while yesterday's total continues to grow.
 *
 * Fix: when the query window is short (< 23h), widen the query 6h back
 * and use `INTERVAL_BEST`, which returns sub-day buckets (hourly-ish)
 * that rotate at hour boundaries. We then filter buckets by
 * `firstTimeStamp >= originalStartTime - 60s` so only post-midnight
 * sub-buckets are counted. This preserves DW parity for mid-day and
 * historic queries (which still use INTERVAL_DAILY) while correctly
 * handling the post-midnight window.
 *
 * Golden rule #1: "Digital Wellbeing is ground truth." If our per-app
 * number doesn't match Android Settings, we're wrong.
 */
object UsageTracker {

    // Clock-jitter slack: a bucket whose firstTimeStamp is a few seconds
    // before the requested startTime is still considered in-window.
    private const val BUCKET_START_SLACK_MS = 60L * 1000
    private const val DAY_MS = 24L * 60 * 60 * 1000

    // Switch to INTERVAL_BEST when the requested window is shorter than this.
    // 23h is safe: a true 24h "historic day" query stays on INTERVAL_DAILY
    // for DW parity, but any today-query (which has endTime clamped to now)
    // falls into the INTERVAL_BEST path.
    private const val SHORT_WINDOW_THRESHOLD_MS = 23L * 60 * 60 * 1000

    // How far to widen the start of a short-window query when using
    // INTERVAL_BEST. 6h ensures we capture the 18:00-midnight sub-buckets
    // that were rotating around the midnight boundary even when the
    // requested window is only a few minutes into the new day.
    private const val BEST_WINDOW_BACKFILL_MS = 6L * 60 * 60 * 1000

    // Toggle the queryEvents-based fallback that fires when both
    // INTERVAL_BEST and INTERVAL_DAILY return empty for a short window.
    // Set to `false` to revert to bucket-only behavior. See
    // `UsageEventsReconstructor` for the why and the safety scope.
    const val ENABLE_EVENTS_FALLBACK = true

    // Verbose per-row + per-event logcat tracing. FORENSICS ONLY — none of it
    // feeds a returned number, so flipping it changes what we print and nothing
    // we measure.
    //
    // Off in shipped builds because the cost scales with the query window, not
    // with the answer. `logEventsDiagnostic` walks the ENTIRE UsageEvents log
    // for the window one event at a time, and the per-bucket lines format two
    // timestamps each through a shared SimpleDateFormat. A filtered today-query
    // barely notices; `getTopUsedApps` hands the same code a 7-day UNFILTERED
    // window, so it pays tens of thousands of event iterations and a log line
    // per bucket per day to print a summary nobody reads in production.
    //
    // Turn on when investigating a DW-parity gap or a bucket-straddle report,
    // then turn it back off. `const val` keeps the compiler free to drop the
    // branch and the string-building lambda entirely when it's false.
    private const val ENABLE_VERBOSE_TRACE = false

    private const val TAG = "UsageTracker"
    private val ISO = SimpleDateFormat("yyyy-MM-dd HH:mm:ss.SSS", Locale.getDefault())
    private fun fmt(ms: Long): String = if (ms <= 0) "—" else ISO.format(Date(ms))

    /** Per-row trace. The lambda (and its string concat) only runs when enabled. */
    private inline fun trace(msg: () -> String) {
        if (ENABLE_VERBOSE_TRACE) Log.i(TAG, msg())
    }

    // Build probe — fires once when the singleton is first touched. Lets us
    // confirm from logcat whether the running APK actually contains this
    // build of UsageTracker (vs. a stale Gradle-cached version).
    init {
        Log.i(TAG, "build=trace-gated-v2  ENABLE_EVENTS_FALLBACK=$ENABLE_EVENTS_FALLBACK  ENABLE_VERBOSE_TRACE=$ENABLE_VERBOSE_TRACE")
    }

    /**
     * Query the OS for per-app foreground time aggregated over [startTime, endTime].
     *
     * @param context        Android context (for accessing UsageStatsManager)
     * @param startTime      Start of the measurement window (epoch ms).
     * @param endTime        End of the measurement window (epoch ms).
     * @param filterPackages If non-null, only these packages are returned.
     * @return Map of packageName → total foreground time in milliseconds.
     */
    fun queryDailyTotals(
        context: Context,
        startTime: Long,
        endTime: Long,
        filterPackages: Set<String>? = null
    ): Map<String, Long> {
        val now = System.currentTimeMillis()
        val windowMs = endTime - startTime

        // Negative window means the caller handed us bogus inputs (clock
        // moved backwards, DST edge at midnight, TZ change). Refuse rather
        // than run a DAILY query with startTime > endTime, which is UB on
        // the OS side.
        if (windowMs < 0) {
            Log.w(TAG, "queryDailyTotals: negative window — endTime=${fmt(endTime)} < startTime=${fmt(startTime)}, returning empty")
            return emptyMap()
        }

        val useBest = windowMs < SHORT_WINDOW_THRESHOLD_MS

        // Project rule: `queryEvents` (reconstructor fallback + diagnostic)
        // is today-only. Historical day queries must stay on pure
        // `queryUsageStats` buckets — an empty bucket on a past day becomes
        // 0m for that day, never an events-reconstructed number.
        val startOfTodayMs = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val isTodayQuery = endTime > startOfTodayMs

        Log.i(TAG, "── queryDailyTotals ──")
        Log.i(TAG, "  now      = ${fmt(now)}")
        Log.i(TAG, "  startTime= ${fmt(startTime)}")
        Log.i(TAG, "  endTime  = ${fmt(endTime)}")
        Log.i(TAG, "  window   = ${windowMs / 60_000}m  useBest=$useBest  isToday=$isTodayQuery  filter=${filterPackages?.size ?: "all"}")

        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
        if (usm == null) {
            Log.w(TAG, "  UsageStatsManager unavailable")
            return emptyMap()
        }

        var totals = if (useBest) {
            val bestTotals = queryWithIntervalBest(usm, startTime, endTime, filterPackages)
            // Some OEMs (older MIUI, EMUI, pre-OneUI 4) ship a broken
            // INTERVAL_BEST that returns no buckets for short windows.
            // When BEST yields nothing on a window that should contain
            // real data (> 5 min since midnight), fall back to
            // INTERVAL_DAILY. DAILY is less precise around midnight but
            // non-zero data beats a silent zero that freezes the time bar.
            if (bestTotals.isEmpty() && windowMs > 5L * 60 * 1000) {
                Log.w(TAG, "  [BEST] empty — falling back to INTERVAL_DAILY (OEM workaround)")
                queryWithIntervalDaily(usm, startTime, endTime, filterPackages, isTodayQuery)
            } else {
                bestTotals
            }
        } else {
            queryWithIntervalDaily(usm, startTime, endTime, filterPackages, isTodayQuery)
        }

        // Post-midnight bucket-straddle fallback. Observed on Pixel (and
        // confirmed in field logs): the daily/best buckets that contain
        // post-midnight tracked-app usage have firstTimeStamp from the
        // PREVIOUS evening — the OS extends an open bucket across midnight
        // rather than rotating. Both BEST and DAILY filters reject those as
        // "early", so totals come back empty even though the user is actively
        // on a tracked app and Digital Wellbeing displays the time correctly.
        // Reconstruction lives in `UsageEventsReconstructor` — toggle via
        // `ENABLE_EVENTS_FALLBACK` to A/B test or revert.
        if (ENABLE_EVENTS_FALLBACK
            && isTodayQuery
            && totals.isEmpty()
            && filterPackages != null
            && filterPackages.isNotEmpty()
            && windowMs in 1..SHORT_WINDOW_THRESHOLD_MS
        ) {
            Log.w(TAG, "  [BUCKETS] all paths empty — delegating to UsageEventsReconstructor")
            totals = UsageEventsReconstructor.reconstruct(usm, startTime, endTime, filterPackages)
        }

        Log.i(TAG, "  TOTALS: ${if (totals.isEmpty()) "(empty)" else totals.entries.joinToString { "${it.key}=${it.value / 60_000}m" }}")

        // Diagnostic: parallel queryEvents scan to confirm the OS has data
        // for this window even if buckets don't. Today-only, matching the
        // events-fallback rule above — historical queries must not touch
        // `queryEvents` at all. Costs a full event walk, so it is behind
        // ENABLE_VERBOSE_TRACE; `totals` above is already final either way.

        if (ENABLE_VERBOSE_TRACE && isTodayQuery) {
            logEventsDiagnostic(usm, startTime, endTime, filterPackages)
        }

        return totals
    }

    /**
     * INTERVAL_BEST path — used for short windows (today queries).
     *
     * Widens the OS query range 6h before `startTime` so sub-day buckets
     * that straddle midnight are visible. Filters out anything with
     * `firstTimeStamp < startTime - 60s`, then sums remaining bucket
     * `totalTimeVisible`/`totalTimeInForeground` values per package.
     *
     * We sum (rather than max) because INTERVAL_BEST returns non-overlapping
     * sub-day buckets — different time ranges for the same package must all
     * contribute.
     */
    private fun queryWithIntervalBest(
        usm: UsageStatsManager,
        startTime: Long,
        endTime: Long,
        filterPackages: Set<String>?
    ): Map<String, Long> {
        val queryStart = startTime - BEST_WINDOW_BACKFILL_MS
        val queryEnd = endTime
        val filterMinStart = startTime - BUCKET_START_SLACK_MS
        val filterMaxStart = endTime + BUCKET_START_SLACK_MS

        val rows = try {
            usm.queryUsageStats(UsageStatsManager.INTERVAL_BEST, queryStart, queryEnd)
        } catch (e: Exception) {
            Log.w(TAG, "  [BEST] queryUsageStats threw: ${e.message}")
            return emptyMap()
        } ?: run {
            Log.w(TAG, "  [BEST] queryUsageStats returned null")
            return emptyMap()
        }

        Log.i(TAG, "  [BEST] rawBuckets=${rows.size} queryStart=${fmt(queryStart)} filterMinStart=${fmt(filterMinStart)}")

        val totals = HashMap<String, Long>()
        var accepted = 0
        var rejectedEarly = 0
        var rejectedLate = 0
        var rejectedZero = 0
        var rejectedFilter = 0

        for (stats in rows) {
            val pkg = stats.packageName ?: continue
            if (filterPackages != null && pkg !in filterPackages) {
                rejectedFilter++
                continue
            }

            if (stats.firstTimeStamp < filterMinStart) {
                rejectedEarly++
                trace { "  [BEST REJECT early] $pkg first=${fmt(stats.firstTimeStamp)} last=${fmt(stats.lastTimeStamp)}" }
                continue
            }
            if (stats.firstTimeStamp > filterMaxStart) {
                rejectedLate++
                continue
            }

            val ms = bucketMs(stats, isTodayQuery = true)
            if (ms <= 0) {
                rejectedZero++
                continue
            }

            trace { "  [BEST ACCEPT] $pkg first=${fmt(stats.firstTimeStamp)} last=${fmt(stats.lastTimeStamp)} → ${ms}ms (${ms / 60_000}m)" }
            accepted++
            totals[pkg] = (totals[pkg] ?: 0L) + ms
        }

        Log.i(TAG, "  [BEST] counts: accepted=$accepted rejectEarly=$rejectedEarly rejectLate=$rejectedLate rejectZero=$rejectedZero rejectFilter=$rejectedFilter")
        return totals
    }

    /**
     * INTERVAL_DAILY path — used for historic / full-day queries where DW
     * parity matters most. Matches the previous behavior: per (package, dayId)
     * keep the MAX across buckets (some OEMs return duplicate rows for the
     * same day), then sum per package across days.
     */
    private fun queryWithIntervalDaily(
        usm: UsageStatsManager,
        startTime: Long,
        endTime: Long,
        filterPackages: Set<String>?,
        isTodayQuery: Boolean,
    ): Map<String, Long> {
        val rows = try {
            usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, startTime, endTime)
        } catch (e: Exception) {
            Log.w(TAG, "  [DAILY] queryUsageStats threw: ${e.message}")
            return emptyMap()
        } ?: run {
            Log.w(TAG, "  [DAILY] queryUsageStats returned null")
            return emptyMap()
        }

        Log.i(TAG, "  [DAILY] rawBuckets=${rows.size}")

        val minBucketStart = startTime - BUCKET_START_SLACK_MS
        val bestPerDay = HashMap<Pair<String, Long>, Long>()
        val naiveSumPerPkg = HashMap<String, Long>()
        val visibleSumPerPkg = HashMap<String, Long>()
        val fgSumPerPkg = HashMap<String, Long>()
        val bucketCountPerPkg = HashMap<String, Int>()
        var accepted = 0
        var rejectedEarly = 0
        var rejectedZero = 0
        var rejectedFilter = 0

        for (stats in rows) {
            val pkg = stats.packageName ?: continue
            if (filterPackages != null && pkg !in filterPackages) {
                rejectedFilter++
                continue
            }

            val visibleMs = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) stats.totalTimeVisible else 0L
            val fgMs = stats.totalTimeInForeground

            if (stats.firstTimeStamp < minBucketStart) {
                trace { "  [DAILY REJECT early] $pkg first=${fmt(stats.firstTimeStamp)} last=${fmt(stats.lastTimeStamp)} visible=${visibleMs / 60_000}m fg=${fgMs / 60_000}m" }
                rejectedEarly++
                continue
            }

            val ms = bucketMs(stats, isTodayQuery)
            if (ms <= 0) {
                rejectedZero++
                continue
            }

            val dayId = stats.firstTimeStamp / DAY_MS
            trace { "  [DAILY ACCEPT] $pkg dayId=$dayId first=${fmt(stats.firstTimeStamp)} last=${fmt(stats.lastTimeStamp)} visible=${visibleMs / 60_000}m(${visibleMs}ms) fg=${fgMs / 60_000}m(${fgMs}ms) pick=${ms / 60_000}m (today=$isTodayQuery)" }
            accepted++

            val key = pkg to dayId
            bestPerDay[key] = maxOf(bestPerDay[key] ?: 0L, ms)
            naiveSumPerPkg[pkg] = (naiveSumPerPkg[pkg] ?: 0L) + ms
            visibleSumPerPkg[pkg] = (visibleSumPerPkg[pkg] ?: 0L) + visibleMs
            fgSumPerPkg[pkg] = (fgSumPerPkg[pkg] ?: 0L) + fgMs
            bucketCountPerPkg[pkg] = (bucketCountPerPkg[pkg] ?: 0) + 1
        }

        val totals = HashMap<String, Long>()
        for ((key, ms) in bestPerDay) {
            totals[key.first] = (totals[key.first] ?: 0L) + ms
        }

        Log.i(TAG, "  [DAILY] counts: accepted=$accepted rejectEarly=$rejectedEarly rejectZero=$rejectedZero rejectFilter=$rejectedFilter")

        // DW-parity diagnostic: show MAX-per-day (what we return) vs naive SUM
        // (what DW likely does if the OS shards sub-day), plus the separate
        // visible/fg sums. A gap between maxPerDay and naiveSum => multi-shard
        // under-count. A gap between visibleSum and fgSum => the max() pick
        // in bucketMs is changing the number.
        if (ENABLE_VERBOSE_TRACE && bucketCountPerPkg.isNotEmpty()) {
            Log.i(TAG, "  [DAILY DW-parity]")
            for ((pkg, count) in bucketCountPerPkg) {
                val maxPerDay = totals[pkg] ?: 0L
                val naive = naiveSumPerPkg[pkg] ?: 0L
                val visSum = visibleSumPerPkg[pkg] ?: 0L
                val fgSum = fgSumPerPkg[pkg] ?: 0L
                Log.i(TAG, "    $pkg buckets=$count  maxPerDay=${maxPerDay / 60_000}m  naiveSum=${naive / 60_000}m  visSum=${visSum / 60_000}m  fgSum=${fgSum / 60_000}m")
            }
        }
        return totals
    }

    /**
     * Pick the usage-ms value from a UsageStats bucket.
     *
     * `totalTimeVisible` is the number, on every path. It is what Digital
     * Wellbeing shows (this file's golden rule #1), it already includes PiP and
     * background-audio visibility, and it is computed from window-visibility
     * callbacks rather than the RESUMED/PAUSED event stream — so it does not
     * inherit the dropped-PAUSE problem. Pre-API 29 has no such field, so those
     * devices necessarily read `totalTimeInForeground`.
     *
     * `totalTimeInForeground` is consulted on the today path ONLY when
     * `visible` is 0, i.e. when the OEM did not populate the field at all. That
     * is the case the old `max(visible, fg)` was really protecting against, and
     * it is the only case where `fg` is the better of two answers.
     *
     * Why the `max` had to go. `fg` inflates badly on apps whose PAUSE events
     * the OS misses (nested sub-activities, deep links, screen-off mid-session):
     * a single field bucket read DW=12m against fg=1160m. Under `max` that
     * inflated value won, and for a TRACKED app it then flowed into
     * `UsageOracle`'s monotonic floor (`max(prev, prev + eventsDelta, bucket)`),
     * which by design never revises downward and is persisted across process
     * death. One bad bucket therefore emptied the bar for the rest of the day
     * and collapsed the fry — the exact failure this whole file was written to
     * replace (see the header: the old event parser "silently killed fries from
     * usage that never happened"), and a direct violation of Golden Rule 2,
     * "death must never be caused by measurement error."
     *
     * The `max` carried a safety argument — "V2's high-water floor +
     * events-since-snapshot guard against fg-inflation" — that has not been true
     * since V2 was replaced by the oracle. The oracle is a floor, not a guard:
     * it can only raise the number. Nothing downstream can walk an inflated
     * bucket back, so the clamp has to live here, at the source.
     *
     * Choosing `visible` over a larger `fg` can under-count on a quirky OEM.
     * That is the correct direction to fail: Golden Rule 2, "when in doubt,
     * under-count."
     *
     * `isTodayQuery` is kept as-is and still gates the fallback, so the
     * historical path (yesterday, weekly strip, monthly calendar) stays exactly
     * what it was — `visible` only, DW-parity, an unpopulated bucket reading as
     * "no data" rather than being rescued by a field known to inflate. Note the
     * flag means "the window ENDS today", not "the window IS today", so
     * `getTopUsedApps`' 7-day range takes the today branch; harmless now that
     * both branches prefer `visible`.
     */
    private fun bucketMs(stats: UsageStats, isTodayQuery: Boolean): Long {
        val fgMs = stats.totalTimeInForeground
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return fgMs
        val visibleMs = stats.totalTimeVisible
        if (!isTodayQuery) return visibleMs
        return if (visibleMs > 0L) visibleMs else fgMs
    }

    private fun logEventsDiagnostic(
        usm: UsageStatsManager,
        startTime: Long,
        endTime: Long,
        filterPackages: Set<String>?
    ) {
        try {
            val events = usm.queryEvents(startTime, endTime)
            var resumed = 0; var paused = 0; var stopped = 0; var screenOn = 0; var screenOff = 0; var other = 0
            var firstEventTs = 0L; var lastEventTs = 0L
            val firstResumedByPkg = HashMap<String, Long>()
            val lastEventByPkg = HashMap<String, Long>()
            // Distinct activity classes seen per tracked package, and how often
            // `className` came back null. Both walkers identify a foreground
            // session by (package, ACTIVITY CLASS), so these two numbers are
            // the ONLY confirmation that the identity they rely on actually
            // exists on this device:
            //   - `activities=1` for an app the user navigates around means the
            //     class adds nothing there and a late STOPPED is
            //     indistinguishable from a real close.
            //   - `nullClass>0` means this OEM does not populate the field, so
            //     `EventsWalker` is running in its no-close fallback and only
            //     RESUMED / screen-off are ending sessions.
            val classesByPkg = HashMap<String, LinkedHashSet<String>>()
            val nullClassByPkg = HashMap<String, Int>()
            val e = UsageEvents.Event()
            while (events.hasNextEvent()) {
                events.getNextEvent(e)
                if (firstEventTs == 0L) firstEventTs = e.timeStamp
                lastEventTs = e.timeStamp
                if (e.eventType == UsageEvents.Event.ACTIVITY_RESUMED ||
                    e.eventType == UsageEvents.Event.ACTIVITY_PAUSED ||
                    e.eventType == UsageEvents.Event.ACTIVITY_STOPPED
                ) {
                    val actPkg = e.packageName
                    if (actPkg != null && (filterPackages == null || actPkg in filterPackages)) {
                        val cls = e.className
                        if (cls == null) {
                            nullClassByPkg[actPkg] = (nullClassByPkg[actPkg] ?: 0) + 1
                        } else {
                            classesByPkg.getOrPut(actPkg) { LinkedHashSet() }
                                .add(cls.substringAfterLast('.'))
                        }
                    }
                }
                when (e.eventType) {
                    UsageEvents.Event.ACTIVITY_RESUMED -> {
                        resumed++
                        val pkg = e.packageName ?: ""
                        if (pkg.isNotEmpty() && !firstResumedByPkg.containsKey(pkg)) {
                            firstResumedByPkg[pkg] = e.timeStamp
                        }
                        lastEventByPkg[pkg] = e.timeStamp
                    }
                    UsageEvents.Event.ACTIVITY_PAUSED -> { paused++; lastEventByPkg[e.packageName ?: ""] = e.timeStamp }
                    UsageEvents.Event.ACTIVITY_STOPPED -> { stopped++; lastEventByPkg[e.packageName ?: ""] = e.timeStamp }
                    UsageEvents.Event.SCREEN_INTERACTIVE -> screenOn++
                    UsageEvents.Event.SCREEN_NON_INTERACTIVE -> screenOff++
                    else -> other++
                }
            }
            Log.i(TAG, "  events: total=${resumed + paused + stopped + screenOn + screenOff + other} resumed=$resumed paused=$paused stopped=$stopped screenOn=$screenOn screenOff=$screenOff other=$other")
            Log.i(TAG, "  events span: first=${fmt(firstEventTs)} last=${fmt(lastEventTs)}")
            if (filterPackages != null) {
                for (pkg in filterPackages) {
                    val firstRes = firstResumedByPkg[pkg] ?: 0L
                    val lastAny = lastEventByPkg[pkg] ?: 0L
                    if (firstRes > 0 || lastAny > 0) {
                        val classes = classesByPkg[pkg]
                        val nulls = nullClassByPkg[pkg] ?: 0
                        val sample = classes?.take(8)?.joinToString(",") ?: ""
                        Log.i(
                            TAG,
                            "    $pkg firstResumed=${fmt(firstRes)} lastEvent=${fmt(lastAny)} " +
                                "activities=${classes?.size ?: 0}" +
                                (if (nulls > 0) " nullClass=$nulls" else "") +
                                (if (sample.isNotEmpty()) " [$sample]" else "")
                        )
                    }
                }
            }
        } catch (e: Exception) {
            Log.w(TAG, "  queryEvents diagnostic failed: ${e.message}")
        }
    }
}
