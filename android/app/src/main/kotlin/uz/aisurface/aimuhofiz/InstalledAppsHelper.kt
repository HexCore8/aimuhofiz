package uz.aisurface.aimuhofiz

import android.app.admin.DevicePolicyManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.drawable.BitmapDrawable
import android.graphics.drawable.Drawable
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Base64
import android.util.Log
import java.io.ByteArrayOutputStream
import java.io.File
import java.security.MessageDigest

/**
 * Native helper for enumerating installed packages and exposing them to Flutter.
 *
 * Phase 1 of the APK fraud-detection feature. Does NOT use [PackageManager.MATCH_UNINSTALLED_PACKAGES]
 * or [QUERY_ALL_PACKAGES] permission — relies on the `<queries>` block in the manifest.
 */
object InstalledAppsHelper {
    private const val TAG = "InstalledAppsHelper"
    private const val ICON_SIZE_PX = 96
    private val ALTERNATIVE_STORES = setOf(
        "com.android.vending",                  // Google Play
        "com.google.android.feedback",
        "com.sec.android.app.samsungapps",      // Samsung Galaxy Store
        "com.huawei.appmarket",                 // Huawei AppGallery
        "com.xiaomi.market",                    // Mi Store
        "com.amazon.venezia",                   // Amazon Appstore
        "org.fdroid.fdroid",                    // F-Droid
        "com.aurora.store",                     // Aurora
    )

    /**
     * List installed non-self packages with metadata.
     *
     * Returns a list of maps suitable for direct serialization across MethodChannel.
     * Each map contains:
     *   - packageName: String
     *   - appLabel: String
     *   - versionName: String?
     *   - installerPackage: String?
     *   - firstInstallTime: Long? (epoch ms)
     *   - lastUpdateTime: Long? (epoch ms)
     *   - isSystemApp: Boolean
     *   - signingCertSha256: String? (hex)
     */
    fun listInstalledApps(context: Context): List<Map<String, Any?>> {
        val pm = context.packageManager
        val selfPackage = context.packageName
        val result = mutableListOf<Map<String, Any?>>()

        val packages: List<PackageInfo> = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getInstalledPackages(
                    PackageManager.PackageInfoFlags.of(
                        PackageManager.GET_SIGNING_CERTIFICATES.toLong()
                    )
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getInstalledPackages(PackageManager.GET_SIGNING_CERTIFICATES)
            }
        } catch (e: Exception) {
            Log.e(TAG, "getInstalledPackages failed: ${e.message}")
            return emptyList()
        }

        for (pkg in packages) {
            if (pkg.packageName == selfPackage) continue
            val app = pkg.applicationInfo ?: continue

            val isSystem = (app.flags and ApplicationInfo.FLAG_SYSTEM) != 0
            val isUpdatedSystem = (app.flags and ApplicationInfo.FLAG_UPDATED_SYSTEM_APP) != 0

            // Skip pure system apps but keep user-updated ones (they may still need verification).
            if (isSystem && !isUpdatedSystem) continue

            val installer = resolveInstaller(pm, pkg.packageName)

            result.add(
                mapOf(
                    "packageName" to pkg.packageName,
                    "appLabel" to (pm.getApplicationLabel(app).toString()),
                    "versionName" to pkg.versionName,
                    "installerPackage" to installer,
                    "firstInstallTime" to pkg.firstInstallTime,
                    "lastUpdateTime" to pkg.lastUpdateTime,
                    "isSystemApp" to (isSystem || isUpdatedSystem),
                    "signingCertSha256" to extractSigningCertSha256(pkg),
                )
            )
        }

