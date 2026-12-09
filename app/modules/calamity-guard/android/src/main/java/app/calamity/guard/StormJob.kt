package app.calamity.guard

import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.ComponentName
import android.content.Context
import android.util.Log

/**
 * Le réveil de l'orage : Android lance `Storm.check` toutes les 15 min environ (le plus court qu'il permet
 * sans service permanent), même appli fermée, et après un redémarrage du téléphone.
 */
class StormJob : JobService() {
  override fun onStartJob(params: JobParameters): Boolean {
    Thread {
      try {
        Storm.check(applicationContext)
      } catch (e: Exception) {
        Log.w(TAG, "check: ${e.message}")
      }
      // La Menace du widget d'accueil avance avec le temps du jour, même appli fermée.
      try {
        CityWidget.updateAll(applicationContext)
      } catch (e: Exception) {
        Log.w(TAG, "widget: ${e.message}")
      }
      jobFinished(params, false)
    }.start()
    return true
  }

  override fun onStopJob(params: JobParameters): Boolean = true

  companion object {
    private const val TAG = "CalamityStorm"
    private const val JOB_ID = 4212
    private const val PERIOD_MS = 15 * 60_000L

    /** Programme la vérification si elle ne l'est pas déjà. */
    fun schedule(ctx: Context) {
      val js = ctx.getSystemService(Context.JOB_SCHEDULER_SERVICE) as JobScheduler
      if (js.getPendingJob(JOB_ID) != null) return
      val job = JobInfo.Builder(JOB_ID, ComponentName(ctx, StormJob::class.java))
        .setPeriodic(PERIOD_MS)
        .setPersisted(true)
        .build()
      js.schedule(job)
    }
  }
}
