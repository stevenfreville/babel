package app.calamity.guard.usage

/**
 * Pure events-delta walker. No Android dependency — takes an abstract
 * iterator of `WalkEvent`, returns per-tracked-pkg milliseconds credited
 * in the window plus the open session (if any) bridging to the next tick.
 *
 * Handles the five session shapes from `docs/ANDROID_ORACLE_PLAN.md`:
 *   1. Session opened before `from`, still open at `to`
 *      → contribute `to - max(openSession.startMs, from)`.
 *   2. Session opened before `from`, closed inside the window
 *      → contribute `closeMs - from`.
 *   3. Session opened + closed inside the window
 *      → contribute `closeMs - startMs`.
 *   4. Session opened inside the window, still open at `to`
 *      → contribute `to - startMs`, set `openSessionAtEnd`.
 *   5. A new `ACTIVITY_RESUMED` of any pkg implicitly closes the prior
 *      session at its own timestamp (matches DW's single-foreground model).
 *
 * Plus: `SCREEN_NON_INTERACTIVE` closes any open session at its timestamp;
 * an end-of-stream open session is capped at `lastEventTs` when the screen
 * is not interactive (`isUserActive=false`) to avoid crediting idle time.
 *
 * ## The session is keyed on (package, activity class), never the package alone
 *
 * Android's foreground events are per-ACTIVITY. Navigating inside one app
 * emits `PAUSED(A)` → `RESUMED(B)` → `STOPPED(A)`, and that trailing
 * `STOPPED(A)` lands AFTER B is already the foreground activity while
 * carrying the SAME package name. A package-only close therefore shut the
 * session we had just opened for B, and — since a user who keeps scrolling
 * produces no further events — credited NOTHING until the next `RESUMED`.
 * On an app with routine activity churn (a full-screen ad every few
 * videos) that turned a 90-minute session into 19 measured minutes.
 *
 * So a `PAUSED`/`STOPPED` closes the current session only when its class
 * matches the class the current `RESUMED` opened. **A close whose class we
 * cannot compare does not close anything** — the next `RESUMED` will. An
 * uncomparable close happens when either side is null: no OEM is known to
 * leave `className` off an `ACTIVITY_*` event, but a session restored from
 * `daily_state` has no class, because the persisted column set does not
 * carry one. That restored session is exactly the OEM-killed-mid-binge case
 * this walker exists for, so closing it on a guess is the one thing we must
 * not do.
 *
 * ## Trust `RESUMED`; distrust closes
 *
 * Every measurement bug this walker has had is a failure of the CLOSE half of
 * the stream: Android drops `ACTIVITY_PAUSED` on app switches, the task
 * switcher, OEM launchers, split-screen and PiP, and it delivers `STOPPED`
 * late. `RESUMED` is the reliable half — the OS keeps exactly one resumed
 * activity and depends on that itself. So an ambiguous close is discarded,
 * and the session ends on a signal we can trust instead.
 *
 * That costs nothing overnight, because a close event was never what
 * protected the idle case. Three things do, and all three are independent of
 * the activity stream:
 *   1. `SCREEN_NON_INTERACTIVE` closes the session at its own timestamp —
 *      the terminator that actually fires when a phone is put down.
 *   2. Guard 4: with `isUserActive=false` (screen off or keyguard up) the
 *      end-of-stream credit is capped at `lastEventTs`, so a window with no
 *      events credits ZERO rather than running to `to`.
 *   3. The midnight rollover discards `usage` outright and re-derives the
 *      carried session from `snapshotMidnightForeground`.
 *
 * The residual cost is the gap between an app genuinely leaving the
 * foreground and the next `RESUMED` — a transition animation, a few hundred
 * ms. `UsageStatsOracleOs.snapshotMidnightForeground` deliberately keeps the
 * OPPOSITE default (an uncomparable close there DOES close), because what it
 * seeds is credited from 00:00: a missed close costs milliseconds here and a
 * whole night there.
 *
 * ## A cover does not end the session underneath it
 *
 * `RESUMED` is the trustworthy half, with one exception: something can come
 * over an app without the app ever closing, then leave again without the app
 * sending a fresh `RESUMED` (it never stopped being resumed). The Pixel
 * launcher does it dozens of times a day as a blip, `RESUMED` → `PAUSED` →
 * `STOPPED` inside one second. Device log, 2026-10-05: TikTok scrolled from
 * 23:27:09 to 23:43:56, launcher blip at 23:27:16, Overheat measured seven
 * seconds and never fired. The app switcher does it for as long as the user
 * looks at it. Device log, 2026-10-20: 31 seconds in the switcher at 13:40,
 * back into the same app, and the 53 minutes after it went uncounted.
 *
 * So when a `RESUMED` displaces an activity we know (package AND class), the
 * displaced one is remembered, and if the displacer closes again with nothing
 * resumed in between, the displaced activity is restored, however long the
 * cover lasted, UNLESS its own `PAUSED`/`STOPPED` arrived first, which is the
 * proof that it really left. No time limit is needed on top: leaving for real
 * sends the app's own close, and a visit anywhere else is followed by the
 * `RESUMED` of wherever the user went, which ends a wrong restore in the
 * instant it began. Restored credit starts at the cover's close, not at the
 * original start, so nothing is counted twice, and it ends on exactly the
 * terminators every session ends on: the next `RESUMED`, screen-off, or the
 * restored activity's own close.
 *
 * A classless session (restored from `daily_state`) is never remembered as
 * displaced: without a class there is no way to recognise its own close, and
 * "do not restore" is the direction that cannot invent time. A cover still up
 * when the window ends is carried to the next walk together with the app under
 * it ([OpenSession.coverPkg]), so a tick boundary inside the switcher changes
 * nothing and the covered time is never credited.
 *
 * ## A STOPPED whose PAUSED we already saw is stale
 *
 * The class is not the whole identity: an app can run two INSTANCES of one
 * activity class, and the log tells them apart only by an `instanceId` the
 * public API does not expose. Instagram does it on every cold open. Device
 * log, 2026-10-06:
 *
 *     15:48:17 RESUMED InstagramMainActivity   (instance A)
 *     15:48:17 PAUSED  InstagramMainActivity   (instance A)
 *     15:48:17 RESUMED InstagramMainActivity   (instance B)
 *     15:48:18 STOPPED InstagramMainActivity   (instance A)
 *
 * A's late `STOPPED` matched B on package and class, closed B's session one
 * second in, and Instagram then sent nothing for five minutes of scrolling.
 * Overheat measured one second and never fired.
 *
 * An activity always pauses before it stops, so a `STOPPED` for a
 * (package, class) whose `PAUSED` already arrived is the tail of a close that
 * was handled at the `PAUSED`, and it is skipped (see [isStaleStop]). A
 * `STOPPED` with no `PAUSED` ahead of it still closes as before, which covers
 * the OS dropping `PAUSED`.
 *
 * **The mark only survives if the very next `RESUMED` is the same class.**
 * That is the twin: A pauses and B of the same class resumes straight after.
 * Anything else resuming in between means the activity that paused is the one
 * that comes back later (Gmail over the voice-typing sheet: `PAUSED` Gmail,
 * `RESUMED` sheet, `RESUMED` Gmail, and Gmail's real `STOPPED` minutes later).
 * A mark kept there swallowed that real close, and with a blip restore in
 * between it ran Gmail's clock for 18 minutes in a 9-day replay.
 *
 * The two halves often straddle a tick, so the caller queries
 * [STALE_STOP_LOOKBACK_MS] before `from` and events there feed this
 * bookkeeping and nothing else.
 */
