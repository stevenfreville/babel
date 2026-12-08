package app.calamity.guard.usage

import android.util.Log
import java.util.concurrent.CopyOnWriteArrayList

/**
 * Android Oracle — single in-memory state machine that owns today's
 * per-package usage. See `docs/ANDROID_ORACLE_PLAN.md`.
 *
 * Threading:
 *   - `tick()`, `bootstrap()`, and `setTrackedPkgs()` are serialized behind
 *     an internal lock. Concurrent callers block until the in-flight
 *     operation completes; a KISS coalesce keeps the second call from
 *     re-walking events when the clock hasn't advanced meaningfully.
 *   - `getUsageTodaySync()` is lock-free: reads the `@Volatile` snapshot
 *     written at the end of the last successful tick. Safe for 1.5 s
 *     protect-mode polls and JS foreground polls that must never block.
 *
 * Writers:
 *   - Only `tick()`, `bootstrap()`, and `setTrackedPkgs()` mutate `state`
 *     and `snapshot`.
 *   - `setTrackedPkgs()` returns the per-pkg usage seconds of any dropped
 *     pkgs so the caller can fold them into `daily_state.time_added_seconds`
 *     (see Phase-4 `removeTrackedAppAndRebalance`).
 *
 * Resume vs. rebuild on cold start:
 *   - `date == today` && `lastTickMs > 0` → INCREMENTAL_RESUME. Walks events
 *     from the persisted tick to now.
 *   - Anything else (wrong date, null/zero `lastTickMs` from a JS reset,
 *     unreadable row) → FULL_REBUILD. Walks events from midnight, takes
 *     `max(bucket, events)` per pkg.
 *
 * A resumed oracle NEVER re-walks the day, and one case makes that load-bearing
 * rather than incidental. A tick taken WITHOUT usage-stats permission still
 * commits: `walkEvents` and `queryBucketMs` are each wrapped in `runCatching`
 * and degrade to empty, so the state persists as `date = today`,
 * `lastTickMs > 0`, `usage = {}`. That satisfies `canResume`, so when the user
 * grants permission later — the `baselineSeedPending` path, where onboarding
 * finished before the grant — every subsequent bootstrap resumes from the empty
 * map instead of rebuilding, and the pre-grant part of the day can only reach
 * `usage` through `queryBucketMs`.
 *
 * That is SAFE because `UsageTracker.queryDailyTotals` does not stop at the
 * buckets: on a today-window whose bucket paths all come back empty it
 * delegates to `UsageEventsReconstructor`, which walks `queryEvents` from
 * midnight. So the seed still sees the whole day. **Do not weaken or narrow
 * that fallback without giving the seed path its own rebuild** — it is the only
 * thing standing between a deferred permission grant and a fry seeded at 0 that
 * the next bucket flush then drains. The residual is a bucket that comes back
 * non-empty but SHORT (an un-flushed in-progress bucket), where the
 * reconstructor's `isEmpty()` gate keeps it from running: the seed under-reads
 * by roughly the open session, and the bar dips by that much when the bucket
 * catches up. Bounded by one flush interval, and tolerated rather than wanted —
 * an under-read is not a safety property (Rule 2), it is just cheaper here than
 * un-gating the reconstructor.
 */
