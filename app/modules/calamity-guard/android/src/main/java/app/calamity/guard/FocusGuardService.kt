package app.calamity.guard

import android.app.ActivityManager
import android.app.AlarmManager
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
import android.graphics.Color
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle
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
 * Le service tourne pendant chaque focus, avec sa notification en direct (lot 6) : le chantier en titre,
 * écrit par l'appli, le compte à rebours, et une barre qui avance (redessinée toutes les 30 s). Sur
 * Android 16 et plus, elle demande à monter en « Live Update » : une puce avec le compte à rebours dans la
 * barre d'état, et la notification en haut de l'écran verrouillé. S'il y a des applis suivies, il lit le journal d'Android chaque seconde, écran allumé, et
 * ramène Calamity si la dernière appli passée au premier plan (ACTIVITY_RESUMED) est bloquée, même ouverte avant le
 * début (« Bloquer 1 h » touché par-dessus elle). Chaque ouverture n'est traitée qu'une fois. Un redémarrage du
 * téléphone ou une mise à jour de l'appli l'arrête : FocusReceiver le relance. Il s'arrête seul à la fin du focus, et
 * si Calamity n'est pas à l'écran, il prévient que le chantier est fini (lot 2, « Ta maison est debout »).
 *
 * Revenir devant depuis l'arrière-plan demande l'autorisation de superposition (Android l'accepte alors).
 * Le bouton « Bloquer 1 h » des notifications de l'orage démarre aussi ce service (Storm.onBlockHour). Téléphone en
 * veille, deux alarmes le réveillent à l'heure de fin (armEnd).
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
        if (end > 0L) tellDone(ctx, end)
        stopSelf()
        return
      }
      if (now - liveAt >= LIVE_MS) refresh(ctx)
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
    if (intent?.action == Storm.ACTION_BLOCK_HOUR) Storm.onBlockHour(this)
    val start = GuardStore.focusStart(this)
    val end = GuardStore.focusEnd(this)
    // Android peut refuser (un redémarrage par le système, appli fermée) : on s'arrête plutôt que planter.
    // L'appli relance le service à sa prochaine ouverture si le focus court encore.
    try {
      val n = notification(this, start, end)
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
    // Déjà fini : rien à garder. Après startForeground seulement, Android tue une appli qui ne l'appelle pas.
    if (end <= System.currentTimeMillis()) {
      stopSelf()
      return START_NOT_STICKY
    }
    if (start != focusStart) {
      focusStart = start
      // Depuis une notification ou après un redémarrage, l'appli à bloquer peut déjà être à l'écran : elle s'est ouverte
      // avant le début, donc la première lecture remonte plus loin.
      cursor = start - LOOKBACK_MS
      lastPkg = null
      lastAt = 0L
      actedAt = 0L
    }
    alive = true
    liveAt = System.currentTimeMillis()
    armEnd(end)
    if (!running) {
      running = true
      handler.post(tick)
    }
    return START_STICKY
  }

  override fun onDestroy() {
    alive = false
    running = false
    handler.removeCallbacks(tick)
    (getSystemService(Context.ALARM_SERVICE) as AlarmManager).cancel(onEnd)
    super.onDestroy()
  }

  /** L'heure de fin, téléphone en veille : le compte à rebours du service dort avec lui, une alarme non. */
  private val onEnd = AlarmManager.OnAlarmListener {
    handler.removeCallbacks(tick)
    tick.run()
  }

  /**
   * Deux réveils à l'heure de fin : le premier, précis, vit avec le service ; le second passe même en veille profonde,
   * parfois quelques minutes après (FocusReceiver). Le premier arrivé annonce la fin, l'autre ne dit rien.
   */
  private fun armEnd(end: Long) {
    val alarms = getSystemService(Context.ALARM_SERVICE) as AlarmManager
    try {
      alarms.setExact(AlarmManager.RTC_WAKEUP, end, TAG, onEnd, handler)
    } catch (e: SecurityException) {
      Log.i(TAG, "alarme précise refusée: ${e.message}") // Android 12 et 13 la réservent aux réveils
    }
    try {
      alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, end, FocusReceiver.endIntent(this))
    } catch (e: Exception) {
      Log.w(TAG, "alarme de fin refusée: ${e.message}")
    }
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

  companion object {
    /**
     * Le focus est arrivé au bout. Calamity à l'écran fait sa bulle ou sa fête elle-même ; sinon, une notification dit ce
     * que le focus a fini, avec le texte écrit par l'appli à son lancement. Une seule fois par focus.
     */
    fun tellDone(ctx: Context, end: Long) {
      if (GuardStore.doneTold(ctx) == end) return
      GuardStore.setDoneTold(ctx, end)
      val me = ActivityManager.RunningAppProcessInfo()
      ActivityManager.getMyMemoryState(me)
      if (me.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND) return
      if ("chantiers" in GuardStore.quiet(ctx)) return // coupée dans Réglages
      val (title, text) = GuardStore.focusDone(ctx, end) ?: (ctx.getString(R.string.calamity_done_title) to ctx.getString(R.string.calamity_done_text))
      val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        val channel = NotificationChannel(DONE_CHANNEL, ctx.getString(R.string.calamity_channel_done), NotificationManager.IMPORTANCE_DEFAULT).apply {
          description = ctx.getString(R.string.calamity_channel_done_desc)
        }
        nm.createNotificationChannel(channel)
      }
      val open = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
        PendingIntent.getActivity(ctx, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
      }
      val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(ctx, DONE_CHANNEL) else Notification.Builder(ctx)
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

    /** le service tourne (sa notification est affichée) */
    @Volatile private var alive = false
    /** la dernière fois que la notification a été redessinée */
    @Volatile private var liveAt = 0L
    /** la barre de la notification avance par pas de 30 s */
    private const val LIVE_MS = 30_000L
    private val GOLD = Color.rgb(0xF2, 0xC4, 0x6B)
    private const val STEPS = 1000

    /** Redessine la notification du focus (nouveau titre, barre qui avance), si le service tourne. */
    fun refresh(ctx: Context) {
      val start = GuardStore.focusStart(ctx)
      val end = GuardStore.focusEnd(ctx)
      if (!alive || end <= System.currentTimeMillis()) return
      liveAt = System.currentTimeMillis()
      val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
      try {
        nm.notify(NOTIFICATION_ID, notification(ctx, start, end))
      } catch (e: Exception) {
        Log.w(TAG, "notification du focus non redessinée: ${e.message}")
      }
    }

    private fun notification(ctx: Context, start: Long, end: Long): Notification {
      val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
        val channel = NotificationChannel(CHANNEL, ctx.getString(R.string.calamity_channel_focus), NotificationManager.IMPORTANCE_LOW).apply {
          description = ctx.getString(R.string.calamity_channel_focus_desc)
          setShowBadge(false)
        }
        nm.createNotificationChannel(channel)
      }
      val open = ctx.packageManager.getLaunchIntentForPackage(ctx.packageName)?.let {
        PendingIntent.getActivity(ctx, 0, it, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT)
      }
      val now = System.currentTimeMillis()
      val done = if (end > start) (((now - start).toDouble() / (end - start)) * STEPS).toInt().coerceIn(0, STEPS) else 0
      val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) Notification.Builder(ctx, CHANNEL) else Notification.Builder(ctx)
      b.setSmallIcon(R.drawable.calamity_focus)
        .setContentTitle(GuardStore.focusLive(ctx, end) ?: ctx.getString(R.string.calamity_focus_title))
        .setContentText(
          ctx.getString(if (GuardStore.tracked(ctx).isNotEmpty()) R.string.calamity_focus_apps else R.string.calamity_focus_ends, hour(ctx, end)),
        )
        .setOngoing(true)
        .setOnlyAlertOnce(true)
        .setWhen(end)
        .setShowWhen(true)
        .setUsesChronometer(true)
        .setColor(GOLD)
      if (open != null) b.setContentIntent(open)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) b.setChronometerCountDown(true)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) b.setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
        // La barre des Live Updates, avec le sablier qui avance dessus.
        b.setStyle(
          Notification.ProgressStyle()
            .setProgressSegments(listOf(Notification.ProgressStyle.Segment(STEPS).setColor(GOLD)))
            .setProgress(done)
            .setProgressTrackerIcon(Icon.createWithResource(ctx, R.drawable.calamity_focus))
        )
        // La demande passe par son extra : la méthode setRequestPromotedOngoing n'existe que depuis Android 16 QPR2
        // (36.1), et l'appeler sur Android 16 tout court plante l'appli à chaque blocage (1.1.0).
        b.addExtras(Bundle().apply { putBoolean(EXTRA_PROMOTED, true) })
      } else {
        b.setProgress(STEPS, done, false)
      }
      return b.build()
    }

    /** « 14 h 45 » en français ; sinon le format du téléphone, « 2:45 PM » ou « 14:45 ». */
    private fun hour(ctx: Context, ms: Long): String {
      val format = ctx.getString(R.string.calamity_hour_format)
      if (format.isEmpty()) return android.text.format.DateFormat.getTimeFormat(ctx).format(java.util.Date(ms))
      val c = Calendar.getInstance().apply { timeInMillis = ms }
      return String.format(format, c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE))
    }

    private const val TAG = "CalamityFocus"
    private const val CHANNEL = "focus"
    private const val NOTIFICATION_ID = 4210
    private const val DONE_CHANNEL = "fin"
    private const val DONE_NOTIFICATION_ID = 4213
    /** ACTIVITY_RESUMED (Android 10), qui vaut MOVE_TO_FOREGROUND avant */
    private const val RESUMED = 1
    private const val POLL_MS = 1_000L
    private const val ASLEEP_POLL_MS = 5_000L
    private const val OVERLAP_MS = 10_000L
    /** la première lecture du journal remonte jusque-là : l'appli ouverte avant le blocage se bloque aussi */
    private const val LOOKBACK_MS = 6 * 3_600_000L
    /** Notification.EXTRA_REQUEST_PROMOTED_ONGOING, écrit en dur : la constante n'est que dans le SDK 36.1 */
    private const val EXTRA_PROMOTED = "android.requestPromotedOngoing"

    fun start(ctx: Context) {
      val i = Intent(ctx, FocusGuardService::class.java)
      if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) ctx.startForegroundService(i) else ctx.startService(i)
    }

    fun stop(ctx: Context) {
      ctx.stopService(Intent(ctx, FocusGuardService::class.java))
    }
  }
}