object EventsWalker {

    /**
     * Event-type codes. Values match `android.app.usage.UsageEvents.Event.*`
     * so callers can pass raw cursor values through without translation.
     */
    object EventType {
        const val ACTIVITY_RESUMED = 1
        const val ACTIVITY_PAUSED = 2
        const val SCREEN_NON_INTERACTIVE = 16
        const val ACTIVITY_STOPPED = 23
    }

    /**
     * [lastForeground] only: the longest a displacing activity may live there
     * and still count as a blip. [walk] restores under a cover of any length
     * (see the class KDoc); the block overlay's reading keeps this limit
     * because its detection ladder has not been re-validated without it. In a
     * 9-day replay (2026-09-27 → 10-06) 393 activities covered an app that
     * never closed underneath them; 325 were gone within 1s and 390 within 5s.
     */
    const val BLIP_MAX_MS = 5_000L

    /**
     * How far before `from` the caller queries so a `PAUSED` in the previous
     * tick still marks its `STOPPED` in this one as stale. The pair landed a
     * second apart in the 2026-10-06 log; ten seconds is generous and costs
     * nothing, because events before `from` are never credited.
     */
    const val STALE_STOP_LOOKBACK_MS = 10_000L

    /**
     * Pure-data event for the walker. `pkg` is nullable for SCREEN_* events.
     * `className` is the activity that the event is about — the half of the
     * OS's identity for a foreground session that a package-keyed walk drops
     * (see the class KDoc). Defaulted so tests and any caller that cannot
     * supply one keep the pre-class behaviour.
     */
    data class WalkEvent(
        val type: Int,
        val pkg: String?,
        val timestampMs: Long,
        val className: String? = null,
    )

