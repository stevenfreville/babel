package app.calamity.guard

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import app.calamity.guard.usage.DefaultOracleClock
import app.calamity.guard.usage.OracleHolder
import app.calamity.guard.usage.OracleSnapshot
import org.json.JSONArray
import org.json.JSONObject

/**
 * La calamité, appli fermée (docs/temps-ecran.md, « Rythme », et docs/calamites.md) : aux trois quarts de la
 * limite, un signe sans bruit ; à la limite du jour, le présage ; à la limite
 * + 10 min, une calamité de niveau 1 ; puis une d'un niveau de plus toutes les 30 min d'applis. Minuit
 * remet tout à zéro. Le présage passe toujours avant la première frappe : vu en retard, il laisse quand même ses
 * 10 min, et tout le reste se décale d'autant (`late`). Le présage et les calamités proposent « Bloquer 1 h », un focus
 * d'une heure lancé depuis la notification : la calamité s'éloigne, plus aucune frappe jusqu'à minuit. Arrêté en route,
 * il ne protège plus.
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
   * Les secondes qui comptent aujourd'hui : les applis suivies, celles retirées dans la journée, moins ce qui précède la
   * mise en place le premier jour. À lire seulement avec l'accès à l'usage.
   */
  fun secondsToday(ctx: Context, snap: OracleSnapshot): Long {
    val total = snap.totalSeconds + GuardStore.carrySeconds(ctx, snap.dateYmd)
    return (total - GuardStore.beforeStart(ctx, snap.dateYmd, total)).coerceAtLeast(0L)
  }

  /**
   * La Menace du jour, de 0 à 100 comme dans l'appli (menacePercent, app/src/rules/phases.ts) : la part de la
   * limite déjà passée sur les applis suivies. 0 sans réglages, sans applis suivies ou sans accès à l'usage.
   */
  fun menace(ctx: Context, now: Long = System.currentTimeMillis()): Int {
    val w = watch(ctx, now) ?: return 0
    if (w.limit <= 0 || GuardStore.tracked(ctx, now).isEmpty() || !hasUsageAccess(ctx)) return 0
    val snap = OracleHolder.get(ctx).tick(now)
    val minutes = secondsToday(ctx, snap) / 60.0
    return kotlin.math.floor(100 * minutes / w.limit).toInt().coerceIn(0, 100)
  }

  /** Les minutes du focus « Bloquer 1 h » (poussées par l'appli, 60 par défaut). */
  fun blockMinutes(ctx: Context): Int = watch(ctx)?.block ?: 60

  /**
   * Relit le temps du jour et fait avancer l'orage. Renvoie ce qui s'est passé, en une ligne (journal et
   * panneau de test). `tell` faux : appli ouverte, elle montre tout elle-même, pas de notification.
   */
  @Synchronized
  fun check(ctx: Context, now: Long = System.currentTimeMillis(), tell: Boolean = true): String {
    val w = watch(ctx, now) ?: return "pas de réglages"
    if (GuardStore.tracked(ctx, now).isEmpty()) return "aucune appli suivie"
    if (!hasUsageAccess(ctx)) return "pas d'accès à l'usage"
    val snap = OracleHolder.get(ctx).tick(now)
    val today = snap.dateYmd
    val minutes = secondsToday(ctx, snap) / 60.0
    val day = GuardStore.stormDay(ctx, today)
    val grew = minutes > day.lastMinutes + 0.5
    val quietFor = if (grew || day.lastGrowMs == 0L) 0L else now - day.lastGrowMs
    day.lastMinutes = minutes
    if (grew || day.lastGrowMs == 0L) day.lastGrowMs = now

    val result: String
    if (GuardStore.focusEnd(ctx) > now) {
      result = "focus en cours"
    } else if (day.calm) {
      result = "éloignée jusqu'à minuit"
    } else {
      // Le présage d'abord, même si Android passe après l'heure de la première frappe : elle attend qu'il ait prévenu.
      val warn = minutes >= w.limit && !day.presage
      if (warn) {
        day.presage = true
        day.away = false
        day.late = minutes - w.limit
      }
      // Le niveau atteint par le temps du jour.
      val over = minutes - w.limit - day.late - w.first
      val level = if (over >= 0) 1 + (over / w.every).toInt() else 0
      result = when {
        warn -> {
          if (tell && "calamites" !in w.quiet) {
            notify(ctx, 0, ctx.getString(R.string.calamity_omen_title), ctx.getString(R.string.calamity_omen_text, w.first.toInt()), block = true)
          }
          "présage"
        }
        level > day.level -> {
          for (l in day.level + 1..level) {
            GuardStore.addFact(ctx, JSONObject().put("kind", "calamity").put("id", "cal-$today-$l").put("at", now.toDouble()).put("level", l))
          }
          day.level = level
          day.away = false
          if (tell && "calamites" !in w.quiet) notify(ctx, level, calamityTitle(ctx, w, level), calamityText(ctx, w, level), block = true)
          "calamité de niveau $level"
        }
        minutes >= w.limit * w.omen && !day.omen && !day.presage -> {
          day.omen = true
          val left = kotlin.math.ceil(w.limit - minutes).toInt().coerceAtLeast(1)
          if (tell && "signes" !in w.quiet) {
            notify(ctx, 0, ctx.getString(R.string.calamity_sign_title), ctx.getString(R.string.calamity_sign_text, left), block = false, silent = true)
          }
          "signe à l'horizon"
        }
        day.presage && !day.away && quietFor >= CALM_AFTER_MS -> {
          day.away = true
          if (tell && "calamites" !in w.quiet) {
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

  private fun today(now: Long): String = DefaultOracleClock().localDateYmd(now)

  /**
   * « Bloquer 1 h » touché sur une notification : un focus d'une heure, et la calamité du jour s'éloigne. Une notification
   * de la veille, touchée après minuit, bloque sans rien éloigner : la journée neuve n'a encore rien vu venir.
   */
  @Synchronized
  fun onBlockHour(ctx: Context, now: Long = System.currentTimeMillis()) {
    val day = GuardStore.stormDay(ctx, today(now))
    val calm = day.presage || day.level > 0
    if (GuardStore.focusEnd(ctx) <= now) {
      val minutes = blockMinutes(ctx)
      val end = now + minutes * 60_000L
      GuardStore.setFocus(ctx, now, end)
      GuardStore.setNativeFocus(ctx, "block-$now", now, minutes, calm)
      if (calm) {
        GuardStore.setFocusLive(ctx, end, ctx.getString(R.string.calamity_away_title))
        GuardStore.setFocusDone(ctx, end, ctx.getString(R.string.calamity_done_title), ctx.getString(R.string.calamity_done_away))
      }
    }
    if (calm) setCalm(ctx, GuardStore.focusEnd(ctx), now)
    (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIFICATION_ID)
    Log.i(TAG, if (calm) "bloquer 1 h, elle s'éloigne" else "bloquer 1 h")
  }

  /**
   * « Bloquer 1 h » dans l'appli, jusqu'à `end` : la calamité s'éloigne et ne revient plus aujourd'hui. `end` passé ou nul :
   * un blocage vient d'être arrêté en route, et si c'est lui qui l'éloignait, elle revient.
   */
  @Synchronized
  fun setCalm(ctx: Context, end: Long, now: Long = System.currentTimeMillis()) {
    val day = GuardStore.stormDay(ctx, today(now))
    if (end > now) {
      day.calm = true
      day.calmEnd = end
      (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).cancel(NOTIFICATION_ID)
    } else {
      if (!day.calm || day.calmEnd <= now) return
      day.calm = false
      day.calmEnd = 0L
    }
    GuardStore.setStormDay(ctx, day)
  }

  /**
   * Où en est la calamité du jour, pour l'appli : éloignée, et de combien de minutes le présage a tardé. Limite passée
   * sans présage, `check` le donnera à son prochain passage : son retard se compte déjà, sinon l'appli qui s'ouvre
   * montrerait une frappe qui n'a pas eu lieu.
   */
  fun state(ctx: Context, seconds: Long, now: Long = System.currentTimeMillis()): Pair<Boolean, Double> {
    val day = GuardStore.stormDay(ctx, today(now))
    val limit = watch(ctx, now)?.limit ?: 0.0
    val late = if (!day.presage && limit > 0) (seconds / 60.0 - limit).coerceAtLeast(0.0) else day.late
    return day.calm to late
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
      val i = Intent(ctx, FocusGuardService::class.java).setAction(ACTION_BLOCK_HOUR)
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