        Log.d(TAG, "listInstalledApps returned ${result.size} entries (self excluded)")
        return result
    }

    /**
     * Return the package name of the installer that delivered [packageName], or null.
     *
     * Uses [PackageManager.getInstallSourceInfo] on API 30+ which is more reliable.
     */
    fun resolveInstaller(pm: PackageManager, packageName: String): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                pm.getInstallSourceInfo(packageName).installingPackageName
            } else {
                @Suppress("DEPRECATION")
                pm.getInstallerPackageName(packageName)
            }
        } catch (e: Exception) {
            Log.w(TAG, "resolveInstaller($packageName) failed: ${e.message}")
            null
        }
    }

    /**
     * Return whether the given installer package is a recognized trusted store.
     */
    fun isAlternativeStore(installerPackage: String?): Boolean {
        if (installerPackage == null) return false
        return ALTERNATIVE_STORES.contains(installerPackage)
    }

    /**
     * Get a base64-encoded PNG icon for the given package (small thumbnail).
     * Returns null if the package is not installed or has no icon.
     */
    fun getAppIcon(context: Context, packageName: String): String? {
        return try {
            val pm = context.packageManager
            val drawable: Drawable = pm.getApplicationIcon(packageName)
            val bitmap = drawableToBitmap(drawable, ICON_SIZE_PX, ICON_SIZE_PX)
            val baos = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.PNG, 90, baos)
            Base64.encodeToString(baos.toByteArray(), Base64.NO_WRAP)
        } catch (e: Exception) {
            Log.w(TAG, "getAppIcon($packageName) failed: ${e.message}")
            null
        }
    }

    /**
     * Launch the system app details page for [packageName] so the user can uninstall it.
     */
    fun openAppDetailsSettings(context: Context, packageName: String): Boolean {
        return try {
            val intent = Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.fromParts("package", packageName, null)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
            true
        } catch (e: Exception) {
            Log.w(TAG, "openAppDetailsSettings($packageName) failed: ${e.message}")
            false
        }
    }

    /**
     * Open the Play Store listing for [packageName].
     *
     * Tries the `market://` scheme first (opens the native Play app when installed)
     * and falls back to the public web URL.
     */
    fun openPlayStorePage(context: Context, packageName: String): Boolean {
        return try {
            val marketIntent = Intent(Intent.ACTION_VIEW).apply {
                data = Uri.parse("market://details?id=$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            if (marketIntent.resolveActivity(context.packageManager) != null) {
                context.startActivity(marketIntent)
                return true
            }
            val webIntent = Intent(Intent.ACTION_VIEW).apply {
                data = Uri.parse("https://play.google.com/store/apps/details?id=$packageName")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(webIntent)
            true
        } catch (e: Exception) {
            Log.w(TAG, "openPlayStorePage($packageName) failed: ${e.message}")
            false
        }
    }

    /**
     * Build a payload for `POST /api/v1/app/scan`. Returns null if the package
     * can't be resolved (e.g. uninstalled between list and scan).
     *
     * Contents:
     *   - permissions: requestedPermissions + injected special-access markers
     *     for accessibility-service-enabled and active-device-admin status
     *     (which don't appear in requestedPermissions on Android).
     *   - sha256: SHA-256 hex of the APK file at [ApplicationInfo.sourceDir].
     *     Null on read failure (rare; OEM split APKs etc.).
     *
     * SHA-256 is the expensive bit — typical APK is 20-100 MB. Callers should
     * cache results so we don't rehash unchanged APKs on every audit.
     */
    fun getAppScanData(context: Context, packageName: String): Map<String, Any?>? {
        val pm = context.packageManager
        val pkg: PackageInfo = try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(PackageManager.GET_PERMISSIONS.toLong()),
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageInfo(packageName, PackageManager.GET_PERMISSIONS)
            }
        } catch (e: PackageManager.NameNotFoundException) {
            Log.w(TAG, "getAppScanData($packageName): package not found")
            return null
        }
        val ai = pkg.applicationInfo ?: return null

        val permissions = LinkedHashSet<String>()
        pkg.requestedPermissions?.forEach { perm -> if (!perm.isNullOrBlank()) permissions.add(perm) }

        if (isAccessibilityServiceEnabled(context, packageName)) {
            permissions.add("android.permission.BIND_ACCESSIBILITY_SERVICE")
        }
        if (isDeviceAdminActive(context, packageName)) {
            permissions.add("android.permission.BIND_DEVICE_ADMIN")
        }

        val sourcePath = ai.sourceDir
        val sha256 = if (sourcePath != null) sha256OfApk(File(sourcePath)) else null

        return mapOf(
            "permissions" to permissions.toList(),
            "sha256" to sha256,
            "accessibilityEnabled" to permissions.contains("android.permission.BIND_ACCESSIBILITY_SERVICE"),
            "deviceAdminActive" to permissions.contains("android.permission.BIND_DEVICE_ADMIN"),
        )
    }

    /**
     * True when an accessibility service belonging to [packageName] is in the
     * user-enabled accessibility services list. This is the real fraud signal
     * — having the permission declared isn't enough; it needs to be turned on.
     */
    private fun isAccessibilityServiceEnabled(context: Context, packageName: String): Boolean {
        val raw = try {
            Settings.Secure.getString(
                context.contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            )
        } catch (e: Exception) {
            null
        } ?: return false
        if (raw.isBlank()) return false

        // Format: "pkg/.ServiceClass:pkg2/.OtherService:..."
        return raw.split(':').any { entry ->
            val component = ComponentName.unflattenFromString(entry) ?: return@any false
            component.packageName == packageName
        }
    }

    /**
     * True when [packageName] has at least one active device-admin component.
     */
    private fun isDeviceAdminActive(context: Context, packageName: String): Boolean {
        return try {
            val dpm = context.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
            val admins = dpm?.activeAdmins ?: return false
            admins.any { it.packageName == packageName }
        } catch (e: Exception) {
            Log.w(TAG, "isDeviceAdminActive($packageName) failed: ${e.message}")
            false
        }
    }

    /**
     * SHA-256 hex of the APK file. Streamed in 64 KB chunks so we don't load
     * the whole file into memory. Returns null on any IO failure.
     */
    private fun sha256OfApk(file: File): String? {
        return try {
            if (!file.exists() || !file.canRead()) return null
            val md = MessageDigest.getInstance("SHA-256")
            file.inputStream().use { input ->
                val buf = ByteArray(64 * 1024)
                while (true) {
                    val n = input.read(buf)
                    if (n <= 0) break
                    md.update(buf, 0, n)
                }
            }
            md.digest().joinToString("") { "%02x".format(it) }
        } catch (e: Exception) {
            Log.w(TAG, "sha256OfApk(${file.absolutePath}) failed: ${e.message}")
            null
        }
    }

    private fun extractSigningCertSha256(pkg: PackageInfo): String? {
        return try {
            val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                pkg.signingInfo?.let { info ->
                    if (info.hasMultipleSigners()) {
                        info.apkContentsSigners
                    } else {
                        info.signingCertificateHistory
                    }
                }
            } else {
                @Suppress("DEPRECATION")
                pkg.signatures
            }
            val first = signatures?.firstOrNull() ?: return null
            val md = MessageDigest.getInstance("SHA-256")
            md.update(first.toByteArray())
            md.digest().joinToString("") { "%02x".format(it) }
        } catch (e: Exception) {
            Log.w(TAG, "extractSigningCertSha256 failed: ${e.message}")
            null
        }
    }

    private fun drawableToBitmap(drawable: Drawable, width: Int, height: Int): Bitmap {
        if (drawable is BitmapDrawable) {
            val bm = drawable.bitmap
            if (bm.width == width && bm.height == height) return bm
            return Bitmap.createScaledBitmap(bm, width, height, true)
        }
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        drawable.setBounds(0, 0, canvas.width, canvas.height)
        drawable.draw(canvas)
        return bitmap
    }
}