    /**
     * Result of a walk. `perPkgDeltaMs` only contains tracked pkgs with
     * non-zero credit. `openSessionAtEnd` is the session bridging to the
     * next tick (may be null even if one was open at `from`, if we saw it
     * close inside the window).
     */
    data class WalkResult(
        val perPkgDeltaMs: Map<String, Long>,
        val openSessionAtEnd: OpenSession?,
    )

    /**
     * Walk `[from, to)` and compute per-pkg deltas.
     *
     * @param from Window start (epoch ms). The walker only credits time ≥ `from`.
     * @param to Window end (epoch ms). Credits clamped at `to`.
     * @param openSessionAtStart Session that was open when the previous tick
     *   ended (or midnight-seeded session on first tick of a new day). If the
     *   pkg is no longer in `trackedPkgs`, the session is dropped silently.
     * @param events Ordered-by-timestamp iterator. The walker does not
     *   re-sort — callers must ensure ordering (OS `queryEvents` already is).
     * @param trackedPkgs Current tracked set. Non-tracked pkg events close
     *   any open tracked session (the RESUMED guard) but their own sessions
     *   are never credited.
     * @param isUserActive Whether the screen is interactive and the device
     *   is unlocked at `to`. Governs end-of-stream cap (Guard 4).
     */
    fun walk(
        from: Long,
        to: Long,
        openSessionAtStart: OpenSession?,
        events: Iterator<WalkEvent>,
        trackedPkgs: Set<String>,
        isUserActive: Boolean,
    ): WalkResult {
        if (to <= from) {
            // Clock-backwards or zero-length window. Preserve the open
            // session so the next non-degenerate tick can still close it.
            val preserved = openSessionAtStart?.takeIf { it.pkg in trackedPkgs }
            return WalkResult(emptyMap(), preserved)
        }

        val deltas = HashMap<String, Long>()

        // Pre-seed from the prior tick's open session if the pkg is still
        // tracked. A removed pkg drops its session silently — its credits
        // stop at the moment it was untracked (the removal path captured
        // the prior usage into `time_added_seconds`).
        val carried = openSessionAtStart?.takeIf { it.pkg in trackedPkgs }
        // A session carried while still covered picks up exactly where the
        // last walk stopped: the cover on screen, the tracked app displaced
        // beneath it (see "A cover does not end the session underneath it").
        val covered = carried?.coverPkg != null
        var currentPkg: String? = if (covered) carried?.coverPkg else carried?.pkg
        // Null whenever `currentPkg` is — and also whenever the carried
        // session came back from `daily_state`, which persists the pkg and
        // the start but no class. That degrades this session's first close
        // to package matching for one tick, which is the old behaviour.
        var currentClass: String? = if (covered) carried?.coverClass else carried?.className
        var currentStart: Long = if (covered) from else (carried?.startMs ?: from)

        // `from` is the earliest credit boundary for a pre-existing session
        // (cases 1 & 2). A session that started inside the window keeps its
        // real startMs (cases 3 & 4).
        var lastEventTs: Long = from

        // The activity the current one displaced, kept in case the current one
        // turns out to be a cover over it (see the class KDoc).
        var displacedPkg: String? = if (covered) carried?.pkg else null
        var displacedClass: String? = if (covered) carried?.className else null

        // Activities paused and not yet stopped (see [isStaleStop]).
        val awaitingStop = HashSet<String>()

        while (events.hasNext()) {
            val event = events.next()
            val ts = event.timestampMs
            if (ts < from) {
                // The lookback before `from` (see [STALE_STOP_LOOKBACK_MS])
                // only marks PAUSEDs. It is never credited.
                isStaleStop(event, awaitingStop)
                continue
            }
            if (ts > to) {
                // Ignore events past the window. The OS normally clamps
                // `queryEvents`, but be defensive — a clock skew or OEM
                // quirk shouldn't corrupt the walk.
                continue
            }
            lastEventTs = ts
            if (isStaleStop(event, awaitingStop)) continue

            when (event.type) {
                EventType.ACTIVITY_RESUMED -> {
                    // Any RESUMED implicitly closes the prior foreground
                    // app (even a non-tracked RESUMED — that's the "single
                    // foreground" invariant DW relies on).
                    creditSession(
                        deltas = deltas,
                        pkg = currentPkg,
                        trackedPkgs = trackedPkgs,
                        startMs = maxOf(currentStart, from),
                        endMs = ts,
                    )
                    // Remember what this RESUMED pushed aside, but only an
                    // activity we could recognise closing (class known).
                    val displaces = currentPkg != null && currentClass != null &&
                        (event.pkg != currentPkg || event.className != currentClass)
                    displacedPkg = if (displaces) currentPkg else null
                    displacedClass = if (displaces) currentClass else null
                    currentPkg = event.pkg
                    currentClass = event.className
                    currentStart = ts
                }

                EventType.ACTIVITY_PAUSED,
                EventType.ACTIVITY_STOPPED -> {
                    // Only close if this PAUSED/STOPPED is about the ACTIVITY
                    // that is currently foreground. Stray closes of a
                    // non-foreground app are benign (dropped-event recovery —
                    // see Guard 1), and so is the late `STOPPED` of the
                    // activity the user just navigated away from WITHIN the
                    // same app, which is the whole reason the class is
                    // compared here (see the class KDoc).
                    if (displacedPkg != null && closesCurrent(event, displacedPkg, displacedClass)) {
                        // The displaced activity's OWN close: it really left,
                        // so there is nothing to restore if the current one
                        // closes too.
                        displacedPkg = null
                        displacedClass = null
                    } else if (closesCurrent(event, currentPkg, currentClass)) {
                        creditSession(
                            deltas = deltas,
                            pkg = currentPkg,
                            trackedPkgs = trackedPkgs,
                            startMs = maxOf(currentStart, from),
                            endMs = ts,
                        )
                        if (displacedPkg != null) {
                            // A cover: the displacer came and went with nothing
                            // resumed after it, and the app underneath never
                            // closed. It is still on screen, however long the
                            // cover lasted. Credit resumes from here, never
                            // from its original start.
                            currentPkg = displacedPkg
                            currentClass = displacedClass
                            currentStart = ts
                        } else {
                            currentPkg = null
                            currentClass = null
                        }
                        displacedPkg = null
                        displacedClass = null
                    }
                }

                EventType.SCREEN_NON_INTERACTIVE -> {
                    creditSession(
                        deltas = deltas,
                        pkg = currentPkg,
                        trackedPkgs = trackedPkgs,
                        startMs = maxOf(currentStart, from),
                        endMs = ts,
                    )
                    currentPkg = null
                    currentClass = null
                    displacedPkg = null
                    displacedClass = null
                }
                // All other event types are ignored.
            }
        }

        // End-of-stream open session — cases 1 and 4. Cap at `to` when the
        // user is active; otherwise cap at the last known event timestamp
        // (Guard 4 — phone locked, no event arrived to close the session).
        val openAtEnd: OpenSession?
        if (currentPkg != null && currentPkg in trackedPkgs) {
            val sessionEnd = if (isUserActive) to else maxOf(lastEventTs, from)
            creditSession(
                deltas = deltas,
                pkg = currentPkg,
                trackedPkgs = trackedPkgs,
                startMs = maxOf(currentStart, from),
                endMs = sessionEnd,
            )
            // Always carry the session forward when the screen is active —
            // next tick continues crediting from `to`. When inactive, still
            // carry it so an eventless resume is detected on the next tick,
            // but credits are capped above at `lastEventTs`.
            openAtEnd = OpenSession(
                pkg = currentPkg,
                startMs = currentStart,
                className = currentClass,
            )
        } else if (displacedPkg != null && displacedPkg in trackedPkgs) {
            // The window ends with a cover still over a tracked app that has
            // not closed. Hand both to the next walk, which then runs as if
            // there were no tick boundary: the cover's close restores the app,
            // and its own close, the next RESUMED or a screen-off end it.
            // Nothing is credited while it is covered. The oracle never
            // persists a covered session (`toPersisted`), so a process death
            // here drops it rather than bringing it back uncovered.
            openAtEnd = OpenSession(
                pkg = displacedPkg,
                startMs = to,
                className = displacedClass,
                coverPkg = currentPkg,
                coverClass = currentClass,
            )
        } else {
            openAtEnd = null
        }

        return WalkResult(
            perPkgDeltaMs = deltas,
            openSessionAtEnd = openAtEnd,
        )
    }

