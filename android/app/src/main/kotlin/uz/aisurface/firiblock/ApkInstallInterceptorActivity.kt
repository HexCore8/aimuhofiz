package uz.aisurface.firiblock

import android.os.Bundle
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

/**
 * Standalone activity that intercepts APK install intents and shows our
 * full-screen warning before relaunching the system installer.
 *
 * Phase 4 of the APK fraud-detection feature.
 *
 * Flow:
 * 1. The user taps an APK in a messenger; Android resolves ACTION_VIEW +
 *    application/vnd.android.package-archive to this activity.
 * 2. We render a Flutter UI ([apkWarningMain] entry point) backed by a fresh
 *    `FlutterEngine`. The UI initially shows a loading state.
 * 3. We copy the source URI to our cache dir on a background thread, then
 *    push the file metadata to Flutter via `onWarningReady`.
 * 4. User Cancel → finish activity, delete cached file.
 *    User Install anyway (post-countdown) → launch system installer with the
 *    cached file via FileProvider, finish activity.
 */
class ApkInstallInterceptorActivity : FlutterActivity() {
    companion object {
        private const val TAG = "ApkInterceptor"
        private const val CHANNEL = "uz.aisurface.firiblock/apk_intercept"
    }

    private var methodChannel: MethodChannel? = null
    private var cachedApkFile: File? = null
    private var copyThread: Thread? = null
    private var copyCancelled = false

    override fun getDartEntrypointFunctionName(): String = "apkWarningMain"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        methodChannel =
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).apply {
                setMethodCallHandler { call, result ->
                    when (call.method) {
                        "proceedInstall" -> {
                            val ok = handleProceed()
                            result.success(ok)
                            finish()
                        }
                        "cancelInstall" -> {
                            handleCancel()
                            result.success(true)
                            finish()
                        }
                        else -> result.notImplemented()
                    }
                }
            }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d(TAG, "onCreate, intent=${intent.data}")
        copyThread = thread(name = "apk-stage") {
            stageInBackground()
        }
    }

    private fun stageInBackground() {
        val uri = intent?.data
        if (uri == null) {
            postWarningError("Fayl URI yo'q")
            return
        }
        try {
            val file = ApkInstallHelper.copyContentToCache(applicationContext, uri)
            if (copyCancelled) {
                ApkInstallHelper.deleteCachedFile(file)
                return
            }
            cachedApkFile = file
            val payload = buildPayload(uri, file)
            runOnUiThread {
                methodChannel?.invokeMethod("onWarningReady", payload)
            }
        } catch (e: Exception) {
            Log.w(TAG, "stage failed: ${e.message}")
            postWarningError(e.message ?: "Faylni nusxalashda xatolik")
        }
    }

    private fun buildPayload(uri: android.net.Uri, file: File): Map<String, Any?> {
        val filename = ApkInstallHelper.getFilenameFromUri(applicationContext, uri)
            ?: file.name
        val sha256 = ApkInstallHelper.sha256(file)
        val source = ApkInstallHelper.getReferrerPackage(this)
        return mapOf(
            "filename" to filename,
            "sizeBytes" to file.length(),
            "sha256" to sha256,
            "sourcePackage" to source,
            "cachedPath" to file.absolutePath,
        )
    }

    private fun postWarningError(message: String) {
        runOnUiThread {
            methodChannel?.invokeMethod("onWarningError", message)
        }
    }

    private fun handleProceed(): Boolean {
        val file = cachedApkFile ?: return false
        return ApkInstallHelper.launchInstaller(applicationContext, file)
    }

    private fun handleCancel() {
        copyCancelled = true
        copyThread?.interrupt()
        ApkInstallHelper.deleteCachedFile(cachedApkFile)
    }

    override fun onDestroy() {
        // Do NOT delete cachedApkFile here — if the user picked "install anyway"
        // the system installer may still need the URI. The OS cleans up our
        // cache dir periodically.
        super.onDestroy()
    }
}
