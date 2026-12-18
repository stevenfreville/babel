package app.calamity.guard

import android.content.Context
import android.content.SharedPreferences
import android.util.Log
import org.json.JSONArray
import org.json.JSONObject

/**
 * Ce que le natif garde entre deux lancements, dans un simple stockage clé-valeur (à la place de la base
 * SQLite d'Unfried) : les applis suivies (comptées, et bloquées pendant un focus), l'état du compteur du
 * jour, le temps des applis retirées aujourd'hui (retirer Instagram après une heure dessus ne doit pas
 * effacer cette heure), le focus en cours et la dernière appli bloquée.
 * L'appli (TypeScript) pousse les applis suivies ; le service les lira aussi quand l'appli est fermée.
 */
object GuardStore {
  private const val PREFS = "calamity_guard"
  private const val TRACKED = "tracked"
  private const val TRACKED_NEXT = "tracked_next"
  private const val TRACKED_FROM = "tracked_from"
  private const val CARRY_DATE = "carry_date"
  private const val CARRY_SECONDS = "carry_seconds"
  private const val COUNTED = "counted"
  private const val BASE_DATE = "base_date"
  private const val BASE_SECONDS = "base_seconds"
  private const val FOCUS_START = "focus_start"
  private const val FOCUS_END = "focus_end"
  private const val BLOCKED_PKG = "blocked_pkg"
  private const val BLOCKED_NAME = "blocked_name"
  private const val BLOCKED_AT = "blocked_at"
  private const val WATCH = "watch"
  private const val STORM_DAY = "storm_day"
  private const val FACTS = "facts"
  private const val NATIVE_FOCUS = "native_focus"
  private const val DONE_END = "done_end"
  private const val DONE_TITLE = "done_title"
  private const val DONE_TEXT = "done_text"
  private const val DONE_TOLD = "done_told"
  private const val LIVE_END = "live_end"
  private const val LIVE_TITLE = "live_title"
  private const val LOCK_CITY = "lock_city"
  private const val PHOTO_STAMP = "photo_stamp"
  const val ORACLE = "oracle"

  fun prefs(ctx: Context): SharedPreferences =
    ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

  /**
   * Les applis suivies du jour. Un changement choisi dans Réglages ne compte qu'à partir du lendemain : passé son
   * minuit, les applis de demain deviennent celles du jour, ici, au premier qui les lit (le compteur, l'orage,
   * le blocage), même appli fermée.
   */
  fun tracked(ctx: Context, now: Long = System.currentTimeMillis()): Set<String> {
    val p = prefs(ctx)
    val from = p.getLong(TRACKED_FROM, 0L)
    if (from in 1..now) {
      val next = p.getStringSet(TRACKED_NEXT, null)?.toSet() ?: emptySet()
      p.edit().putStringSet(TRACKED, HashSet(next)).remove(TRACKED_NEXT).remove(TRACKED_FROM).commit()
      return next
    }
    return p.getStringSet(TRACKED, null)?.toSet() ?: emptySet()
  }

  fun setTracked(ctx: Context, pkgs: Set<String>) {
    prefs(ctx).edit().putStringSet(TRACKED, HashSet(pkgs)).apply()
  }

  /** Les applis suivies à partir de `from` (le prochain minuit, en ms) ; `from` à 0 : aucun changement prévu. */
  fun setTrackedNext(ctx: Context, pkgs: Set<String>, from: Long) {
    val e = prefs(ctx).edit()
    if (from <= 0L) e.remove(TRACKED_NEXT).remove(TRACKED_FROM)
    else e.putStringSet(TRACKED_NEXT, HashSet(pkgs)).putLong(TRACKED_FROM, from)
    e.apply()
  }

  /** Vrai si la dernière lecture du compteur avait l'accès à l'usage (sinon, il faut tout recompter). */
  fun counted(ctx: Context): Boolean = prefs(ctx).getBoolean(COUNTED, false)

  fun setCounted(ctx: Context, on: Boolean) {
    prefs(ctx).edit().putBoolean(COUNTED, on).apply()
  }

  /** Le focus en cours, en millisecondes depuis 1970 ; 0 sans focus. Le service le relit s'il redémarre. */
  fun focusStart(ctx: Context): Long = prefs(ctx).getLong(FOCUS_START, 0L)

  fun focusEnd(ctx: Context): Long = prefs(ctx).getLong(FOCUS_END, 0L)

  fun setFocus(ctx: Context, start: Long, end: Long) {
    prefs(ctx).edit().putLong(FOCUS_START, start).putLong(FOCUS_END, end).apply()
  }

  /**
   * Ce que dira la notification de fin du focus qui finit à `end` (« Ta maison est debout »), écrit par l'appli
   * qui connaît les règles. Gardé avec sa fin : un autre focus (« Bloquer 1 h ») ne reprend pas ce texte-là.
   */
  fun setFocusDone(ctx: Context, end: Long, title: String, text: String) {
    prefs(ctx).edit().putLong(DONE_END, end).putString(DONE_TITLE, title).putString(DONE_TEXT, text).apply()
  }