    /**
     * What the block overlay's foreground detection reads out of an events
     * window. `pkg` is the app on screen at the end of the window (null when
     * the window holds no foreground transition), `timestampMs` the event that
     * last decided it.
     *
     * `restored` = the answer came from undoing a blip, i.e. the log itself
     * shows the app was never left. The caller lets that outrank
     * `queryUsageStats`, whose `lastTimeUsed` is stamped by the blip's own
     * close and would otherwise name the launcher.
     *
     * `blipOverUnknown` = the window ends on a blip whose displaced app started
     * BEFORE the window, so this window cannot say what is underneath. The
     * caller must look further back rather than believe the blip.
     */
    data class ForegroundReading(
        val pkg: String?,
        val timestampMs: Long,
        val restored: Boolean = false,
        val blipOverUnknown: Boolean = false,
    )

    /**
     * The foreground app at the end of an events window, for the block
     * overlay. Historically "the package of the last `RESUMED`", which a
     * launcher blip turns into the launcher while the user is still deep in a
     * tracked app: the block arms and the overlay never draws. The cover rule
     * of [walk], applied to a reading instead of a credit, and still bounded by
     * [BLIP_MAX_MS] here.
     *
     * Timestamps of a restore are the blip's close, never the restored app's
     * old `RESUMED`, so the caller's "only ever move to a NEWER reading" guard
     * accepts it over a cache that briefly held the launcher. If the restored
     * app then sends its own close with nothing resumed after it, the answer
     * falls back to the displacer: exactly what the last-`RESUMED` rule said,
     * so a wrong restore can never outlive the evidence against it.
     */
    fun lastForeground(events: Iterator<WalkEvent>): ForegroundReading {
        var pkg: String? = null
        var cls: String? = null
        var time = 0L
        var openedAt = 0L
        var hadPrior = false
        var displacedPkg: String? = null
        var displacedClass: String? = null
        var restoredOverPkg: String? = null
        var restored = false
        var blipOverUnknown = false
        val awaitingStop = HashSet<String>()

        while (events.hasNext()) {
            val event = events.next()
            val ts = event.timestampMs
            if (isStaleStop(event, awaitingStop)) continue
            when (event.type) {
                EventType.ACTIVITY_RESUMED -> {
                    val displaces = pkg != null && cls != null &&
                        (event.pkg != pkg || event.className != cls)
                    displacedPkg = if (displaces) pkg else null
                    displacedClass = if (displaces) cls else null
                    hadPrior = pkg != null
                    pkg = event.pkg
                    cls = event.className
                    time = ts
                    openedAt = ts
                    restoredOverPkg = null
                    restored = false
                    blipOverUnknown = false
                }

                EventType.ACTIVITY_PAUSED,
                EventType.ACTIVITY_STOPPED -> {
                    if (displacedPkg != null && closesCurrent(event, displacedPkg, displacedClass)) {
                        displacedPkg = null
                        displacedClass = null
                    } else if (restoredOverPkg != null && closesCurrent(event, pkg, cls)) {
                        // The restored app closed after all: back to what the
                        // last RESUMED said, stamped now so it is the newer
                        // reading.
                        pkg = restoredOverPkg
                        cls = null
                        time = ts
                        restoredOverPkg = null
                        restored = false
                    } else if (closesCurrent(event, pkg, cls) && ts - openedAt <= BLIP_MAX_MS) {
                        if (displacedPkg != null) {
                            restoredOverPkg = pkg
                            pkg = displacedPkg
                            cls = displacedClass
                            time = ts
                            restored = true
                        } else if (!hadPrior) {
                            blipOverUnknown = true
                        }
                        displacedPkg = null
                        displacedClass = null
                    }
                }

                EventType.SCREEN_NON_INTERACTIVE -> {
                    displacedPkg = null
                    displacedClass = null
                }
            }
        }
        return ForegroundReading(pkg, time, restored, blipOverUnknown)
    }

