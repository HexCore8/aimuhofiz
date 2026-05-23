package uz.aisurface.aimuhofiz

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.os.Build
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Reacts to fresh package installs and posts a system notification telling
 * the user to verify the app via AI Muhofiz.
 *
 * Phase 5 of the APK fraud-detection feature. Pure native — no Flutter isolate
 * is spun up. The notification deep-links into [MainActivity], where the
 * orchestrator's normal foreground audit picks up the new package.
 *
 * Privacy: we only read the application label of the new package; we do NOT
 * inspect its contents and we do NOT send anything to the server from the
 * receiver.
 */
class PackageAddedReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "PackageAddedReceiver"
        const val CHANNEL_ID = "apk_protection_alerts"
        const val NOTIFICATION_ACTION_OPEN_AUDIT =
            "uz.aisurface.aimuhofiz.ACTION_OPEN_AUDIT"
    }

    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_PACKAGE_ADDED) return

        // PACKAGE_ADDED fires for both new installs AND updates. We only care
        // about new installs (updates are presumed safe).
        if (intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)) return

        val pkg = intent.data?.encodedSchemeSpecificPart ?: return
        if (pkg == context.packageName) return

        // Skip pure system apps. Updated-system apps still get a notification
        // since the user explicitly installed an update via sideload.
        try {
            val info = context.packageManager.getApplicationInfo(pkg, 0)
            val isSystem = (info.flags and ApplicationInfo.FLAG_SYSTEM) != 0
            val isUpdatedSystem =
                (info.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) != 0
            if (isSystem && !isUpdatedSystem) return

            postNewInstallNotification(context, pkg, info)
        } catch (e: Exception) {
            Log.w(TAG, "onReceive($pkg): ${e.message}")
        }
    }

    private fun postNewInstallNotification(
        context: Context,
        pkg: String,
        info: ApplicationInfo,
    ) {
        ensureChannel(context)
        val label = try {
            context.packageManager.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            pkg
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            action = NOTIFICATION_ACTION_OPEN_AUDIT
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("new_install_package", pkg)
        }
        val notifId = pkg.hashCode()
        val pendingIntent = PendingIntent.getActivity(
            context,
            notifId,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle("Yangi ilova oʻrnatildi")
            .setContentText("$label — AI Muhofiz orqali tekshiring")
            .setStyle(NotificationCompat.BigTextStyle().bigText(
                "$label endigina oʻrnatildi. AI Muhofizni oching va tekshirib koʻring."
            ))
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)
            .setContentIntent(pendingIntent)
            .setAutoCancel(true)
            .setCategory(NotificationCompat.CATEGORY_RECOMMENDATION)
            .build()

        try {
            NotificationManagerCompat.from(context).notify(notifId, notification)
        } catch (e: SecurityException) {
            // POST_NOTIFICATIONS denied on Android 13+; silently skip.
            Log.d(TAG, "Notification denied: ${e.message}")
        }
    }

    private fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
            ?: return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            "APK himoyasi",
            NotificationManager.IMPORTANCE_DEFAULT,
        ).apply {
            description = "Yangi ilova oʻrnatilganda ogohlantirishlar"
            setShowBadge(true)
        }
        manager.createNotificationChannel(channel)
    }
}