  /** Le texte de fin du focus qui finit à `end`, s'il a été écrit pour lui : (titre, texte). */
  fun focusDone(ctx: Context, end: Long): Pair<String, String>? {
    val p = prefs(ctx)
    if (p.getLong(DONE_END, 0L) != end) return null
    val title = p.getString(DONE_TITLE, null) ?: return null
    return title to (p.getString(DONE_TEXT, null) ?: "")
  }

  /**
   * Le titre de la notification du focus qui finit à `end`, pendant qu'il court (« Ta maison en chantier »),
   * écrit par l'appli. Gardé avec sa fin, comme le texte de fin.
   */
  fun setFocusLive(ctx: Context, end: Long, title: String) {
    prefs(ctx).edit().putLong(LIVE_END, end).putString(LIVE_TITLE, title).apply()
  }

  fun focusLive(ctx: Context, end: Long): String? {
    val p = prefs(ctx)
    return if (p.getLong(LIVE_END, 0L) == end) p.getString(LIVE_TITLE, null) else null
  }

  /** Le réglage « Écran verrouillé » : la photo de la cité y est posée à chaque changement (CityPhoto). */
  fun lockCity(ctx: Context): Boolean = prefs(ctx).getBoolean(LOCK_CITY, false)

  fun setLockCity(ctx: Context, on: Boolean) {
    prefs(ctx).edit().putBoolean(LOCK_CITY, on).apply()
  }

  /** La date de la dernière photo déjà posée (widget, écran verrouillé) : la même n'est pas reposée. */
  fun photoStamp(ctx: Context): Long = prefs(ctx).getLong(PHOTO_STAMP, 0L)

  fun setPhotoStamp(ctx: Context, stamp: Long) {
    prefs(ctx).edit().putLong(PHOTO_STAMP, stamp).apply()
  }

  fun clearFocus(ctx: Context) {
    prefs(ctx).edit().remove(FOCUS_START).remove(FOCUS_END).remove(NATIVE_FOCUS)
      .remove(DONE_END).remove(DONE_TITLE).remove(DONE_TEXT).remove(LIVE_END).remove(LIVE_TITLE).apply()
  }

  /** La fin du dernier blocage annoncée (notification, ou vue dans l'appli) : une fin ne s'annonce qu'une fois. */
  fun doneTold(ctx: Context): Long = prefs(ctx).getLong(DONE_TOLD, 0L)

  fun setDoneTold(ctx: Context, end: Long) {
    prefs(ctx).edit().putLong(DONE_TOLD, end).apply()
  }

  /**
   * Un focus lancé par « Bloquer 1 h », appli fermée : l'appli l'adopte à son ouverture. S'il en attendait déjà un autre,
   * fini sans que l'appli se rouvre, il devient un fait : son heure compte aussi. `calm` : il éloigne la calamité.
   */
  fun setNativeFocus(ctx: Context, id: String, start: Long, minutes: Int, calm: Boolean) {
    prefs(ctx).getString(NATIVE_FOCUS, null)?.let { old ->
      try {
        val f = JSONObject(old)
        val from = f.getDouble("start")
        addFact(ctx, JSONObject().put("kind", "focus").put("id", f.getString("id")).put("start", from)
          .put("end", from + f.getInt("minutes") * 60_000.0).put("stopped", false))
      } catch (e: Exception) {
        Log.w("CalamityStorm", "blocage précédent illisible: ${e.message}")
      }
    }
    val o = JSONObject().put("id", id).put("start", start.toDouble()).put("minutes", minutes).put("calm", calm)
    prefs(ctx).edit().putString(NATIVE_FOCUS, o.toString()).apply()
  }

  // --- L'orage -------------------------------------------------------------------------------------

  /** Les réglages de l'orage poussés par l'appli (JSON, lu par Storm). */
  fun watch(ctx: Context): String? = prefs(ctx).getString(WATCH, null)

  fun setWatch(ctx: Context, json: String) {
    prefs(ctx).edit().putString(WATCH, json).apply()
  }

  /** Les notifications coupées dans Réglages, lues dans les réglages de l'orage (`quiet`). */
  fun quiet(json: String?): Set<String> = try {
    val a = json?.let { JSONObject(it).optJSONArray("quiet") }
    if (a == null) emptySet() else (0 until a.length()).map { a.getString(it) }.toSet()
  } catch (e: Exception) {
    emptySet()
  }

  fun quiet(ctx: Context): Set<String> = quiet(watch(ctx))

  /** Où en est l'orage aujourd'hui ; un autre jour repart de zéro (la remise à zéro de minuit). */
  class StormDay(
    val date: String,
    var presage: Boolean = false,
    /** la notification silencieuse des trois quarts est partie */
    var omen: Boolean = false,
    var level: Int = 0,
    /** minutes d'applis entre la limite et le présage, quand Android a vérifié en retard : tout le reste attend autant */
    var late: Double = 0.0,
    /** « Bloquer 1 h » : la calamité s'est éloignée, plus rien jusqu'à minuit */
    var calm: Boolean = false,
    /** la fin du blocage qui l'a éloignée : arrêté avant, elle revient */
    var calmEnd: Long = 0L,
    var away: Boolean = false,
    var lastMinutes: Double = 0.0,
    var lastGrowMs: Long = 0L,
  )

