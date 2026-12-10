package app.calamity.guard

import android.app.WallpaperManager
import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Shader
import android.util.Log
import org.json.JSONObject
import java.io.File

/**
 * La cité hors de l'appli (lot 6, choix C de Steven) : la photo que Godot prend à l'accueil, caméra au repos
 * (`city.jpg` dans les fichiers de l'appli, src/city/photo.ts). Elle va dans le widget d'accueil, et sur
 * l'écran verrouillé si le réglage est allumé. Elle ne change que quand l'appli est ouverte : une image, pas
 * une cité vivante (le fond d'écran animé, choix A, viendra peut-être plus tard).
 */
object CityPhoto {
  private const val TAG = "CalamityPhoto"
  private const val FILE = "city.jpg"
  /** sans repère de Godot : la cité est sous le milieu de la photo, à 64 % de sa hauteur */
  private const val CITY_Y = 0.64f
  /** la part de la photo, à chaque bord, qui prolonge l'image dans un widget trop large */
  private const val EDGE = 0.12f
  /** les bandes de couleur de ce prolongement, de haut en bas : le ciel, puis le sable */
  private const val EDGE_ROWS = 6

  fun file(ctx: Context) = File(ctx.filesDir, FILE)

  /** Godot vient de poser une nouvelle photo : le widget se redessine, l'écran verrouillé suit s'il est choisi. */
  fun changed(ctx: Context): Boolean {
    val f = file(ctx)
    if (!f.exists()) return false
    val stamp = f.lastModified()
    if (stamp == GuardStore.photoStamp(ctx)) return false
    GuardStore.setPhotoStamp(ctx, stamp)
    CityWidget.updateAll(ctx)
    if (GuardStore.lockCity(ctx)) setLock(ctx)
    return true
  }

  /** La photo en fond de l'écran verrouillé (seulement lui : l'accueil garde son fond). */
  fun setLock(ctx: Context): Boolean {
    val bmp = BitmapFactory.decodeFile(file(ctx).path) ?: return false
    return try {
      WallpaperManager.getInstance(ctx).setBitmap(bmp, null, true, WallpaperManager.FLAG_LOCK)
      Log.i(TAG, "écran verrouillé: ${bmp.width}x${bmp.height}")
      true
    } catch (e: Exception) {
      Log.w(TAG, "écran verrouillé refusé: ${e.message}")
      false
    } finally {
      bmp.recycle()
    }
  }

  /** Réglage coupé : l'écran verrouillé reprend le fond de l'accueil. */
  fun clearLock(ctx: Context) {
    try {
      WallpaperManager.getInstance(ctx).clear(WallpaperManager.FLAG_LOCK)
    } catch (e: Exception) {
      Log.w(TAG, "écran verrouillé non rendu: ${e.message}")
    }
  }

