package app.calamity.guard

import android.content.Context
import android.content.SharedPreferences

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
  private const val CARRY_DATE = "carry_date"
  private const val CARRY_SECONDS = "carry_seconds"
  private const val COUNTED = "counted"
  private const val FOCUS_START = "focus_start"
  private const val FOCUS_END = "focus_end"
  private const val BLOCKED_PKG = "blocked_pkg"
  private const val BLOCKED_NAME = "blocked_name"
  private const val BLOCKED_AT = "blocked_at"
  const val ORACLE = "oracle"

  fun prefs(ctx: Context): SharedPreferences =
    ctx.applicationContext.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

  fun tracked(ctx: Context): Set<String> = prefs(ctx).getStringSet(TRACKED, null)?.toSet() ?: emptySet()

  fun setTracked(ctx: Context, pkgs: Set<String>) {
    prefs(ctx).edit().putStringSet(TRACKED, HashSet(pkgs)).apply()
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

  fun clearFocus(ctx: Context) {
    prefs(ctx).edit().remove(FOCUS_START).remove(FOCUS_END).apply()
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
}
