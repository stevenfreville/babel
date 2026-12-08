package app.calamity.guard

import android.app.ActivityManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.util.Log
import java.util.Calendar

/**
 * Le blocage pendant un focus (choix de Steven, 8 décembre) : quand une appli suivie passe au premier plan,
 * Calamity revient devant, sur l'écran du focus, qui dit quelle appli attend. Pas d'écran natif par-dessus
 * l'appli comme dans Unfried : l'écran de blocage est l'appli elle-même.
 *
 * Le service tourne pendant chaque focus, avec sa notification (« Chantier en cours », le compte à
 * rebours). S'il y a des applis suivies, il lit le journal d'Android chaque seconde, écran allumé, depuis le
 * début du focus : un focus
 * se lance toujours dans Calamity, donc toute appli bloquée ouverte ensuite y laisse une ouverture
 * (ACTIVITY_RESUMED). Chaque ouverture n'est traitée qu'une fois. Il s'arrête seul à la fin du focus, et
 * si Calamity n'est pas à l'écran, il prévient que le chantier est fini (lot 2, « Ta maison est debout »).
 *
 * Revenir devant depuis l'arrière-plan demande l'autorisation de superposition (Android l'accepte alors).
 * Le bouton « Bloquer 1 h » des notifications de l'orage démarre aussi ce service (Storm.onBlockHour).
 */
class FocusGuardService : Service() {
  private val handler = Handler(Looper.getMainLooper())
  private var running = false
  /** le focus suivi (son début) : un nouveau focus repart de zéro */
  private var focusStart = 0L
  /** le début de la prochaine lecture du journal */
  private var cursor = 0L
  /** la dernière ouverture lue, et la dernière qui a déjà ramené Calamity */
  private var lastPkg: String? = null
  private var lastAt = 0L
  private var actedAt = 0L

  private val tick = object : Runnable {
    override fun run() {
      if (!running) return
      val ctx = this@FocusGuardService
      val now = System.currentTimeMillis()
      val end = GuardStore.focusEnd(ctx)
      if (end <= now) {
        // Arrêté depuis l'appli, la fin est effacée (0) : rien à dire.
        if (end > 0L) finished(end)
        stopSelf()
        return
      }
      try {
        if (GuardStore.tracked(ctx).isNotEmpty() && hasUsageAccess(ctx)) poll(now)
      } catch (e: Exception) {
        Log.w(TAG, "poll: ${e.message}")
      }
      val awake = (getSystemService(Context.POWER_SERVICE) as PowerManager).isInteractive
      handler.postDelayed(this, if (awake) POLL_MS else ASLEEP_POLL_MS)
    }
  }

  override fun onBind(intent: Intent?): IBinder? = null

