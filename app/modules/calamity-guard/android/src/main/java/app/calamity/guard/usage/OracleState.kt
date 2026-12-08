package app.calamity.guard.usage

/**
 * In-memory state the Android Oracle holds between ticks. See
 * `docs/ANDROID_ORACLE_PLAN.md` for the full design.
 *
 * The oracle is the single writer for today's per-package usage. The state
 * is authoritative while the process is alive; a compact subset is
 * persisted to `daily_state` every tick so an OEM-killed service can
 * resume without rebuilding from scratch.
 *
 * Invariants:
 *   - `usage[pkg]` is monotonic per-day — it never decreases.
 *   - `dateYmd` is the day-rollover anchor. A tick that observes a different
 *     `localDateYmd(now)` wipes `usage` (real new day). A `midnightMs`
 *     change with the same `dateYmd` is a mid-day TZ shift — `midnightMs`
 *     is realigned but `usage` is preserved.
 *   - `lastTickMs == 0L` means "never ticked" (caller triggers FULL_REBUILD).
 *   - `sessionInProgress.pkg` is always in `trackedPkgs` at the time it was
 *     opened. If a pkg is removed from tracking mid-session, the session
 *     is dropped and its credits stop accruing.
 */
data class OracleState(
    /** Local date this state is scoped to. Empty string on a fresh/empty instance. */
    val dateYmd: String,
    /** Epoch ms of local midnight for `dateYmd`. Zero on a fresh instance. */
    val midnightMs: Long,
    /** Running monotonic usage per tracked pkg, in seconds. */
    val usage: Map<String, Long>,
    /**
     * Epoch ms when `usage` was last advanced. Zero means "never ticked
     * today" — the bootstrap path treats that as a FULL_REBUILD trigger
     * even when `dateYmd` matches today (someone cleared us mid-day).
     */
    val lastTickMs: Long,
    /** Open foreground session bridging the next tick, if any. */
    val sessionInProgress: OpenSession?,
    /** Snapshot of the tracked-pkg set at the time this state was written. */
    val trackedPkgs: Set<String>,
) {
    companion object {
        val EMPTY = OracleState(
            dateYmd = "",
            midnightMs = 0L,
            usage = emptyMap(),
            lastTickMs = 0L,
            sessionInProgress = null,
            trackedPkgs = emptySet(),
        )
    }
}

/**
 * A foreground session bridging two ticks. Persisted so OEM kills can recover.
 *
 * `className` is the ACTIVITY the session was opened by, and it is the half of
 * the identity that decides whether a later `PAUSED`/`STOPPED` actually closes
 * this session — see `EventsWalker`'s KDoc, where a package-only match cost a
 * TikTok user 71 of 90 minutes. It is deliberately IN-MEMORY ONLY: the
 * `daily_state` mirror carries the pkg and the start and nothing else, and
 * adding a column to persist a value whose whole lifetime is "until the next
 * event" would buy a migration for one tick's worth of precision. A session
 * restored from persistence therefore comes back with a null class, and the
 * walker reads that as "cannot compare, so do not close" — it waits for the
 * next `RESUMED` or a screen-off instead of ending the session on a guess.
 * That is the whole reason the column is not needed: the unknown is handled,
 * not papered over.
 */
data class OpenSession(
    val pkg: String,
    val startMs: Long,
    val className: String? = null,
    /**
     * Set when the walk ended with this app still UNDER something that covered
     * it without it ever closing: the app switcher, a launcher blip. The cover
     * is what the next walk starts with on screen, with this app displaced
     * beneath it, so nothing is credited until the cover closes with nothing
     * resumed after it (see `EventsWalker`, "A cover does not end the session
     * underneath it"). In-memory only, like `className`, and a covered session
     * is not persisted at all (`toPersisted`): restored without its cover it
     * would be credited for the whole cover.
     */
    val coverPkg: String? = null,
    val coverClass: String? = null,
)

/**
 * Immutable view of what JS observes after a tick. The oracle emits one of
 * these on every `usageChanged` event and returns it from `tick()`.
 */
data class OracleSnapshot(
    /** Per-tracked-pkg usage seconds for today. */
    val pkgUsageSeconds: Map<String, Long>,
    /** Sum of `pkgUsageSeconds`. Convenience for the time-bar computer. */
    val totalSeconds: Long,
    /** Epoch ms when `pkgUsageSeconds` was last advanced. */
    val lastTickMs: Long,
    /**
     * Local date (YYYY-MM-DD) the snapshot is scoped to. Empty string when
     * the oracle has never ticked. JS callers compare this to today's local
     * date — robust to TZ shifts that move `localMidnightMs` within the same
     * calendar day (a `lastTickMs` ms-comparison would falsely flag stale).
     */
    val dateYmd: String,
    /**
     * The tracked package the walker believes is foreground right now, and
     * when that stretch began — i.e. `state.sessionInProgress`, exposed so
     * callers can ask "how long has the user been in a tracked app without a
     * break?" without re-deriving it from events.
     *
     * This is the ONE signal in the process that survives a long continuous
     * session: `queryEvents` reports transitions only, so a user who has sat
     * in one app for an hour produces nothing, and `queryUsageStats` freezes
     * `lastTimeUsed` at the resume for whatever is currently on screen. The
     * walker's carried session is what keeps the bar accurate across exactly
     * that stretch (`EventsWalker` case 1), and `AppBlockerService.driveOverheat`
     * reads it to seed the heat with a scroll already in progress.
     *
     * Null / 0 when no tracked app is foreground, or the oracle has never
     * ticked. Defaulted so `OracleSnapshot(...)` callers that predate this
     * pair keep compiling.
     */
    val openSessionPkg: String? = null,
    val openSessionStartMs: Long = 0L,
) {
    companion object {
        val EMPTY = OracleSnapshot(emptyMap(), 0L, 0L, "")
    }
}

/**
 * Shape of the oracle blob on `daily_state`. Mirrors the TS
 * `OracleState` in `src/db/dailyStateRepository.ts` — same names, same
 * nullability. `date` is the row's `date` column; reading is how the oracle
 * detects "someone cleared me" after a JS-driven reset (new fry seed or
 * defensive midnight reset).
 */
data class PersistedOracle(
    val date: String,
    val pkgUsageSeconds: Map<String, Long>,
    val lastTickMs: Long?,
    val sessionPkg: String?,
    val sessionStartMs: Long?,
)
