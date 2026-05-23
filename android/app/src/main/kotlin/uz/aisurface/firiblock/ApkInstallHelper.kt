package uz.aisurface.firiblock

import android.app.Activity
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import android.util.Log
import androidx.core.content.FileProvider
import java.io.File
import java.io.FileOutputStream
import java.security.MessageDigest
import java.util.UUID

/**
 * Native helpers for the APK install-interception activity.
 *
 * Phase 4 of the APK fraud-detection feature.
 */
object ApkInstallHelper {
    private const val TAG = "ApkInstallHelper"
    private const val APK_CACHE_DIRNAME = "apk_installs"
    const val FILEPROVIDER_AUTHORITY_SUFFIX = ".apkfileprovider"

    /**
     * Stream the contents of [sourceUri] into a freshly-created file under
     * `cacheDir/apk_installs/`. The file is named `<uuid>.apk` to avoid collisions.
     */
    fun copyContentToCache(context: Context, sourceUri: Uri): File {
        val cacheDir = File(context.cacheDir, APK_CACHE_DIRNAME).apply {
            if (!exists()) mkdirs()
        }
        val outFile = File(cacheDir, "${UUID.randomUUID()}.apk")
        val resolver: ContentResolver = context.contentResolver
        resolver.openInputStream(sourceUri).use { input ->
            requireNotNull(input) { "Could not open input stream for $sourceUri" }
            FileOutputStream(outFile).use { output ->
                input.copyTo(output, bufferSize = 64 * 1024)
            }
        }
        Log.d(TAG, "Copied $sourceUri -> ${outFile.absolutePath} (${outFile.length()} bytes)")
        return outFile
    }

    /**
     * Hex SHA-256 of [file]. Best-effort; returns null on read errors.
     */
    fun sha256(file: File): String? {
        return try {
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
            Log.w(TAG, "sha256 failed: ${e.message}")
            null
        }
    }

    /**
     * Best-effort filename extraction from a content:// or file:// [uri].
     */
    fun getFilenameFromUri(context: Context, uri: Uri): String? {
        if (uri.scheme == "file") return uri.lastPathSegment
        return try {
            context.contentResolver.query(
                uri,
                arrayOf(OpenableColumns.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    val idx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                    if (idx >= 0) cursor.getString(idx) else null
                } else null
            }
        } catch (e: Exception) {
            Log.w(TAG, "getFilenameFromUri failed: ${e.message}")
            null
        }
    }

    /**
     * Best-effort source-app detection. Returns the package name of the
     * activity that handed off the APK intent to us (e.g. `com.whatsapp`).
     */
    fun getReferrerPackage(activity: Activity): String? {
        val referrer = activity.referrer ?: return null
        return when (referrer.scheme) {
            "android-app" -> referrer.host
            else -> null
        }
    }

    /**
     * Launch the system package installer for [apkFile]. Returns true if the
     * intent was successfully fired.
     *
     * Uses `ACTION_INSTALL_PACKAGE` so the intent never re-matches our own
     * activity (which is registered for `ACTION_VIEW` only).
     */
    fun launchInstaller(context: Context, apkFile: File): Boolean {
        return try {
            val authority = context.packageName + FILEPROVIDER_AUTHORITY_SUFFIX
            val uri: Uri = FileProvider.getUriForFile(context, authority, apkFile)
            @Suppress("DEPRECATION")
            val intent = Intent(Intent.ACTION_INSTALL_PACKAGE).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(
                    Intent.FLAG_GRANT_READ_URI_PERMISSION or
                        Intent.FLAG_ACTIVITY_NEW_TASK
                )
                putExtra(Intent.EXTRA_NOT_UNKNOWN_SOURCE, true)
                putExtra(Intent.EXTRA_RETURN_RESULT, false)
            }
            context.startActivity(intent)
            true
        } catch (e: Exception) {
            Log.e(TAG, "launchInstaller failed: ${e.message}")
            false
        }
    }

    /**
     * Delete a cached APK file (called after cancel / proceed). Best-effort.
     */
    fun deleteCachedFile(file: File?) {
        if (file == null) return
        try {
            if (file.exists()) file.delete()
        } catch (e: Exception) {
            Log.w(TAG, "deleteCachedFile failed: ${e.message}")
        }
    }
}
