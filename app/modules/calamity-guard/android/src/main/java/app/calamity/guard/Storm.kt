package app.calamity.guard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import app.calamity.guard.usage.OracleHolder
import org.json.JSONArray
import org.json.JSONObject

/**
 * La calamité, appli fermée (docs/temps-ecran.md, « Rythme », et docs/calamites.md) : aux trois quarts de la
 * limite, un signe sans bruit ; à la limite du jour, le présage ; à la limite
 * + 10 min, une calamité de niveau 1 ; puis une d'un niveau de plus toutes les 30 min d'applis. Minuit
 * remet tout à zéro. Le présage et les calamités proposent « Bloquer 1 h », un focus d'une heure lancé
 * depuis la notification ; sur une calamité, il arrête l'escalade pour la soirée.
 *
 * Android fait passer `check` toutes les 15 min environ (StormJob, choix de Steven le 8 décembre : pas de
 * notification permanente, quitte à prévenir un peu en retard). Les seuils comptent en minutes d'applis,
 * pas en minutes d'horloge : un retard ne change que l'heure de la notification, pas les dégâts.
 *
 * Le natif ne connaît pas les règles : il note les calamités comme des faits, que TypeScript rejoue à
 * l'ouverture. Ce qu'il lui faut pour écrire ses notifications (limite, seuils, bâtiments touchés par niveau) lui est
 * poussé par l'appli (`setWatch`).
 */
object Storm {
  private const val TAG = "CalamityStorm"
  const val CHANNEL = "orage"
  /** la notification silencieuse des trois quarts de la limite (docs/calamites.md, phase « Elle approche ») */
  const val CHANNEL_SIGNS = "signes"
  const val NOTIFICATION_ID = 4211
  const val ACTION_BLOCK_HOUR = "app.calamity.guard.BLOCK_HOUR"
  const val EXTRA_LEVEL = "level"
  /** sans usage pendant ce temps après un présage ou une calamité : l'orage s'éloigne */
  private const val CALM_AFTER_MS = 10 * 60_000L

  /** Ce que l'appli pousse : la limite, les seuils, les bâtiments touchés par niveau (selon la population du moment). */
  private data class Watch(
    val limit: Double,
    val first: Double,
    val every: Double,
    val block: Int,
    val hits: List<Int>,
    val floors: Int,
    val floorLevel: Int,
    /** part de la limite où la calamité approche : la notification silencieuse */
    val omen: Double,
    /** les notifications coupées dans Réglages (`signes`, `calamites`) : l'orage passe, sans prévenir */
    val quiet: Set<String>,
  ) {
    fun hitsAt(level: Int): Int = if (hits.isEmpty()) 0 else hits[(level - 1).coerceIn(0, hits.size - 1)]
  }

  /**
   * Les réglages poussés par l'appli. La limite choisie pour demain (`nextLimit`) compte à partir de son minuit
   * (`nextFrom`), même si l'appli n'a pas été rouverte depuis.
   */
  private fun watch(ctx: Context, now: Long = System.currentTimeMillis()): Watch? {
    val json = GuardStore.watch(ctx) ?: return null
    return try {
      val o = JSONObject(json)
      val r = o.optJSONArray("hits") ?: JSONArray()
      val nextFrom = o.optLong("nextFrom", 0L)
      val tomorrow = o.has("nextLimit") && nextFrom in 1..now
      Watch(
        limit = if (tomorrow) o.getDouble("nextLimit") else o.getDouble("limit"),
        first = o.optDouble("first", 10.0),
        every = o.optDouble("every", 30.0),
        block = o.optInt("block", 60),
        hits = (0 until r.length()).map { r.getInt(it) },
        floors = o.optInt("floors", 0),
        floorLevel = o.optInt("floorLevel", 3),
        omen = o.optDouble("omen", 0.75),
        quiet = GuardStore.quiet(json),
      )
    } catch (e: Exception) {
      Log.w(TAG, "watch illisible: ${e.message}")
      null
    }
  }

  /**
   * La Menace du jour, de 0 à 100 comme dans l'appli (menacePercent, app/src/rules/phases.ts) : la part de la
   * limite déjà passée sur les applis suivies. 0 sans réglages, sans applis suivies ou sans accès à l'usage.
   */
  fun menace(ctx: Context, now: Long = System.currentTimeMillis()): Int {
    val w = watch(ctx, now) ?: return 0
    if (w.limit <= 0 || GuardStore.tracked(ctx, now).isEmpty() || !hasUsageAccess(ctx)) return 0
    val snap = OracleHolder.get(ctx).tick(now)
    val minutes = (snap.totalSeconds + GuardStore.carrySeconds(ctx, snap.dateYmd)) / 60.0
    return kotlin.math.floor(100 * minutes / w.limit).toInt().coerceIn(0, 100)
  }

