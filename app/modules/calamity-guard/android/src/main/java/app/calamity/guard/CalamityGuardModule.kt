package app.calamity.guard

import android.app.NotificationManager
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.media.AudioAttributes
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import app.calamity.guard.usage.DefaultOracleClock
import app.calamity.guard.usage.OracleHolder
import expo.modules.kotlin.exception.CodedException
import expo.modules.kotlin.modules.Module
import expo.modules.kotlin.modules.ModuleDefinition
import java.io.File
import java.io.FileOutputStream
import java.lang.ref.WeakReference

/**
 * Le pont natif de Calamity sur Android : la liste des applis qu'on peut suivre, les trois autorisations
 * (accès à l'usage, superposition, notifications), le temps du jour sur les applis suivies (le compteur
 * d'Unfried, dans usage/), le blocage pendant un focus (FocusGuardService) et l'orage appli fermée
 * (Storm, StormJob : présage, calamités, « Bloquer 1 h »).
 */
class CalamityGuardModule : Module() {
  override fun definition() = ModuleDefinition {
    Name("CalamityGuard")

    /** Une appli bloquée vient d'être ouverte, et Calamity revient devant : { pkg, name, at }. */
    Events("onBlocked")

    OnCreate { instance = WeakReference(this@CalamityGuardModule) }
    OnDestroy { if (instance?.get() === this@CalamityGuardModule) instance = null }

    /** Les applis qu'on peut lancer (sauf Calamity), avec leur icône et leur temps sur 7 jours. */
    AsyncFunction("installedApps") {
      val ctx = context()
      val pm = ctx.packageManager
      val week = weekUsage(ctx)
      launcherEntries(ctx).map { (pkg, name) ->
        val info = try { pm.getApplicationInfo(pkg, 0) } catch (_: Exception) { null }
        mapOf(
          "pkg" to pkg,
          "name" to name,
          "category" to (info?.let { category(it) } ?: "other"),
          "icon" to iconUri(ctx, pkg),
          "weekMs" to (week[pkg] ?: 0L),
        )
      }
    }

    /** Nom et icône des applis données (celles déjà suivies). Une appli désinstallée est laissée de côté. */
    AsyncFunction("appsInfo") { pkgs: List<String> ->
      val ctx = context()
      val names = launcherEntries(ctx).toMap()
      pkgs.distinct().mapNotNull { pkg ->
        val name = names[pkg] ?: return@mapNotNull null
        mapOf("pkg" to pkg, "name" to name, "icon" to iconUri(ctx, pkg))
      }
    }

    /**
     * Les applis suivies, poussées par l'appli à chaque changement. Le temps du jour d'une appli retirée
     * reste compté jusqu'à minuit (sinon on retirerait Instagram pour effacer son heure).
     */
    AsyncFunction("setTracked") { pkgs: List<String> ->
      val ctx = context()
      val next = pkgs.toSet()
      val added = next - GuardStore.tracked(ctx)
      GuardStore.setTracked(ctx, next)
      val oracle = OracleHolder.get(ctx)
      val dropped = oracle.setTrackedPkgs(next)
      val today = oracle.getUsageTodaySync().dateYmd.ifEmpty { DefaultOracleClock().let { it.localDateYmd(it.nowMs()) } }
      GuardStore.addCarry(ctx, today, dropped.values.sum())
      // Le compteur n'avance qu'à partir de sa dernière lecture : une appli ajoutée en cours de journée
      // se recompte depuis minuit.
      if (added.isNotEmpty()) OracleHolder.rebuild(ctx)
    }

    /**
     * Les applis suivies à partir de `from` (le prochain minuit, en ms), choisies dans Réglages : elles
     * remplacent celles du jour à minuit, même appli fermée (GuardStore.tracked). `from` à 0 : rien de prévu.
     */
    AsyncFunction("setTrackedNext") { pkgs: List<String>, from: Double ->
      GuardStore.setTrackedNext(context(), pkgs.toSet(), from.toLong())
    }

    /**
     * Le temps passé aujourd'hui sur les applis suivies, depuis minuit, compté sur le journal d'Android
     * (le même compteur qu'Unfried). `granted` faux : pas d'accès à l'usage, rien n'est compté. `calm` : un « Bloquer
     * 1 h » a éloigné la calamité du jour. `late` : de combien de minutes d'applis le présage a tardé (Storm.check).
     */
    AsyncFunction("usageToday") {
      val ctx = context()
      if (!hasUsageAccess(ctx)) {
        GuardStore.setCounted(ctx, false)
        return@AsyncFunction mapOf("granted" to false, "seconds" to 0L, "date" to "", "perApp" to emptyMap<String, Long>())
      }
      // L'accès vient d'être accordé : ce qui a été compté avant (rien) est refait depuis minuit.
      if (!GuardStore.counted(ctx)) {
        GuardStore.setCounted(ctx, true)
        OracleHolder.rebuild(ctx)
      }
      val snap = OracleHolder.get(ctx).tick()
      val seconds = Storm.secondsToday(ctx, snap)
      val (calm, late) = Storm.state(ctx, seconds)
      mapOf(
        "granted" to true,
        "seconds" to seconds,
        "date" to snap.dateYmd,
        "perApp" to snap.pkgUsageSeconds,
        "calm" to calm,
        "late" to late,
      )
    }

    /** La mise en place est finie : la journée ne compte qu'à partir d'ici (GuardStore.startToday). */
    AsyncFunction("startCounting") {
      val ctx = context()
      GuardStore.startToday(ctx, DefaultOracleClock().let { it.localDateYmd(it.nowMs()) })
      if (hasUsageAccess(ctx)) Storm.secondsToday(ctx, OracleHolder.get(ctx).tick())
    }

    /** « Bloquer 1 h » dans l'appli : la calamité s'éloigne jusqu'à minuit. `end` à 0 : un blocage arrêté en route. */
    AsyncFunction("setCalm") { end: Double ->
      Storm.setCalm(context(), end.toLong())
    }

    /**
     * Le focus commence (ou change) : les applis suivies se bloquent jusqu'à `end` (millisecondes depuis 1970).
     * À appeler appli ouverte : Android ne laisse pas démarrer le service depuis l'arrière-plan.
     */
    AsyncFunction("startFocusGuard") { start: Double, end: Double ->
      val ctx = context()
      GuardStore.setFocus(ctx, start.toLong(), end.toLong())
      FocusGuardService.start(ctx)
    }

    /**
     * Ce que dira la notification si le focus qui finit à `end` se termine appli fermée
     * (« Ta maison est debout », « Tes applis sont rouvertes. »).
     */
    AsyncFunction("setFocusDone") { end: Double, title: String, text: String ->
      GuardStore.setFocusDone(context(), end.toLong(), title, text)
    }

    /** Le chantier que montre la notification du focus qui finit à `end` (« Ta maison en chantier »). */
    AsyncFunction("setFocusLive") { end: Double, title: String ->
      val ctx = context()
      GuardStore.setFocusLive(ctx, end.toLong(), title)
      FocusGuardService.refresh(ctx)
    }

    /**
     * Godot vient de poser une photo de la cité (src/city/photo.ts) : le widget et, si le réglage est allumé,
     * l'écran verrouillé la reprennent. Vrai si elle était nouvelle.
     */
    AsyncFunction("cityPhotoChanged") {
      CityPhoto.changed(context())
    }

    /** Le réglage « Écran verrouillé » : allumé, la photo y va tout de suite ; coupé, l'écran reprend le fond d'accueil. */
    AsyncFunction("setLockCity") { on: Boolean ->
      val ctx = context()
      GuardStore.setLockCity(ctx, on)
      if (on) CityPhoto.setLock(ctx) else {
        CityPhoto.clearLock(ctx)
        true
      }
    }

    /** La Menace a bougé, appli ouverte : les widgets posés se redessinent. */
    AsyncFunction("refreshWidget") {
      CityWidget.updateAll(context())
    }

    /**
     * Outils de test : le widget tel qu'il serait, `w` × `h` dp, dessiné dans une image (son chemin), sans
     * en poser un sur l'écran d'accueil.
     */
    AsyncFunction("widgetPreview") { w: Int, h: Int ->
      val ctx = context()
      val density = ctx.resources.displayMetrics.density
      val pw = (w * density).toInt()
      val ph = (h * density).toInt()
      val root = android.widget.FrameLayout(ctx)
      val view = CityWidget.views(ctx, w, h).apply(ctx, root)
      view.measure(
        android.view.View.MeasureSpec.makeMeasureSpec(pw, android.view.View.MeasureSpec.EXACTLY),
        android.view.View.MeasureSpec.makeMeasureSpec(ph, android.view.View.MeasureSpec.EXACTLY),
      )
      view.layout(0, 0, pw, ph)
      val bmp = Bitmap.createBitmap(pw, ph, Bitmap.Config.ARGB_8888)
      view.draw(Canvas(bmp))
      val out = File(ctx.cacheDir, "widget-preview.png")
      FileOutputStream(out).use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
      bmp.recycle()
      out.absolutePath
    }.runOnQueue(expo.modules.kotlin.functions.Queues.MAIN)

    /**
     * Une autre appli joue-t-elle de la musique, un podcast, une vidéo ? La musique de la cité se tait alors.
     * Android ne dit pas à qui est chaque lecture en cours : on les compte. La sortie de Godot en est une, toujours
     * ouverte tant que la cité tourne (une seule, mesuré sur le Pixel), donc à partir de deux il y a quelqu'un d'autre.
     */
    AsyncFunction("otherMusic") {
      if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) false
      else (context().getSystemService(Context.AUDIO_SERVICE) as AudioManager).activePlaybackConfigurations
        .count { it.audioAttributes.usage == AudioAttributes.USAGE_MEDIA } > GODOT_OUTPUTS
    }

