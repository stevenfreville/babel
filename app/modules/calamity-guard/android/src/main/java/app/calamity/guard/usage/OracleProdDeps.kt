package app.calamity.guard.usage

import android.app.KeyguardManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.os.PowerManager
import android.util.Log
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

/**
 * Production wiring for the oracle. Keeps the oracle core (`UsageOracle`,
 * `EventsWalker`) free of Android dependencies by isolating `UsageStats*`
 * and `PowerManager` behind the interfaces declared in `UsageOracle.kt`.
 *
 * Repris d'Unfried (expo-app-blocker/oracle) le 8 décembre 2026, sans les
 * journées passées ni la base SQLite : la sauvegarde est dans GuardStore.
 */

// ── Clock ───────────────────────────────────────────────────────────────

/**
 * Wall clock backed by `System.currentTimeMillis` and `java.util.Calendar`
 * in the device's default locale / timezone. Matches the existing
 * `midnightEpochMs()` helper in `AppBlockerService`.
 */
class DefaultOracleClock : OracleClock {
    override fun nowMs(): Long = System.currentTimeMillis()

    override fun localMidnightMs(nowMs: Long): Long {
        // `Calendar.getInstance()` (locale default) is CORRECT here and is
        // deliberately not pinned like the formatter below: zeroing the
        // time-of-day fields truncates to the start of the local day in any
        // calendar system, so a Buddhist or Islamic calendar yields the same
        // instant. Only the rendered STRING is era- and digit-sensitive.
        val cal = Calendar.getInstance()
        cal.timeInMillis = nowMs
        cal.set(Calendar.HOUR_OF_DAY, 0)
        cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0)
        cal.set(Calendar.MILLISECOND, 0)
        return cal.timeInMillis
    }

    override fun localDateYmd(nowMs: Long): String {
        // `YYYY-MM-DD` in the device TIME ZONE but always the proleptic
        // Gregorian calendar with ASCII digits — `Locale.US`, never
        // `Locale.getDefault()`. This value rides out to JS as
        // `OracleSnapshot.dateYmd` and is compared byte-for-byte against
        // `getTodayDate()` there (`getOracleTrackedTotalSeconds` in
        // TodayUsageService.ts), which builds its string from
        // `getFullYear()/getMonth()/getDate()` and is therefore always
        // Gregorian/ASCII. A locale-derived formatter would emit the Buddhist
        // year on `th`, or Arabic-Indic digits on `ar`/`fa`, and the snapshot
        // would then read as permanently stale-from-another-day: every display
        // read would fall through to a force-tick and the heal's full-bar
        // deficit clamp would fail open for good. Same rule, same reason as
        // `UsageDatabase.todayDate()`.
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        return sdf.format(Date(nowMs))
    }
}

// ── OS ──────────────────────────────────────────────────────────────────

/**
 * `OracleOs` implementation that wraps `UsageStatsManager`. Sources:
 *   - Events walk → `queryEvents` + `EventsWalker`
 *   - Bucket query → `UsageTracker.queryDailyTotals` (preserved from V1,
 *     today-only window). Past days do not use it: see [walkPastDay].
 *   - Midnight foreground snapshot → 6h lookback walk (see plan §"Midnight
 *     crossover" — extended from the old 1h lookback to catch overnight
 *     Instagram sessions that straddle midnight). It carries no activity
 *     class: the walker reads that as "close on the package", which is the
 *     right call for a session whose opening RESUMED was yesterday.
 *   - User-active probe → `PowerManager.isInteractive` + keyguard state.
 */
class UsageStatsOracleOs(private val context: Context) : OracleOs {

    companion object {
        private const val TAG = "UsageStatsOracleOs"
        /** Extended vs. V2's 1h lookback — overnight sessions are the point. */
        private const val MIDNIGHT_LOOKBACK_MS = 6L * 3600 * 1000
    }

    override fun walkEvents(
        from: Long,
        to: Long,
        openSessionAtStart: OpenSession?,
        trackedPkgs: Set<String>,
    ): EventsWalker.WalkResult {
        if (to <= from) {
            return EventsWalker.WalkResult(
                perPkgDeltaMs = emptyMap(),
                openSessionAtEnd = openSessionAtStart?.takeIf { it.pkg in trackedPkgs },
            )
        }
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return EventsWalker.WalkResult(emptyMap(), openSessionAtStart?.takeIf { it.pkg in trackedPkgs })

        // Read a little before `from` so a PAUSED in the previous tick still
        // marks its STOPPED here as stale. The walker never credits it.
        val cursor = try {
            usm.queryEvents(from - EventsWalker.STALE_STOP_LOOKBACK_MS, to)
        } catch (e: Exception) {
            Log.w(TAG, "walkEvents queryEvents threw: ${e.message}")
            return EventsWalker.WalkResult(emptyMap(), openSessionAtStart?.takeIf { it.pkg in trackedPkgs })
        }

        return EventsWalker.walk(
            from = from,
            to = to,
            openSessionAtStart = openSessionAtStart,
            events = UsageEventsIterator(cursor),
            trackedPkgs = trackedPkgs,
            isUserActive = isUserActive(context),
        )
    }