  /** Les minutes du focus « Bloquer 1 h » (poussées par l'appli, 60 par défaut). */
  fun blockMinutes(ctx: Context): Int = watch(ctx)?.block ?: 60

  /**
   * Relit le temps du jour et fait avancer l'orage. Renvoie ce qui s'est passé, en une ligne (journal et
   * panneau de test).
   */
  fun check(ctx: Context, now: Long = System.currentTimeMillis()): String {
    val w = watch(ctx, now) ?: return "pas de réglages"
    if (GuardStore.tracked(ctx, now).isEmpty()) return "aucune appli suivie"
    if (!hasUsageAccess(ctx)) return "pas d'accès à l'usage"
    val snap = OracleHolder.get(ctx).tick(now)
    val today = snap.dateYmd
    val minutes = (snap.totalSeconds + GuardStore.carrySeconds(ctx, today)) / 60.0
    val day = GuardStore.stormDay(ctx, today)
    val grew = minutes > day.lastMinutes + 0.5
    val quietFor = if (grew || day.lastGrowMs == 0L) 0L else now - day.lastGrowMs
    day.lastMinutes = minutes
    if (grew || day.lastGrowMs == 0L) day.lastGrowMs = now

    val result: String
    if (GuardStore.focusEnd(ctx) > now) {
      result = "focus en cours"
    } else {
      // Le niveau atteint par le temps du jour ; un « Bloquer 1 h » sur une calamité fige l'orage ce soir.
      val over = minutes - w.limit - w.first
      val reached = if (over >= 0) 1 + (over / w.every).toInt() else 0
      val level = if (day.calm) day.level else reached
      result = when {
        level > day.level -> {
          for (l in day.level + 1..level) {
            GuardStore.addFact(ctx, JSONObject().put("kind", "calamity").put("id", "cal-$today-$l").put("at", now.toDouble()).put("level", l))
          }
          day.level = level
          day.presage = true
          day.away = false
          if ("calamites" !in w.quiet) notify(ctx, level, calamityTitle(ctx, w, level), calamityText(ctx, w, level), block = true)
          "calamité de niveau $level"
        }
        minutes >= w.limit && !day.presage -> {
          day.presage = true
          day.away = false
          if ("calamites" !in w.quiet) {
            notify(ctx, 0, ctx.getString(R.string.calamity_omen_title), ctx.getString(R.string.calamity_omen_text, w.first.toInt()), block = true)
          }
          "présage"
        }
        minutes >= w.limit * w.omen && !day.omen && !day.presage -> {
          day.omen = true
          val left = kotlin.math.ceil(w.limit - minutes).toInt().coerceAtLeast(1)
          if ("signes" !in w.quiet) {
            notify(ctx, 0, ctx.getString(R.string.calamity_sign_title), ctx.getString(R.string.calamity_sign_text, left), block = false, silent = true)
          }
          "signe à l'horizon"
        }
        day.presage && !day.away && !day.calm && quietFor >= CALM_AFTER_MS -> {
          day.away = true
          if ("calamites" !in w.quiet) {
            notify(ctx, 0, ctx.getString(R.string.calamity_away_title), ctx.getString(R.string.calamity_away_text), block = false)
          }
          "calamité éloignée"
        }
        else -> "rien (${minutes.toInt()} min sur ${w.limit.toInt()})"
      }
    }
    GuardStore.setStormDay(ctx, day)
    Log.i(TAG, "check: $result")
    return result
  }

  /** « Bloquer 1 h » touché sur une notification : un focus d'une heure, et plus d'escalade ce soir après une calamité. */
  fun onBlockHour(ctx: Context, level: Int, now: Long = System.currentTimeMillis()) {
    if (GuardStore.focusEnd(ctx) <= now) {
      val minutes = blockMinutes(ctx)
      GuardStore.setFocus(ctx, now, now + minutes * 60_000L)
      GuardStore.setNativeFocus(ctx, "block-$now", now, minutes)
    }
    if (level > 0) {
      val today = OracleHolder.get(ctx).getUsageTodaySync().dateYmd
      if (today.isNotEmpty()) {
        val day = GuardStore.stormDay(ctx, today)
        day.calm = true
        GuardStore.setStormDay(ctx, day)
      }
    }
    (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIFICATION_ID)
    Log.i(TAG, "bloquer 1 h (niveau $level)")
  }

