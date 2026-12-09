package app.calamity.guard

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Color
import android.os.Bundle
import android.util.Log
import android.view.View
import android.widget.RemoteViews

/**
 * Le widget d'accueil (lot 6) : la photo de la cité (CityPhoto) et, en haut à gauche, la Menace du jour comme
 * dans l'appli (l'œil dans le nuage et un nombre de 0 à 100, jamais le temps d'applis). Redessiné quand la
 * photo change, quand la Menace bouge appli ouverte, et toutes les 15 min par la vérification de l'orage.
 * Toucher le widget ouvre Calamity.
 */
class CityWidget : AppWidgetProvider() {
  override fun onUpdate(ctx: Context, mgr: AppWidgetManager, ids: IntArray) {
    val pending = goAsync()
    Thread {
      try {
        ids.forEach { draw(ctx, mgr, it) }
      } finally {
        pending.finish()
      }
    }.start()
  }

  override fun onAppWidgetOptionsChanged(ctx: Context, mgr: AppWidgetManager, id: Int, opts: Bundle) {
    onUpdate(ctx, mgr, intArrayOf(id))
  }

  companion object {
    private const val TAG = "CalamityWidget"
    private val CREAM = Color.rgb(0xFF, 0xF4, 0xE2)
    private val EMBER = Color.rgb(0xFF, 0x80, 0x48)
    /** la photo du widget, au plus cette largeur en pixels (RemoteViews limite la mémoire des images) */
    private const val MAX_W = 720

    /** Redessine tous les widgets posés (aucun : rien à faire). Hors du fil principal : la Menace lit le journal. */
    fun updateAll(ctx: Context) {
      val mgr = AppWidgetManager.getInstance(ctx)
      val ids = mgr.getAppWidgetIds(ComponentName(ctx, CityWidget::class.java))
      ids.forEach { draw(ctx, mgr, it) }
    }

    /** Le widget tel qu'il serait, `w` × `h` dp (aperçu des outils de test, sans en poser un). */
    fun views(ctx: Context, wDp: Int, hDp: Int): RemoteViews {
      val v = RemoteViews(ctx.packageName, R.layout.calamity_widget)
      val bmp = CityPhoto.crop(ctx, wDp.toFloat() / hDp.coerceAtLeast(1), MAX_W)
      if (bmp != null) {
        v.setImageViewBitmap(R.id.calamity_widget_city, bmp)
        v.setViewVisibility(R.id.calamity_widget_empty, View.GONE)
      } else {
        v.setViewVisibility(R.id.calamity_widget_empty, View.VISIBLE)
      }
      val m = try {
        Storm.menace(ctx)
      } catch (e: Exception) {
        Log.w(TAG, "menace: ${e.message}")
        0
      }
      val tone = if (m >= 100) EMBER else CREAM
      v.setTextViewText(R.id.calamity_widget_menace, m.toString())
      v.setTextColor(R.id.calamity_widget_menace, tone)
      v.setInt(R.id.calamity_widget_menace_icon, "setColorFilter", tone)
      v.setContentDescription(R.id.calamity_widget_root, ctx.getString(R.string.calamity_widget_said, m))
      ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
        val open = PendingIntent.getActivity(ctx, 1, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
        v.setOnClickPendingIntent(R.id.calamity_widget_root, open)
      }
      return v
    }

    private fun draw(ctx: Context, mgr: AppWidgetManager, id: Int) {
      try {
        val o = mgr.getAppWidgetOptions(id)
        // En portrait : la largeur la plus petite et la hauteur la plus grande que le lanceur donne.
        val w = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250).coerceAtLeast(40)
        val h = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 120).coerceAtLeast(40)
        mgr.updateAppWidget(id, views(ctx, w, h))
      } catch (e: Exception) {
        Log.w(TAG, "widget $id: ${e.message}")
      }
    }
  }
}