    /** Le focus est fini ou arrêté : plus rien n'est bloqué. */
    AsyncFunction("stopFocusGuard") {
      val ctx = context()
      GuardStore.clearFocus(ctx)
      FocusGuardService.stop(ctx)
    }

    /** La dernière appli bloquée, si l'appli ne l'a pas encore montrée : { pkg, name, at } ou null. */
    AsyncFunction("takeBlocked") {
      GuardStore.takeBlocked(context())
    }

    /**
     * Les réglages de l'orage (JSON : limit, first, every, block, ruins par niveau, floors, floorLevel), poussés
     * à chaque changement, et la vérification toutes les 15 min programmée.
     */
    AsyncFunction("setWatch") { json: String ->
      val ctx = context()
      GuardStore.setWatch(ctx, json)
      StormJob.schedule(ctx)
    }

    /**
     * Les calamités notées appli fermée et le focus « Bloquer 1 h » à adopter (JSON), puis le natif les oublie. La
     * vérification passe d'abord : ce que dit l'appli à l'ouverture ne dépend pas de l'heure où Android est passé.
     */
    AsyncFunction("takeStorm") {
      val ctx = context()
      try {
        Storm.check(ctx, tell = false)
      } catch (e: Exception) {
        Log.w("CalamityStorm", "vérification à l'ouverture: ${e.message}")
      }
      GuardStore.takeStorm(ctx)
    }