class UsageOracle(
    private val clock: OracleClock,
    private val os: OracleOs,
    private val persistence: OraclePersistence,
    private val trackedPkgsSource: OracleTrackedPkgsSource,
    /**
     * Window during which a second concurrent `tick(now)` returns the
     * cached snapshot instead of re-walking events. Keeps the "multiple
     * callers, one computation" invariant without spinning up coroutines
     * just for a Mutex.
     */
    private val coalesceWindowMs: Long = 1_000L,
) {

    companion object {
        private const val TAG = "UsageOracle"
    }

    private val lock = Any()
    private val listeners = CopyOnWriteArrayList<OracleListener>()

    @Volatile
    private var state: OracleState = OracleState.EMPTY

    @Volatile
    private var snapshot: OracleSnapshot = OracleSnapshot.EMPTY

    /**
     * Read the last tick's snapshot without blocking. Safe from any thread.
     * Returns `OracleSnapshot.EMPTY` if the oracle hasn't ticked yet.
     *
     * **Display-only.** Do NOT use this for threshold decisions (reminder
     * overlay, death re-query, seed paths) — the snapshot can be up to
     * one monitor-tick cadence (5 min) stale when the user is
     * continuously on a tracked app with no activity transitions. Call
     * `tick(nowMs)` instead so callers read fresh events + bucket.
     * See CLAUDE.md Golden Rule 3 (seed/decision/display path split).
     */
    fun getUsageTodaySync(): OracleSnapshot = snapshot

    /** Subscribe to `usageChanged` events. Fires only when totalSeconds advances. */
    fun addListener(listener: OracleListener) { listeners.addIfAbsent(listener) }

    fun removeListener(listener: OracleListener) { listeners.remove(listener) }

    /**
     * Read persisted state and either INCREMENTAL_RESUME or FULL_REBUILD.
     * Call once on service start (`AppBlockerService.onStartCommand`).
     * Idempotent: re-calling it after a successful bootstrap re-reads
     * persistence and may choose RESUME if the prior bootstrap persisted,
     * or FULL_REBUILD otherwise.
     */
    fun bootstrap(): OracleSnapshot = synchronized(lock) {
        val now = clock.nowMs()
        val todayYmd = clock.localDateYmd(now)
        val midnightMs = clock.localMidnightMs(now)
        // Defensive copy: callers may return a live mutable set (ConfigStore
        // in production; test fakes). Freeze it so downstream state
        // snapshots don't alias a reference the caller can later mutate.
        val tracked = trackedPkgsSource.get().toSet()

        val persisted = runCatching { persistence.read() }.getOrNull()

        val canResume = persisted != null &&
            persisted.date == todayYmd &&
            persisted.lastTickMs != null &&
            persisted.lastTickMs > 0L &&
            persisted.lastTickMs <= now

        val newState = if (canResume) {
            Log.i(TAG, "bootstrap: INCREMENTAL_RESUME lastTick=${persisted!!.lastTickMs}")
            OracleState(
                dateYmd = todayYmd,
                midnightMs = midnightMs,
                usage = persisted.pkgUsageSeconds,
                lastTickMs = persisted.lastTickMs!!,
                sessionInProgress = if (persisted.sessionPkg != null && persisted.sessionStartMs != null) {
                    OpenSession(persisted.sessionPkg, persisted.sessionStartMs)
                } else null,
                trackedPkgs = tracked,
            )
        } else {
            Log.i(TAG, "bootstrap: FULL_REBUILD (date=${persisted?.date}, lastTick=${persisted?.lastTickMs})")
            fullRebuild(todayYmd, midnightMs, now, tracked)
        }

        commit(newState, todayYmd)
        snapshot
    }

    /**
     * Advance `usage` from the last tick to `nowMs`. Returns the fresh
     * snapshot. Midnight crossover is handled inline — a tick that observes
     * a new local date reseeds from midnight before walking.
     *
     * Coalesce: if the prior tick was within `coalesceWindowMs`, the cached
     * snapshot is returned without a fresh walk. Covers the "5 callers hit
     * tick() in the same 100 ms" case without a coroutine mutex.
     */
    fun tick(nowMs: Long = clock.nowMs()): OracleSnapshot = synchronized(lock) {
        if (state !== OracleState.EMPTY && state.dateYmd.isNotEmpty() &&
            clock.localMidnightMs(nowMs) == state.midnightMs &&
            nowMs - state.lastTickMs in 0 until coalesceWindowMs
        ) {
            return@synchronized snapshot
        }

        // Defensive copy: callers may return a live mutable set (ConfigStore
        // in production; test fakes). Freeze it so downstream state
        // snapshots don't alias a reference the caller can later mutate.
        val tracked = trackedPkgsSource.get().toSet()
        val todayYmd = clock.localDateYmd(nowMs)
        val midnightMs = clock.localMidnightMs(nowMs)

        // Lazy bootstrap: called before `bootstrap()`. Do equivalent work inline.
        if (state === OracleState.EMPTY || state.dateYmd.isEmpty()) {
            val fresh = fullRebuild(todayYmd, midnightMs, nowMs, tracked)
            commit(fresh, todayYmd)
            return@synchronized snapshot
        }

        // Day rollover vs. TZ-shift-only: the local date string is the only
        // signal that we've actually entered a new day. A `midnightMs` change
        // *without* a `dateYmd` change is a mid-day TZ shift — local midnight
        // moves in UTC ms but we're still in the same calendar day, so the
        // monotonic usage map MUST survive (otherwise the bar visually
        // refills, then crashes back as the walker re-derives, and the
        // missing time_added cushion can falsely commit death).
        val base = when {
            state.dateYmd != todayYmd -> {
                // Real day rollover — rotate the day, seed an open session
                // from the last hour of yesterday if a tracked app was
                // foregrounded, and walk forward from midnight to now in the
                // same tick. `lastTickMs = midnightMs` (not `nowMs`) is the
                // fix for the H3 gap.
                Log.i(TAG, "tick: DAY_ROLLOVER prev=${state.dateYmd} new=$todayYmd")
                val midnightSession = runCatching {
                    os.snapshotMidnightForeground(midnightMs, tracked)
                }.getOrNull()
                OracleState(
                    dateYmd = todayYmd,
                    midnightMs = midnightMs,
                    usage = emptyMap(),
                    lastTickMs = midnightMs,
                    sessionInProgress = midnightSession,
                    trackedPkgs = tracked,
                )
            }
            state.midnightMs != midnightMs -> {
                // Same calendar day, midnight UTC moved (TZ shift mid-day).
                // Preserve usage, lastTickMs, and the open session — the
                // walker continues integrating from where we were. Just
                // realign midnightMs so the next bucket query anchors to
                // the new local midnight.
                Log.i(
                    TAG,
                    "tick: TZ_SHIFT date=$todayYmd midnight=${state.midnightMs}->$midnightMs"
                )
                state.copy(midnightMs = midnightMs, trackedPkgs = tracked)
            }
            else -> state.copy(trackedPkgs = tracked)
        }

        // Resume semantics: the walk covers `[lastTickMs, now]` only. Anything
        // earlier in the day is already in `base.usage`, or it is not coming
        // from the walk at all — see the "Resume vs. rebuild" note on the class
        // for the permission-grant case that depends on `queryBucketMs`'s own
        // events fallback to fill it in.
        val windowFrom = base.lastTickMs
        val walk = runCatching {
            os.walkEvents(
                from = windowFrom,
                to = nowMs,
                openSessionAtStart = base.sessionInProgress,
                trackedPkgs = tracked,
            )
        }.getOrElse { EventsWalker.WalkResult(emptyMap(), base.sessionInProgress) }

        val bucket = runCatching {
            os.queryBucketMs(base.midnightMs, nowMs, tracked)
        }.getOrElse { emptyMap() }

        // Merge: monotonic floor `max(prev, prev+delta, bucket)` per tracked pkg.
        // Untracked pkgs we still have entries for are preserved unchanged —
        // `setTrackedPkgs` is the only path that removes them.
        val newUsage = HashMap<String, Long>(base.usage)
        // Per-source breakdown for the log line below. Assembled inside the
        // merge because THE MERGE IS WHERE THE EVIDENCE DIES: after `maxOf`
        // there is no way to tell a bucket that answered from a walk that did,
        // and a wrong number from either looks identical from outside.
        val breakdown = StringBuilder()
        var anyAdvanced = false
        for (pkg in tracked) {
            val prev = base.usage[pkg] ?: 0L
            val deltaMs = walk.perPkgDeltaMs[pkg] ?: 0L
            val incremental = prev + deltaMs / 1000L
            val bucketSeconds = (bucket[pkg] ?: 0L) / 1000L
            val next = maxOf(prev, incremental, bucketSeconds)
            if (next > 0L) newUsage[pkg] = next
            if (next > prev) anyAdvanced = true
            if (next > 0L || deltaMs > 0L) {
                if (breakdown.isNotEmpty()) breakdown.append(" | ")
                breakdown.append(pkg)
                    .append(" prev=").append(prev)
                    .append(" evt=+").append(deltaMs / 1000L)
                    .append(" bkt=").append(bucketSeconds)
                    .append(" -> ").append(next)
                    .append(' ').append(mergeSource(prev, incremental, bucketSeconds))
            }
        }
        logMerge("tick", todayYmd, nowMs - windowFrom, walk.openSessionAtEnd.onScreenPkg(), anyAdvanced, breakdown)

        val newState = base.copy(
            usage = newUsage,
            lastTickMs = nowMs,
            sessionInProgress = walk.openSessionAtEnd,
            trackedPkgs = tracked.toSet(),
        )
        commit(newState, todayYmd)
        snapshot
    }

    /**
     * Update the tracked-pkg set. Returns the usage seconds of any dropped
     * pkgs so the caller can fold them into `time_added_seconds` (symmetric
     * rebalance — see plan §"Tracked-app add/remove"). Added pkgs seed at 0.
     *
     * Does NOT trigger a tick on its own. Caller should follow with
     * `tick(now)` if the new set needs to be reflected in the snapshot.
     *
     * **The drop set is derived from `usage`, never from `state.trackedPkgs`,
     * and there is no `old == frozen` fast path.** Both were a race. `tick()`
     * re-reads `tracked_apps` itself and writes `trackedPkgs` straight
     * through, while deliberately preserving `usage` entries for pkgs that
     * left the set. JS removes a tracked app by DELETEing the row and syncing
     * second, so any tick landing in that window already advanced
     * `state.trackedPkgs` to the post-removal set. Diffing the two sets then
     * found nothing to drop, the sync returned empty, the caller's
     * `time_added` rebalance never ran, and the removed pkg's seconds stayed
     * in `totalSeconds` — to be cashed out as free health later, when a
     * FULL_REBUILD or a re-add finally cleared them with no matching debit.
     * `usage` is the map being corrected, so `usage` is the thing to diff:
     * it gives the same answer on the un-raced path and the right one on the
     * raced path, and it stays idempotent because a second call finds the
     * entry already gone.
     */
    fun setTrackedPkgs(newTracked: Set<String>): Map<String, Long> = synchronized(lock) {
        // Same defensive-copy rationale as bootstrap/tick.
        val frozen = newTracked.toSet()

        val dropped = state.usage.keys - frozen
        val droppedUsage = HashMap<String, Long>()
        val remainingUsage = HashMap<String, Long>(state.usage)
        for (pkg in dropped) {
            val sec = state.usage[pkg] ?: 0L
            if (sec > 0L) droppedUsage[pkg] = sec
            remainingUsage.remove(pkg)
        }

        val session = state.sessionInProgress?.takeIf { it.pkg in frozen }

        val newState = state.copy(
            usage = remainingUsage,
            sessionInProgress = session,
            trackedPkgs = frozen,
        )
        // `dateYmd` may still be empty if setTrackedPkgs runs before the
        // first tick; use today as a safe default so the persisted row is
        // date-scoped correctly.
        val persistDate = state.dateYmd.ifEmpty { clock.localDateYmd(clock.nowMs()) }
        commit(newState, persistDate)
        droppedUsage
    }

    // ── Internals ───────────────────────────────────────────────────────

    private fun commit(newState: OracleState, persistDate: String) {
        val prevTotal = snapshot.totalSeconds
        state = newState
        snapshot = newState.toSnapshot()
        runCatching {
            persistence.write(newState.toPersisted(persistDate))
        }.onFailure {
            Log.w(TAG, "persist failed: ${it.message}")
        }
        if (snapshot.totalSeconds != prevTotal) {
            for (l in listeners) {
                runCatching { l.onUsageChanged(snapshot) }
            }
        }
    }

    /**
     * One line per tick naming the three inputs to the monotonic floor and
     * which one won. **Always on**, because the bug this exists to catch is
     * invisible by construction: `max(prev, prev + eventsDelta, bucket)` means
     * a healthy bucket silently covers for a walk that is reading far too low,
     * so the number looks right on every device whose buckets answer and wrong
     * only on the ones where they do not. Nobody can see that from the outside,
     * and a field report gives us one number with no way to attribute it.
     *
     * Reading it:
     *   - `BUCKET` steadily winning while `evt=+0` during active use → the walk
     *     is not seeing the user, and the bucket is the only thing carrying the
     *     number. That is the masked state.
     *   - `open=<pkg>` together with `FLAT` → the walker believes a tracked app
     *     is on screen and still credited nothing this window. Smoking gun.
     *   - `bkt=0` on every package all day → the bucket path is answering
     *     nothing, so the walk is load-bearing alone; cross-check `rejectEarly`
     *     in the `UsageTracker` log for why.
     *
     * Cost is one line per tick (≈60s cadence while a session builds), not per
     * event — deliberately unlike `UsageTracker.ENABLE_VERBOSE_TRACE`, whose
     * cost scales with the query window and which therefore ships off.
     *
     * Silent when nothing advanced AND no tracked session is open, so an idle
     * phone does not fill the buffer. Pure observation: nothing here feeds a
     * returned value, so it cannot disturb a reading on the way to a death
     * decision.
     */
    private fun logMerge(
        phase: String,
        dateYmd: String,
        windowMs: Long,
        openPkg: String?,
        anyAdvanced: Boolean,
        breakdown: CharSequence,
    ) {
        if (breakdown.isEmpty()) return
        if (!anyAdvanced && openPkg == null) return
        Log.i(TAG, "$phase $dateYmd win=${windowMs / 1000L}s open=${openPkg ?: "-"} | $breakdown")
    }

    /** Which term of the monotonic floor produced this package's new value. */
    private fun mergeSource(prev: Long, incremental: Long, bucketSeconds: Long): String = when {
        bucketSeconds > incremental -> "BUCKET"
        incremental > prev -> "EVENTS"
        else -> "FLAT"
    }

    private fun fullRebuild(
        todayYmd: String,
        midnightMs: Long,
        nowMs: Long,
        tracked: Set<String>,
    ): OracleState {
        val midnightSession = runCatching {
            os.snapshotMidnightForeground(midnightMs, tracked)
        }.getOrNull()

        val walk = runCatching {
            os.walkEvents(
                from = midnightMs,
                to = nowMs,
                openSessionAtStart = midnightSession,
                trackedPkgs = tracked,
            )
        }.getOrElse { EventsWalker.WalkResult(emptyMap(), midnightSession) }

        val bucket = runCatching {
            os.queryBucketMs(midnightMs, nowMs, tracked)
        }.getOrElse { emptyMap() }

        val usage = HashMap<String, Long>()
        val breakdown = StringBuilder()
        for (pkg in tracked) {
            val events = (walk.perPkgDeltaMs[pkg] ?: 0L) / 1000L
            val buckets = (bucket[pkg] ?: 0L) / 1000L
            val v = maxOf(events, buckets)
            if (v > 0L) usage[pkg] = v
            if (v > 0L) {
                if (breakdown.isNotEmpty()) breakdown.append(" | ")
                breakdown.append(pkg)
                    .append(" evt=").append(events)
                    .append(" bkt=").append(buckets)
                    .append(" -> ").append(v)
                    .append(' ').append(mergeSource(0L, events, buckets))
            }
        }
        // A rebuild WRITES the day's floor with no `prev` to protect it, so
        // this is the one line that says what that floor was made of.
        logMerge("rebuild", todayYmd, nowMs - midnightMs, walk.openSessionAtEnd.onScreenPkg(), usage.isNotEmpty(), breakdown)

        return OracleState(
            dateYmd = todayYmd,
            midnightMs = midnightMs,
            usage = usage,
            lastTickMs = nowMs,
            sessionInProgress = walk.openSessionAtEnd,
            trackedPkgs = tracked.toSet(),
        )
    }
}