    /**
     * Does this `PAUSED`/`STOPPED` close the session we believe is open?
     *
     * Package must match — a close for another app never touches ours. On top
     * of that the ACTIVITY must match, because the OS delivers the outgoing
     * activity's `STOPPED` after the incoming one's `RESUMED` and both carry
     * the same package.
     *
     * When either class is unknown there is nothing to compare, and we answer
     * NO. Closing on the package alone would be guessing with the whole
     * session at stake, and the guess is wrong precisely where it matters
     * most — a session restored from `daily_state` carries no class, so the
     * first stale `STOPPED` after every process start would end it. Saying no
     * costs at most the gap to the next `RESUMED`; saying yes costs the rest
     * of the binge. See the class KDoc for the terminators that make this
     * safe.
     */
    private fun closesCurrent(
        event: WalkEvent,
        currentPkg: String?,
        currentClass: String?,
    ): Boolean {
        if (currentPkg == null || event.pkg == null || event.pkg != currentPkg) return false
        val eventClass = event.className
        if (eventClass == null || currentClass == null) return false
        return eventClass == currentClass
    }

    /**
     * Records every `PAUSED` in [awaitingStop] and answers true for a `STOPPED`
     * whose `PAUSED` is already there, consuming the mark. That `STOPPED` is
     * the late tail of a close handled at its `PAUSED`, and it may belong to
     * an older instance of the very activity now on screen (see the class
     * KDoc), so the caller skips it. A `RESUMED` drops every mark except its
     * own class's, so only a twin keeps one. Events without a class are never
     * marked or skipped.
     */
    private fun isStaleStop(event: WalkEvent, awaitingStop: MutableSet<String>): Boolean {
        val key = if (event.pkg != null && event.className != null) "${event.pkg}/${event.className}" else null
        return when (event.type) {
            EventType.ACTIVITY_RESUMED -> {
                awaitingStop.retainAll { it == key }
                false
            }
            EventType.ACTIVITY_PAUSED -> {
                if (key != null) awaitingStop.add(key)
                false
            }
            EventType.ACTIVITY_STOPPED -> key != null && awaitingStop.remove(key)
            else -> false
        }
    }

    private fun creditSession(
        deltas: HashMap<String, Long>,
        pkg: String?,
        trackedPkgs: Set<String>,
        startMs: Long,
        endMs: Long,
    ) {
        if (pkg == null || pkg !in trackedPkgs) return
        val duration = endMs - startMs
        if (duration <= 0L) return
        deltas[pkg] = (deltas[pkg] ?: 0L) + duration
    }
}