  // --- Les textes (docs/temps-ecran.md, « Les notifications ») ---------------------------------------
  // Dans res/values (anglais) et res/values-fr (français), selon la langue du téléphone.

  // Jamais le nom de la calamité dans une notification (docs/calamites.md, 8 décembre) : il ne se dévoile
  // que dans l'appli, après la frappe.
  private fun calamityTitle(ctx: Context, w: Watch, level: Int): String = ctx.getString(
    when {
      level <= 1 -> R.string.calamity_strike_title_first
      level >= w.floorLevel && w.floors > 0 -> R.string.calamity_strike_title_tower
      else -> R.string.calamity_strike_title_again
    },
  )

  private fun calamityText(ctx: Context, w: Watch, level: Int): String {
    val n = w.hitsAt(level)
    val res = ctx.resources
    val hurt = if (n > 0) res.getQuantityString(R.plurals.calamity_hits, n, n) else ctx.getString(R.string.calamity_held)
    return when {
      level <= 1 -> ctx.getString(R.string.calamity_strike_text_first, hurt)
      level >= w.floorLevel && w.floors > 0 ->
        if (n > 0) res.getQuantityString(R.plurals.calamity_strike_text_tower_hits, n, n) else ctx.getString(R.string.calamity_strike_text_tower)
      level == w.floorLevel - 1 && w.floors > 0 -> ctx.getString(R.string.calamity_strike_text_warn, hurt, w.every.toInt())
      else -> ctx.getString(R.string.calamity_strike_text_again, hurt)
    }
  }

  // --- La notification ------------------------------------------------------------------------------

  /**
   * `silent` : sur le canal des signes, sans son ni bandeau, seulement dans le volet. Toutes partagent le même
   * identifiant : la suivante remplace la précédente, le volet ne garde que la dernière nouvelle.
   */
  private fun notify(ctx: Context, level: Int, title: String, text: String, block: Boolean, silent: Boolean = false) {
    val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val channel = NotificationChannel(CHANNEL, ctx.getString(R.string.calamity_channel_calamities), NotificationManager.IMPORTANCE_HIGH).apply {
        description = ctx.getString(R.string.calamity_channel_calamities_desc)
      }
      nm.createNotificationChannel(channel)
      val signs = NotificationChannel(CHANNEL_SIGNS, ctx.getString(R.string.calamity_channel_signs), NotificationManager.IMPORTANCE_LOW).apply {
        description = ctx.getString(R.string.calamity_channel_signs_desc)
      }
      nm.createNotificationChannel(signs)
    }
    val flags = PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
    val open = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
      PendingIntent.getActivity(ctx, 0, it, flags)
    }
    val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      Notification.Builder(ctx, if (silent) CHANNEL_SIGNS else CHANNEL)
    } else {
      legacyBuilder(ctx, silent)
    }
    b.setSmallIcon(R.drawable.calamity_orage)
      .setContentTitle(title)
      .setContentText(text)
      .setStyle(Notification.BigTextStyle().bigText(text))
      .setAutoCancel(true)
    if (open != null) b.setContentIntent(open)
    if (block) {
      val i = Intent(ctx, FocusGuardService::class.java).setAction(ACTION_BLOCK_HOUR).putExtra(EXTRA_LEVEL, level)
      val pi = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        PendingIntent.getForegroundService(ctx, 100 + level, i, flags)
      } else {
        PendingIntent.getService(ctx, 100 + level, i, flags)
      }
      b.addAction(Notification.Action.Builder(null, ctx.getString(R.string.calamity_block, blockMinutes(ctx) / 60), pi).build())
    }
    try {
      nm.notify(NOTIFICATION_ID, b.build())
    } catch (e: SecurityException) {
      Log.w(TAG, "notification refusée: ${e.message}")
    }
  }

  @Suppress("DEPRECATION")
  private fun legacyBuilder(ctx: Context, silent: Boolean) =
    Notification.Builder(ctx).setPriority(if (silent) Notification.PRIORITY_LOW else Notification.PRIORITY_HIGH)
}