// ── Dependencies ────────────────────────────────────────────────────────

/** Wall clock + local-time helpers. Injected so tests can freeze time. */
interface OracleClock {
    fun nowMs(): Long
    fun localMidnightMs(nowMs: Long): Long
    fun localDateYmd(nowMs: Long): String
}

/**
 * Wraps OS queries — `UsageStatsManager.queryEvents` / `queryUsageStats`
 * and PowerManager/KeyguardManager probes. Hidden behind an interface so
 * unit tests don't need Robolectric.
 */
interface OracleOs {
    fun walkEvents(
        from: Long,
        to: Long,
        openSessionAtStart: OpenSession?,
        trackedPkgs: Set<String>,
    ): EventsWalker.WalkResult

    fun queryBucketMs(
        midnightMs: Long,
        nowMs: Long,
        trackedPkgs: Set<String>,
    ): Map<String, Long>

    fun snapshotMidnightForeground(
        midnightMs: Long,
        trackedPkgs: Set<String>,
    ): OpenSession?
}

/** Reads/writes the oracle blob on `daily_state`. */
interface OraclePersistence {
    fun read(): PersistedOracle
    fun write(state: PersistedOracle)
}

/** Current tracked-app set. Backed by ConfigStore in production. */
fun interface OracleTrackedPkgsSource {
    fun get(): Set<String>
}

