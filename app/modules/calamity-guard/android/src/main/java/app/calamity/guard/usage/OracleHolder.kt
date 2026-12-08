package app.calamity.guard.usage

import android.content.Context
import android.util.Log
import app.calamity.guard.GuardStore
import org.json.JSONObject

/**
 * Le compteur du jour, un seul par processus (repris d'Unfried). L'appli le lit en direct ; le service de
 * blocage le lira aussi quand l'appli est fermée. Créé à la première demande, puis `bootstrap()` reprend
 * la sauvegarde du jour ou recompte depuis minuit.
 */
object OracleHolder {

  private const val TAG = "OracleHolder"

  @Volatile
  private var instance: UsageOracle? = null

  fun get(context: Context): UsageOracle {
    instance?.let { return it }
    synchronized(this) {
      instance?.let { return it }
      val app = context.applicationContext
      val oracle = UsageOracle(
        clock = DefaultOracleClock(),
        os = UsageStatsOracleOs(app),
        persistence = PrefsOraclePersistence(app),
        trackedPkgsSource = OracleTrackedPkgsSource { GuardStore.tracked(app) },
      )
      try {
        oracle.bootstrap()
      } catch (e: Exception) {
        Log.w(TAG, "bootstrap failed on lazy init: ${e.message}")
      }
      instance = oracle
      return oracle
    }
  }

  /**
   * Recompte la journée depuis minuit : on efface la sauvegarde, et `bootstrap()` repart d'un recomptage
   * complet (FULL_REBUILD). Après l'ajout d'une appli suivie, ou quand l'accès à l'usage arrive.
   */
  fun rebuild(context: Context) {
    val oracle = get(context)
    GuardStore.prefs(context).edit().remove(GuardStore.ORACLE).commit()
    try {
      oracle.bootstrap()
    } catch (e: Exception) {
      Log.w(TAG, "rebuild failed: ${e.message}")
    }
  }
}

/** La sauvegarde du compteur, en JSON dans le stockage clé-valeur. */
class PrefsOraclePersistence(private val context: Context) : OraclePersistence {

  override fun read(): PersistedOracle {
    val raw = GuardStore.prefs(context).getString(GuardStore.ORACLE, null)
      ?: return PersistedOracle("", emptyMap(), null, null, null)
    val o = JSONObject(raw)
    val usage = HashMap<String, Long>()
    o.optJSONObject("usage")?.let { u -> u.keys().forEach { usage[it] = u.getLong(it) } }
    return PersistedOracle(
      date = o.optString("date", ""),
      pkgUsageSeconds = usage,
      lastTickMs = if (o.has("lastTickMs")) o.getLong("lastTickMs") else null,
      sessionPkg = if (o.has("sessionPkg")) o.getString("sessionPkg") else null,
      sessionStartMs = if (o.has("sessionStartMs")) o.getLong("sessionStartMs") else null,
    )
  }

  override fun write(state: PersistedOracle) {
    val o = JSONObject()
      .put("date", state.date)
      .put("usage", JSONObject(state.pkgUsageSeconds as Map<*, *>))
    state.lastTickMs?.let { o.put("lastTickMs", it) }
    state.sessionPkg?.let { o.put("sessionPkg", it) }
    state.sessionStartMs?.let { o.put("sessionStartMs", it) }
    GuardStore.prefs(context).edit().putString(GuardStore.ORACLE, o.toString()).apply()
  }
}
