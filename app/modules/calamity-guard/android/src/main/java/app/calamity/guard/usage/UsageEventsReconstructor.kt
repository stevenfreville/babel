package app.calamity.guard.usage

import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.util.Log

/**
 * queryEvents-based per-package foreground-time reconstruction.
 *
 * Used as a last-resort fallback by `UsageTracker.queryDailyTotals` when
 * both INTERVAL_BEST and INTERVAL_DAILY return empty for a short
 * (today-style) window. The motivating case (Pixel post-midnight): the
 * OS extends an open daily bucket across midnight rather than rotating,
 * so its `firstTimeStamp` is the previous evening and the bucket-path
 * filters reject it as "early" — leaving totals empty even while the
 * user is actively on a tracked app.
 *
 * This file is intentionally self-contained so the fallback can be
 * toggled off via `UsageTracker.ENABLE_EVENTS_FALLBACK` without touching
 * the rest of `UsageTracker`. To revert: set the flag to `false`. To
 * delete entirely: remove the call site and this file.
 *
 * ── Why this is safe (in this scope) ─────────────────────────────────
 * The original parser was retired because event-stream reconstruction
 * over arbitrary multi-hour windows drifts from Digital Wellbeing —
 * Android unreliably drops ACTIVITY_PAUSED on app switches, task
 * switcher, OEM launchers, split-screen, PIP. Phantom open sessions
 * then accumulate trailing time until end-of-stream.
 *
 * The fallback here narrows the blast radius:
 *   1. Window is short (< 23h, gated by caller).
 *   2. Only filtered (tracked) packages are counted — system apps and
 *      launchers that drop PAUSED most often are ignored.
 *   3. Unclosed sessions are bounded by `endTime` — a missed PAUSED
 *      cannot credit more than the window length.
 *   4. SCREEN_NON_INTERACTIVE closes all open sessions globally, so a
 *      backgrounded app with the screen off does not accumulate.
 *   5. A session is identified by (package, ACTIVITY CLASS), so the late
 *      `STOPPED` of the screen the user just navigated away from cannot
 *      close the screen they navigated TO. Android emits `PAUSED(A)` →
 *      `RESUMED(B)` → `STOPPED(A)` for an in-app navigation and all three
 *      carry the same package; matching on the package alone shut the
 *      session at `STOPPED(A)` and then credited nothing until the next
 *      `RESUMED`, which on an app that opens a full-screen activity every
 *      few minutes lost most of the session. Same rule, same reason, as
 *      `EventsWalker` in the app-blocker module — see its KDoc.
 *
 * Field logs from a Pixel 8 Pro show clean balanced events
 * (48 RESUMED / 48 PAUSED / 48 STOPPED) in the post-midnight window
 * that motivated this fallback, so reconstruction matches DW closely
 * on modern Pixel devices.
 */
object UsageEventsReconstructor {

    private const val TAG = "UsageEventsReconstructor"

    /**
     * Reconstruct per-package foreground time in `[startTime, endTime]`
     * by pairing RESUMED with the next PAUSED/STOPPED for each package.
     *
     * @return packageName → foreground time in milliseconds. Empty map
     *         if `queryEvents` throws or no tracked packages saw activity.
     */
    fun reconstruct(
        usm: UsageStatsManager,
        startTime: Long,
        endTime: Long,
        filterPackages: Set<String>,
    ): Map<String, Long> {
        val events = try {
            usm.queryEvents(startTime, endTime)
        } catch (e: Exception) {
            Log.w(TAG, "queryEvents threw: ${e.message}")
            return emptyMap()
        }

        val openResume = HashMap<String, OpenActivity>()
        val totals = HashMap<String, Long>()
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)

            // Screen off closes ALL open sessions globally — a tracked app
            // backgrounded with the screen off should not keep accumulating.
            if (e.eventType == UsageEvents.Event.SCREEN_NON_INTERACTIVE) {
                for ((pkg, open) in openResume) {
                    val duration = (e.timeStamp - open.startMs).coerceAtLeast(0)
                    totals[pkg] = (totals[pkg] ?: 0L) + duration
                }
                openResume.clear()
                continue
            }

            val pkg = e.packageName ?: continue
            if (pkg !in filterPackages) continue

            when (e.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    // A second RESUMED of the same app without an intervening
                    // close means its PAUSE was dropped. Credit what the old
                    // activity was owed up to here rather than overwriting the
                    // start and losing it, then open the new one.
                    val prior = openResume[pkg]
                    if (prior != null) {
                        val duration = (e.timeStamp - prior.startMs).coerceAtLeast(0)
                        totals[pkg] = (totals[pkg] ?: 0L) + duration
                    }
                    openResume[pkg] = OpenActivity(e.className, e.timeStamp)
                }
                UsageEvents.Event.ACTIVITY_PAUSED,
                UsageEvents.Event.ACTIVITY_STOPPED -> {
                    val open = openResume[pkg] ?: continue
                    // Point 5 above: close only the activity that is actually
                    // open. A null on either side still CLOSES here, which is
                    // the opposite of `EventsWalker`'s default and deliberate:
                    //   - There is no structural null in this walk. Both sides
                    //     come from the same live event stream, so a null means
                    //     the OEM does not populate `className` at all — rare
                    //     and suspicious, not the expected case the walker has
                    //     to handle for a session restored from `daily_state`.
                    //   - This total feeds the oracle's `max()` as the BUCKET
                    //     term. Nothing floors it afterwards, so an over-read
                    //     here becomes a sticky floor for the rest of the day,
                    //     while an under-read is simply covered by the walker.
                    //     Failing toward "close" is the cheaper mistake.
                    val closesOpen = e.className == null ||
                        open.className == null ||
                        e.className == open.className
                    if (!closesOpen) continue
                    openResume.remove(pkg)
                    val duration = (e.timeStamp - open.startMs).coerceAtLeast(0)
                    totals[pkg] = (totals[pkg] ?: 0L) + duration
                }
            }
        }

        // Close any session still open at end of stream — bounded by endTime.
        for ((pkg, open) in openResume) {
            val duration = (endTime - open.startMs).coerceAtLeast(0)
            totals[pkg] = (totals[pkg] ?: 0L) + duration
        }

        Log.i(
            TAG,
            "reconstructed: ${if (totals.isEmpty()) "(empty)" else totals.entries.joinToString { "${it.key}=${it.value / 60_000}m" }}"
        )
        return totals
    }

    /** The activity a package currently has open, and when it opened. */
    private data class OpenActivity(val className: String?, val startMs: Long)
}