  /**
   * La cité recadrée au rapport largeur / hauteur `aspect`, au plus `maxW` pixels de large. Le cadre suit
   * où Godot a vu la cité (`city.jpg.json`) : toute la ville, tour comprise, avec un peu d'air. Si elle ne
   * tient pas dans la photo à ce format (une haute tour dans un widget large), les côtés prolongent la
   * photo en sable flou, fondus dans l'image nette : l'œil complète.
   */
  fun crop(ctx: Context, aspect: Float, maxW: Int): Bitmap? {
    val f = file(ctx)
    if (!f.exists()) return null
    val src = BitmapFactory.decodeFile(f.path) ?: return null
    val w = src.width.toFloat()
    val h = src.height.toFloat()
    val box = box(ctx) ?: RectF(0.1f, CITY_Y - 0.12f, 0.9f, CITY_Y + 0.12f)
    // La ville en pixels, avec de l'air autour (plus au-dessus de la tour qu'au-dessous).
    val bw = (box.right - box.left) * w
    val bh = (box.bottom - box.top) * h
    val needH = bh * 1.22f
    val needW = bw * 1.1f
    var ch = maxOf(needH, needW / aspect)
    var cw = ch * aspect
    if (ch > h) {
      ch = h
      cw = ch * aspect
    }
    val cx = (box.left + box.right) / 2f * w
    val cy = ((box.top + box.bottom) / 2f - 0.02f) * h
    val top = (cy - ch / 2f).coerceIn(0f, h - ch)
    val outW = minOf(maxW, cw.toInt()).coerceAtLeast(1)
    val scale = outW / cw
    val outH = (ch * scale).toInt().coerceAtLeast(1)
    val out = Bitmap.createBitmap(outW, outH, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(out)
    val paint = Paint(Paint.FILTER_BITMAP_FLAG)
    if (cw <= w) {
      val left = (cx - cw / 2f).coerceIn(0f, w - cw)
      canvas.drawBitmap(src, Rect(left.toInt(), top.toInt(), (left + cw).toInt(), (top + ch).toInt()), Rect(0, 0, outW, outH), paint)
    } else {
      // Trop étroite : la bande entière de la photo au milieu ; chaque côté prolonge les couleurs du bord de
      // la photo du même côté (du sable et du ciel, jamais un rempart ni un bâtiment étiré en traînée).
      val band = Rect(0, top.toInt(), w.toInt(), (top + ch).toInt())
      val sharpW = w * scale
      val x0 = (outW - sharpW) / 2f
      val edge = (w * EDGE).toInt().coerceAtLeast(1)
      val sides = listOf(
        Rect(0, band.top, edge, band.bottom) to RectF(0f, 0f, x0 + sharpW * 0.2f, outH.toFloat()),
        Rect(w.toInt() - edge, band.top, w.toInt(), band.bottom) to RectF(x0 + sharpW * 0.8f, 0f, outW.toFloat(), outH.toFloat()),
      )
      for ((from, to) in sides) {
        val tiny = edgeColors(src, from)
        canvas.drawBitmap(tiny, null, to, paint)
        tiny.recycle()
      }
      val layer = canvas.saveLayer(0f, 0f, outW.toFloat(), outH.toFloat(), null)
      canvas.drawBitmap(src, band, RectF(x0, 0f, x0 + sharpW, outH.toFloat()), paint)
      // Les bords de l'image nette se fondent dans le flou.
      val fade = sharpW * 0.2f
      val mask = Paint().apply { xfermode = PorterDuffXfermode(PorterDuff.Mode.DST_IN) }
      mask.shader = LinearGradient(x0, 0f, x0 + sharpW, 0f,
        intArrayOf(0, Color.BLACK, Color.BLACK, 0),
        floatArrayOf(0f, fade / sharpW, 1f - fade / sharpW, 1f), Shader.TileMode.CLAMP)
      canvas.drawRect(x0, 0f, x0 + sharpW, outH.toFloat(), mask)
      canvas.restoreToCount(layer)
    }
    src.recycle()
    return out
  }

  /**
   * Les couleurs d'un bord de la photo, une par bande de haut en bas. Dans chaque bande, la moyenne des tons
   * du milieu : un rempart, une ombre ou un bâtiment, plus sombres que le sable autour, n'y comptent pas.
   */
  private fun edgeColors(src: Bitmap, from: Rect): Bitmap {
    val w = from.width()
    val h = from.height()
    val px = IntArray(w * h)
    src.getPixels(px, 0, w, from.left, from.top, w, h)
    val tiny = Bitmap.createBitmap(1, EDGE_ROWS, Bitmap.Config.ARGB_8888)
    val step = h / EDGE_ROWS.toFloat()
    for (i in 0 until EDGE_ROWS) {
      // Les bandes se recouvrent : le dégradé reste doux d'une à l'autre.
      val y0 = ((i - 0.4f) * step).toInt().coerceIn(0, h - 1)
      val y1 = ((i + 1.4f) * step).toInt().coerceIn(y0 + 1, h)
      val tones = ArrayList<Int>()
      for (y in y0 until y1 step 3) for (x in 0 until w step 3) tones.add(px[y * w + x])
      tones.sortBy { Color.red(it) * 3 + Color.green(it) * 6 + Color.blue(it) }
      val mid = tones.subList((tones.size * 0.4f).toInt(), maxOf((tones.size * 0.4f).toInt() + 1, (tones.size * 0.8f).toInt()))
      tiny.setPixel(0, i, Color.rgb(
        mid.sumOf { Color.red(it) } / mid.size,
        mid.sumOf { Color.green(it) } / mid.size,
        mid.sumOf { Color.blue(it) } / mid.size,
      ))
    }
    return tiny
  }

  /** Où Godot a vu la cité dans la photo, de 0 à 1 ; null si la photo n'en dit rien. */
  private fun box(ctx: Context): RectF? = try {
    val o = JSONObject(File(ctx.filesDir, "$FILE.json").readText())
    RectF(o.getDouble("l").toFloat(), o.getDouble("t").toFloat(), o.getDouble("r").toFloat(), o.getDouble("b").toFloat())
      .takeIf { it.width() > 0.05f && it.height() > 0.05f }
  } catch (e: Exception) {
    null
  }
}