    /** Panneau de test : la vérification de l'orage tout de suite, sans attendre Android. */
    AsyncFunction("checkStormNow") {
      Storm.check(context())
    }

    AsyncFunction("permissions") {
      val ctx = context()
      mapOf(
        "usage" to hasUsageAccess(ctx),
        "overlay" to Settings.canDrawOverlays(ctx),
        "notifications" to (ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager).areNotificationsEnabled(),
      )
    }

    Function("openUsageAccess") {
      val ctx = context()
      openSettings(ctx, Settings.ACTION_USAGE_ACCESS_SETTINGS, withPackage = true)
    }

    Function("openOverlay") {
      val ctx = context()
      openSettings(ctx, Settings.ACTION_MANAGE_OVERLAY_PERMISSION, withPackage = true)
    }

    Function("openNotificationSettings") {
      val ctx = context()
      val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
        .putExtra(Settings.EXTRA_APP_PACKAGE, ctx.packageName)
        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
      try {
        ctx.startActivity(intent)
      } catch (_: Exception) {
        openSettings(ctx, Settings.ACTION_APPLICATION_DETAILS_SETTINGS, withPackage = true)
      }
    }
  }

  private fun context(): Context =
    appContext.reactContext ?: throw CodedException("ERR_NO_CONTEXT", "Contexte Android indisponible", null)

  /** Paquet et nom sous l'icône, une fois par appli, triés par nom. */
  private fun launcherEntries(ctx: Context): List<Pair<String, String>> {
    val pm = ctx.packageManager
    val main = Intent(Intent.ACTION_MAIN, null).addCategory(Intent.CATEGORY_LAUNCHER)
    return pm.queryIntentActivities(main, 0)
      .filter { it.activityInfo.packageName != ctx.packageName }
      .distinctBy { it.activityInfo.packageName }
      .map { it.activityInfo.packageName to it.loadLabel(pm).toString() }
      .sortedBy { it.second.lowercase() }
  }

  /** Le temps au premier plan de chaque appli sur les 7 derniers jours ; vide sans l'accès à l'usage. */
  private fun weekUsage(ctx: Context): Map<String, Long> {
    if (!hasUsageAccess(ctx)) return emptyMap()
    val usm = ctx.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    val now = System.currentTimeMillis()
    return try {
      usm.queryAndAggregateUsageStats(now - 7L * 24 * 3600 * 1000, now)
        .mapValues { it.value.totalTimeInForeground }
    } catch (_: Exception) {
      emptyMap()
    }
  }

  /** Ouvre un écran des réglages, sur Calamity si le téléphone le permet, sinon sur la liste entière. */
  private fun openSettings(ctx: Context, action: String, withPackage: Boolean) {
    val intent = Intent(action).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
    if (withPackage) intent.data = Uri.parse("package:${ctx.packageName}")
    try {
      ctx.startActivity(intent)
    } catch (_: Exception) {
      intent.data = null
      ctx.startActivity(intent)
    }
  }

  private fun category(info: ApplicationInfo): String = when (info.category) {
    ApplicationInfo.CATEGORY_GAME -> "game"
    ApplicationInfo.CATEGORY_VIDEO -> "video"
    ApplicationInfo.CATEGORY_SOCIAL -> "social"
    ApplicationInfo.CATEGORY_NEWS -> "news"
    ApplicationInfo.CATEGORY_AUDIO -> "audio"
    ApplicationInfo.CATEGORY_IMAGE -> "image"
    else -> "other"
  }

  /**
   * L'icône de l'appli en PNG dans le cache, dessinée une fois (96 px : net à 40 dp sur le Pixel).
   * Un fichier plutôt que du base64 : la liste entière passe vite par le pont, et l'image se charge à l'affichage.
   */
  private fun iconUri(ctx: Context, pkg: String): String? {
    val file = File(File(ctx.cacheDir, "app-icons").apply { mkdirs() }, "$pkg.png")
    if (!file.exists()) {
      try {
        val drawable = ctx.packageManager.getApplicationIcon(pkg)
        val bmp = Bitmap.createBitmap(ICON_PX, ICON_PX, Bitmap.Config.ARGB_8888)
        drawable.setBounds(0, 0, ICON_PX, ICON_PX)
        drawable.draw(Canvas(bmp))
        FileOutputStream(file).use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
      } catch (_: PackageManager.NameNotFoundException) {
        return null
      } catch (_: Exception) {
        file.delete()
        return null
      }
    }
    return "file://${file.absolutePath}"
  }

  companion object {
    private const val ICON_PX = 96
    /** les sorties audio de Godot, ouvertes tant que la cité tourne (voir otherMusic) */
    private const val GODOT_OUTPUTS = 1

    @Volatile
    private var instance: WeakReference<CalamityGuardModule>? = null

    /** Prévient l'appli (si elle tourne) qu'une appli bloquée a été ouverte. */
    fun emitBlocked(pkg: String, name: String, at: Long) {
      try {
        instance?.get()?.sendEvent("onBlocked", mapOf("pkg" to pkg, "name" to name, "at" to at.toDouble()))
      } catch (_: Exception) {
      }
    }
  }
}
