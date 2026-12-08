package app.calamity.guard

import android.app.AppOpsManager
import android.content.Context
import android.os.Build
import android.os.Process

/** Vrai si l'utilisateur a donné l'accès à l'usage (sans lui, rien n'est compté ni bloqué). */
fun hasUsageAccess(ctx: Context): Boolean {
  val ops = ctx.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
  val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
    ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), ctx.packageName)
  } else {
    @Suppress("DEPRECATION")
    ops.checkOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), ctx.packageName)
  }
  return mode == AppOpsManager.MODE_ALLOWED
}
