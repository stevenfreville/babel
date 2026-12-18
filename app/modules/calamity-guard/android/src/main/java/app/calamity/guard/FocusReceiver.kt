package app.calamity.guard

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Les réveils du blocage en cours. Le téléphone vient de redémarrer, ou Calamity de se mettre à jour : le service est mort
 * avec, il repart tout de suite, sans attendre qu'on rouvre l'appli (Android permet ces deux réveils-là). Ou bien c'est
 * l'heure de fin, téléphone en veille (`endIntent`, posé par FocusGuardService).
 */
class FocusReceiver : BroadcastReceiver() {
  override fun onReceive(ctx: Context, intent: Intent) {
    val now = System.currentTimeMillis()
    val end = GuardStore.focusEnd(ctx)
    when (intent.action) {
      Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> {
        if (end > now) {
          try {
            FocusGuardService.start(ctx)
            Log.i(TAG, "blocage repris (${intent.action})")
          } catch (e: Exception) {
            Log.w(TAG, "blocage non repris: ${e.message}")
          }
        } else if (intent.action == Intent.ACTION_BOOT_COMPLETED && end > now - RECENT_MS) {
          // Fini pendant que le téléphone était éteint.
          FocusGuardService.tellDone(ctx, end)
        }
      }
      ACTION_END -> if (end in 1..now) {
        FocusGuardService.tellDone(ctx, end)
        FocusGuardService.stop(ctx)
      }
    }
  }

  companion object {
    private const val TAG = "CalamityFocus"
    private const val ACTION_END = "app.calamity.guard.FOCUS_END"
    /** une fin plus vieille que ça ne s'annonce plus au redémarrage */
    private const val RECENT_MS = 3 * 3_600_000L

    /** Le réveil de l'heure de fin, pour AlarmManager : un seul à la fois, le dernier posé remplace les autres. */
    fun endIntent(ctx: Context): PendingIntent = PendingIntent.getBroadcast(
      ctx, 0, Intent(ctx, FocusReceiver::class.java).setAction(ACTION_END),
      PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
    )
  }
}