  override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
    // « Bloquer 1 h » touché sur une notification de l'orage : le focus d'une heure commence ici.
    if (intent?.action == Storm.ACTION_BLOCK_HOUR) Storm.onBlockHour(this, intent.getIntExtra(Storm.EXTRA_LEVEL, 0))
    val start = GuardStore.focusStart(this)
    val end = GuardStore.focusEnd(this)
    if (end <= System.currentTimeMillis()) {
      stopSelf()
      return START_NOT_STICKY
    }
    // Android peut refuser (un redémarrage par le système, appli fermée) : on s'arrête plutôt que planter.
    // L'appli relance le service à sa prochaine ouverture si le focus court encore.
    try {
      val n = notification(end)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
        startForeground(NOTIFICATION_ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
      } else {
        startForeground(NOTIFICATION_ID, n)
      }
    } catch (e: Exception) {
      Log.w(TAG, "startForeground refusé: ${e.message}")
      stopSelf()
      return START_NOT_STICKY
    }
    if (start != focusStart) {
      focusStart = start
      cursor = start
      lastPkg = null
      lastAt = 0L
      actedAt = 0L
    }
    if (!running) {
      running = true
      handler.post(tick)
    }
    return START_STICKY
  }

  override fun onDestroy() {
    running = false
    handler.removeCallbacks(tick)
    super.onDestroy()
  }

  private fun poll(now: Long) {
    val usm = getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    val events = usm.queryEvents(cursor, now)
    val e = UsageEvents.Event()
    while (events.hasNextEvent()) {
      events.getNextEvent(e)
      if (e.eventType == RESUMED && e.timeStamp >= lastAt) {
        lastPkg = e.packageName
        lastAt = e.timeStamp
      }
    }
    // Le journal arrive parfois avec un peu de retard : la lecture suivante reprend les dernières secondes.
    cursor = maxOf(focusStart, now - OVERLAP_MS)

    val pkg = lastPkg ?: return
    if (lastAt <= actedAt || pkg == packageName || pkg !in GuardStore.tracked(this)) return
    actedAt = lastAt
    bringBack(pkg, now)
  }

  /** Calamity revient devant, sur l'écran du focus ; l'appli sait laquelle a été bloquée. */
  private fun bringBack(pkg: String, now: Long) {
    val name = try {
      packageManager.getApplicationLabel(packageManager.getApplicationInfo(pkg, 0)).toString()
    } catch (_: Exception) {
      pkg
    }
    Log.i(TAG, "bloquée: $pkg")
    GuardStore.setBlocked(this, pkg, name, now)
    val launch = packageManager.getLaunchIntentForPackage(packageName) ?: return
    launch.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_RESET_TASK_IF_NEEDED)
    try {
      startActivity(launch)
    } catch (e: Exception) {
      Log.w(TAG, "retour refusé: ${e.message}")
    }
    CalamityGuardModule.emitBlocked(pkg, name, now)
  }

  /**
   * Le focus est arrivé au bout. Calamity à l'écran fait sa bulle ou sa fête elle-même ; sinon, une
   * notification dit ce que le focus a fini, avec le texte écrit par l'appli à son lancement.
   */
  private fun finished(end: Long) {
    val me = ActivityManager.RunningAppProcessInfo()
    ActivityManager.getMyMemoryState(me)
    if (me.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND) return
    if ("chantiers" in GuardStore.quiet(this)) return // coupée dans Réglages
    val (title, text) = GuardStore.focusDone(this, end) ?: (DONE_TITLE to DONE_TEXT)
    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val channel = NotificationChannel(DONE_CHANNEL, "Focus fini", NotificationManager.IMPORTANCE_DEFAULT).apply {
        description = "Ce que ton focus a bâti, quand il finit appli fermée"
      }
      nm.createNotificationChannel(channel)
    }
    val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
      PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }
    val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(this, DONE_CHANNEL) else Notification.Builder(this)
    b.setSmallIcon(R.drawable.calamity_focus)
      .setContentTitle(title)
      .setContentText(text)
      .setAutoCancel(true)
      .setWhen(end)
      .setShowWhen(true)
    if (open != null) b.setContentIntent(open)
    try {
      nm.notify(DONE_NOTIFICATION_ID, b.build())
    } catch (e: SecurityException) {
      Log.w(TAG, "notification de fin refusée: ${e.message}")
    }
  }

  private fun notification(end: Long): Notification {
    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
      val channel = NotificationChannel(CHANNEL, "Focus en cours", NotificationManager.IMPORTANCE_LOW).apply {
        description = "Le chantier en cours et l'heure où tes applis rouvrent"
        setShowBadge(false)
      }
      nm.createNotificationChannel(channel)
    }
    val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
      PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
    }
    val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(this, CHANNEL) else Notification.Builder(this)
    b.setSmallIcon(R.drawable.calamity_focus)
      .setContentTitle("Chantier en cours")
      .setContentText(if (GuardStore.tracked(this).isNotEmpty()) "Tes applis rouvrent à ${hour(end)}." else "Il finit à ${hour(end)}.")
      .setOngoing(true)
      .setWhen(end)
      .setShowWhen(true)
      .setUsesChronometer(true)
    if (open != null) b.setContentIntent(open)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) b.setChronometerCountDown(true)
    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
    return b.build()
  }

  /** « 14 h 45 » */
  private fun hour(ms: Long): String {
    val c = Calendar.getInstance().apply { timeInMillis = ms }
    return "${c.get(Calendar.HOUR_OF_DAY)} h ${c.get(Calendar.MINUTE).toString().padStart(2, '0')}"
  }

  companion object {
    private const val TAG = "CalamityFocus"
    private const val CHANNEL = "focus"
    private const val NOTIFICATION_ID = 4210
    private const val DONE_CHANNEL = "fin"
    private const val DONE_NOTIFICATION_ID = 4213
    /** la fin d'un focus lancé hors de l'appli (« Bloquer 1 h »), sans texte écrit par l'appli */
    private const val DONE_TITLE = "Ton focus est fini"
    private const val DONE_TEXT = "Tes applis sont rouvertes."
    /** ACTIVITY_RESUMED (Android 10), qui vaut MOVE_TO_FOREGROUND avant */
    private const val RESUMED = 1
    private const val POLL_MS = 1_000L
    private const val ASLEEP_POLL_MS = 5_000L
    private const val OVERLAP_MS = 10_000L

    fun start(ctx: Context) {
      val i = Intent(ctx, FocusGuardService::class.java)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i) else ctx.startService(i)
    }

    fun stop(ctx: Context) {
      ctx.stopService(Intent(ctx, FocusGuardService::class.java))
    }
  }
}