  fun stormDay(ctx: Context, today: String): StormDay {
    val json = prefs(ctx).getString(STORM_DAY, null) ?: return StormDay(today)
    return try {
      val o = JSONObject(json)
      if (o.getString("date") != today) return StormDay(today)
      StormDay(
        date = today,
        presage = o.optBoolean("presage"),
        omen = o.optBoolean("omen"),
        level = o.optInt("level"),
        late = o.optDouble("late", 0.0),
        calm = o.optBoolean("calm"),
        calmEnd = o.optLong("calmEnd", 0L),
        away = o.optBoolean("away"),
        lastMinutes = o.optDouble("lastMinutes", 0.0),
        lastGrowMs = o.optLong("lastGrowMs", 0L),
      )
    } catch (_: Exception) {
      StormDay(today)
    }
  }

  fun setStormDay(ctx: Context, d: StormDay) {
    val o = JSONObject()
      .put("date", d.date).put("presage", d.presage).put("omen", d.omen).put("level", d.level).put("late", d.late)
      .put("calm", d.calm).put("calmEnd", d.calmEnd).put("away", d.away).put("lastMinutes", d.lastMinutes).put("lastGrowMs", d.lastGrowMs)
    prefs(ctx).edit().putString(STORM_DAY, o.toString()).apply()
  }

  /** Un fait pour l'appli (une calamité), gardé jusqu'à ce qu'elle le prenne. */
  @Synchronized
  fun addFact(ctx: Context, fact: JSONObject) {
    val list = try { JSONArray(prefs(ctx).getString(FACTS, "[]")) } catch (_: Exception) { JSONArray() }
    for (i in 0 until list.length()) if (list.getJSONObject(i).optString("id") == fact.optString("id")) return
    list.put(fact)
    prefs(ctx).edit().putString(FACTS, list.toString()).commit()
  }

  /** Les faits pas encore rejoués et le focus « Bloquer 1 h » à adopter (JSON), puis on les oublie. */
  @Synchronized
  fun takeStorm(ctx: Context): String {
    val p = prefs(ctx)
    val facts = p.getString(FACTS, "[]") ?: "[]"
    val focus = p.getString(NATIVE_FOCUS, null)
    p.edit().remove(FACTS).remove(NATIVE_FOCUS).commit()
    return "{\"facts\":$facts,\"focus\":${focus ?: "null"}}"
  }

  /** La dernière appli bloquée, que l'appli affiche en revenant au premier plan. */
  fun setBlocked(ctx: Context, pkg: String, name: String, at: Long) {
    prefs(ctx).edit().putString(BLOCKED_PKG, pkg).putString(BLOCKED_NAME, name).putLong(BLOCKED_AT, at).apply()
  }

  /** Rend la dernière appli bloquée et l'oublie ; null s'il n'y en a pas. */
  fun takeBlocked(ctx: Context): Map<String, Any>? {
    val p = prefs(ctx)
    val pkg = p.getString(BLOCKED_PKG, null) ?: return null
    val out = mapOf("pkg" to pkg, "name" to (p.getString(BLOCKED_NAME, null) ?: pkg), "at" to p.getLong(BLOCKED_AT, 0L).toDouble())
    p.edit().remove(BLOCKED_PKG).remove(BLOCKED_NAME).remove(BLOCKED_AT).apply()
    return out
  }

  /** Les secondes des applis retirées aujourd'hui (`today` : AAAA-MM-JJ), 0 un autre jour. */
  fun carrySeconds(ctx: Context, today: String): Long {
    val p = prefs(ctx)
    return if (p.getString(CARRY_DATE, null) == today) p.getLong(CARRY_SECONDS, 0L) else 0L
  }

  fun addCarry(ctx: Context, today: String, seconds: Long) {
    if (seconds <= 0L) return
    val total = carrySeconds(ctx, today) + seconds
    prefs(ctx).edit().putString(CARRY_DATE, today).putLong(CARRY_SECONDS, total).apply()
  }

  /**
   * Le premier jour (`today`), la journée ne compte qu'à partir de la fin de la mise en place : installer Calamity le soir
   * après trois heures d'applis n'attire pas cinq calamités d'un coup. Ce qui précède est retenu à la prochaine lecture
   * (`beforeStart`), quand l'accès à l'usage est là.
   */
  fun startToday(ctx: Context, today: String) {
    prefs(ctx).edit().putString(BASE_DATE, today).putLong(BASE_SECONDS, -1L).apply()
  }

  /** Les secondes du jour d'avant la mise en place, à retirer de `total` ; 0 tous les autres jours. */
  @Synchronized
  fun beforeStart(ctx: Context, today: String, total: Long): Long {
    val p = prefs(ctx)
    if (p.getString(BASE_DATE, null) != today) return 0L
    val base = p.getLong(BASE_SECONDS, -1L)
    if (base >= 0L) return base
    p.edit().putLong(BASE_SECONDS, total).apply()
    return total
  }
}