fun interface OracleListener {
    fun onUsageChanged(snapshot: OracleSnapshot)
}

// ── State → wire conversions ────────────────────────────────────────────

/**
 * The carried session's pkg when it is on screen. A covered one
 * (`OpenSession.coverPkg`) is not: `logMerge` would otherwise print it as
 * `open=` and fake the "open + FLAT" smoking gun for every switcher visit.
 */
internal fun OpenSession?.onScreenPkg(): String? = this?.takeIf { it.coverPkg == null }?.pkg

internal fun OracleState.toSnapshot(): OracleSnapshot {
    val total = usage.values.sum()
    // A covered session (`OpenSession.coverPkg`) is not on screen: the switcher
    // or the launcher is. Overheat reads `openSessionPkg` as "a tracked app is
    // live", so a covered one reports none until the cover lifts.
    val onScreen = sessionInProgress?.takeIf { it.coverPkg == null }
    return OracleSnapshot(
        pkgUsageSeconds = usage,
        totalSeconds = total,
        lastTickMs = lastTickMs,
        dateYmd = dateYmd,
        openSessionPkg = onScreen?.pkg,
        openSessionStartMs = onScreen?.startMs ?: 0L,
    )
}

/**
 * A covered session is never persisted. The mirror keeps the pkg and the start
 * and nothing else, so it would come back UNCOVERED after a process death and
 * be credited for the whole cover: up to 49 minutes in the 9-day replay, for an
 * app sitting under another one. Dropping it costs that one session until the
 * app's next `RESUMED`, which is what any cover cost before covers were carried.
 */
internal fun OracleState.toPersisted(date: String): PersistedOracle {
    val carried = sessionInProgress?.takeIf { it.coverPkg == null }
    return PersistedOracle(
        date = date,
        pkgUsageSeconds = usage,
        lastTickMs = if (lastTickMs > 0L) lastTickMs else null,
        sessionPkg = carried?.pkg,
        sessionStartMs = carried?.startMs,
    )
}