    override fun queryBucketMs(
        midnightMs: Long,
        nowMs: Long,
        trackedPkgs: Set<String>,
    ): Map<String, Long> {
        if (trackedPkgs.isEmpty() || nowMs <= midnightMs) return emptyMap()
        return try {
            UsageTracker.queryDailyTotals(context, midnightMs, nowMs, trackedPkgs)
        } catch (e: Exception) {
            Log.w(TAG, "queryBucketMs threw: ${e.message}")
            emptyMap()
        }
    }

    override fun snapshotMidnightForeground(
        midnightMs: Long,
        trackedPkgs: Set<String>,
    ): OpenSession? {
        if (trackedPkgs.isEmpty()) return null
        val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as? UsageStatsManager
            ?: return null

        val lookbackStart = midnightMs - MIDNIGHT_LOOKBACK_MS
        val cursor = try {
            usm.queryEvents(lookbackStart, midnightMs)
        } catch (e: Exception) {
            Log.w(TAG, "snapshotMidnightForeground queryEvents threw: ${e.message}")
            return null
        }

        // Same (pkg, class) rule as `EventsWalker` — and for the same reason.
        // A package-only close here reads the late `STOPPED` of the activity
        // the user navigated AWAY from as "nothing is foreground", so an
        // overnight session that crossed midnight one screen deep into the app
        // was not carried into the new day at all.
        //
        // The ONE deliberate difference: when a class cannot be compared this
        // walk still CLOSES, where `EventsWalker` deliberately does not. What
        // this returns is seeded open at midnight and credited from 00:00, so
        // a missed close costs a whole night here against a transition
        // animation there. Different blast radius, different default. Both
        // classes also come from the same live event stream here (no restored
        // session, so no structural null), which makes a null genuinely
        // suspicious rather than expected.
        var currentPkg: String? = null
        var currentClass: String? = null
        val event = UsageEvents.Event()
        while (cursor.hasNextEvent()) {
            cursor.getNextEvent(event)
            when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    currentPkg = event.packageName
                    currentClass = event.className
                }
                UsageEvents.Event.ACTIVITY_PAUSED,
                UsageEvents.Event.ACTIVITY_STOPPED -> {
                    val classMatches = event.className == null ||
                        currentClass == null ||
                        event.className == currentClass
                    if (event.packageName == currentPkg && classMatches) {
                        currentPkg = null
                        currentClass = null
                    }
                }
                UsageEvents.Event.SCREEN_NON_INTERACTIVE -> {
                    currentPkg = null
                    currentClass = null
                }
            }
        }

        val pkg = currentPkg?.takeIf { it in trackedPkgs } ?: return null
        // Seed the carried session at midnight — the next tick will credit
        // from `max(startMs, from) = midnightMs` onward (case 1 in the
        // walker), which is exactly "credit from 00:00 of the new day".
        return OpenSession(pkg = pkg, startMs = midnightMs)
    }

    private fun isUserActive(context: Context): Boolean {
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        val interactive = pm?.isInteractive ?: false
        val locked = km?.isKeyguardLocked ?: false
        return interactive && !locked
    }
}

/**
 * Adapts `UsageEvents` (Android's Iterator-ish cursor) to a regular
 * `Iterator<WalkEvent>`. One-shot — the walker consumes it in a single
 * pass and we discard the cursor immediately after. Internal because the
 * block overlay's foreground detection feeds the same events through
 * `EventsWalker.lastForeground`.
 */
internal class UsageEventsIterator(
    private val cursor: UsageEvents,
) : Iterator<EventsWalker.WalkEvent> {

    private val scratch = UsageEvents.Event()
    private var peeked: EventsWalker.WalkEvent? = null
    private var exhausted = false

    override fun hasNext(): Boolean {
        if (peeked != null) return true
        if (exhausted) return false
        advance()
        return peeked != null
    }

    override fun next(): EventsWalker.WalkEvent {
        if (!hasNext()) throw NoSuchElementException()
        val out = peeked!!
        peeked = null
        return out
    }

    private fun advance() {
        while (cursor.hasNextEvent()) {
            cursor.getNextEvent(scratch)
            val type = scratch.eventType
            // Skip events the walker ignores anyway so we don't allocate
            // junk WalkEvent objects for every CONFIGURATION_CHANGE /
            // KEYGUARD_* event in a big window.
            if (type != EventsWalker.EventType.ACTIVITY_RESUMED &&
                type != EventsWalker.EventType.ACTIVITY_PAUSED &&
                type != EventsWalker.EventType.ACTIVITY_STOPPED &&
                type != EventsWalker.EventType.SCREEN_NON_INTERACTIVE
            ) continue
            peeked = EventsWalker.WalkEvent(
                type = type,
                pkg = scratch.packageName,
                timestampMs = scratch.timeStamp,
                // The activity, not just the app. Without it the walker
                // cannot tell the late `STOPPED` of the screen the user just
                // left from a close of the screen they are looking at now —
                // see `EventsWalker`'s KDoc. Platform type: `getClassName()`
                // is documented non-null for ACTIVITY_* events but carries no
                // annotation, and the walker treats null as "cannot compare".
                className = scratch.className,
            )
            return
        }
        exhausted = true
    }
}
