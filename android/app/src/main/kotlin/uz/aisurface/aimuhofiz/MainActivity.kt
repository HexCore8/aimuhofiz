package uz.aisurface.aimuhofiz

import android.app.role.RoleManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.telecom.PhoneAccount
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val TAG = "MainActivity"

    private val CHANNEL_TELECOM = "uz.aisurface.aimuhofiz/telecom"
    private val CHANNEL_DIALER = "uz.aisurface.aimuhofiz/dialer"
    private val CHANNEL_INCALL = "uz.aisurface.aimuhofiz/incall"
    private val CHANNEL_INSTALLED_APPS = "uz.aisurface.aimuhofiz/installed_apps"
    private val CHANNEL_APK_NOTIFICATIONS = "uz.aisurface.aimuhofiz/apk_notifications"

    private var telecomChannel: MethodChannel? = null
    private var dialerChannel: MethodChannel? = null
    private var installedAppsChannel: MethodChannel? = null
    private var apkNotificationsChannel: MethodChannel? = null
    private var phoneAccountHandle: PhoneAccountHandle? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        Log.d(TAG, "configureFlutterEngine called")

        // Telecom bridge channel
        telecomChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, CHANNEL_TELECOM
        )
        telecomChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "registerPhoneAccount" -> {
                    registerPhoneAccount()
                    result.success(true)
                }
                "requestDefaultDialer" -> {
                    requestDefaultDialer()
                    result.success(true)
                }
                "isDefaultDialer" -> {
                    result.success(isDefaultDialer())
                }
                "reportOutgoingCall" -> {
                    val number = call.argument<String>("number")
                    reportOutgoingCall(number)
                    result.success(true)
                }
                "reportIncomingCall" -> {
                    val number = call.argument<String>("number")
                    reportIncomingCall(number)
                    result.success(true)
                }
                "endTelecomCall" -> {
                    endTelecomCall()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }

        // Dialer intent channel (receives ACTION_DIAL intents)
        dialerChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, CHANNEL_DIALER
        )

        // InCall service channel (for native call notifications)
        val inCallChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, CHANNEL_INCALL
        )
        FiribInCallService.methodChannel = inCallChannel

        // Installed apps channel (APK protection feature)
        installedAppsChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, CHANNEL_INSTALLED_APPS
        )
        installedAppsChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "listInstalledApps" -> {
                    try {
                        result.success(InstalledAppsHelper.listInstalledApps(applicationContext))
                    } catch (e: Exception) {
                        Log.e(TAG, "listInstalledApps error: ${e.message}")
                        result.error("LIST_APPS_FAILED", e.message, null)
                    }
                }
                "getAppIcon" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg.isNullOrBlank()) {
                        result.error("INVALID_ARGUMENT", "packageName required", null)
                    } else {
                        result.success(InstalledAppsHelper.getAppIcon(applicationContext, pkg))
                    }
                }
                "openAppDetailsSettings" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg.isNullOrBlank()) {
                        result.error("INVALID_ARGUMENT", "packageName required", null)
                    } else {
                        result.success(
                            InstalledAppsHelper.openAppDetailsSettings(applicationContext, pkg)
                        )
                    }
                }
                "openPlayStorePage" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg.isNullOrBlank()) {
                        result.error("INVALID_ARGUMENT", "packageName required", null)
                    } else {
                        result.success(
                            InstalledAppsHelper.openPlayStorePage(applicationContext, pkg)
                        )
                    }
                }
                "isAlternativeStore" -> {
                    val installer = call.argument<String>("installerPackage")
                    result.success(InstalledAppsHelper.isAlternativeStore(installer))
                }
                "getAppScanData" -> {
                    val pkg = call.argument<String>("packageName")
                    if (pkg.isNullOrBlank()) {
                        result.error("INVALID_ARGUMENT", "packageName required", null)
                    } else {
                        try {
                            val data = InstalledAppsHelper.getAppScanData(applicationContext, pkg)
                            result.success(data)
                        } catch (e: Exception) {
                            Log.e(TAG, "getAppScanData($pkg) error: ${e.message}")
                            result.error("SCAN_DATA_FAILED", e.message, null)
                        }
                    }
                }
                else -> result.notImplemented()
            }
        }

        // APK notifications channel (Phase 3 — Capability A).
        apkNotificationsChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger, CHANNEL_APK_NOTIFICATIONS
        )
        apkNotificationsChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "isNotificationListenerEnabled" -> {
                    result.success(isNotificationListenerEnabled())
                }
                "openNotificationListenerSettings" -> {
                    try {
                        val intent = Intent(android.provider.Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        startActivity(intent)
                        result.success(true)
                    } catch (e: Exception) {
                        Log.w(TAG, "openNotificationListenerSettings failed: ${e.message}")
                        result.success(false)
                    }
                }
                else -> result.notImplemented()
            }
        }
        // Attach the channel to the bridge so the service can deliver events.
        NotificationListenerBridge.setChannel(apkNotificationsChannel)
    }

    override fun onDestroy() {
        // Detach the channel from the bridge to avoid stale references.
        NotificationListenerBridge.setChannel(null)
        super.onDestroy()
    }

    private fun isNotificationListenerEnabled(): Boolean {
        val flat = android.provider.Settings.Secure.getString(
            contentResolver,
            "enabled_notification_listeners",
        ) ?: return false
        val expected = ComponentName(this, NotificationListener::class.java)
            .flattenToString()
        return flat.split(":").any { it.equals(expected, ignoreCase = true) }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        Log.d(TAG, "onCreate called")

        // Register the PhoneAccount on startup
        registerPhoneAccount()

        // Handle the initial intent (if app launched via ACTION_DIAL)
        handleDialIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        handleDialIntent(intent)
    }

    private fun handleDialIntent(intent: Intent?) {
        if (intent == null) return

        when (intent.action) {
            Intent.ACTION_DIAL, Intent.ACTION_VIEW -> {
                val number = intent.data?.schemeSpecificPart
                if (number != null) {
                    Log.d(TAG, "Received dial intent for: $number")
                    dialerChannel?.invokeMethod("onDialRequest", mapOf("number" to number))
                }
            }
        }
    }

    /**
     * Register a self-managed PhoneAccount with the TelecomManager.
     * This tells Android our app manages its own VoIP calls.
     */
    private fun registerPhoneAccount() {
        try {
            val telecomManager = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
            val componentName = ComponentName(this, FiribConnectionService::class.java)
            phoneAccountHandle = PhoneAccountHandle(componentName, "FiribLockVoIP")

            val phoneAccount = PhoneAccount.builder(phoneAccountHandle!!, "AI Muhofiz VoIP")
                .setCapabilities(PhoneAccount.CAPABILITY_SELF_MANAGED)
                .setShortDescription("AI Muhofiz VoIP Calling")
                .setSupportedUriSchemes(listOf(PhoneAccount.SCHEME_SIP, PhoneAccount.SCHEME_TEL))
                .build()

            telecomManager.registerPhoneAccount(phoneAccount)
            Log.d(TAG, "PhoneAccount registered successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to register PhoneAccount: ${e.message}")
        }
    }

    /**
     * Request the ROLE_DIALER via RoleManager (Android 10+).
     */
    private fun requestDefaultDialer() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = getSystemService(RoleManager::class.java)
            if (roleManager != null && !roleManager.isRoleHeld(RoleManager.ROLE_DIALER)) {
                val intent = roleManager.createRequestRoleIntent(RoleManager.ROLE_DIALER)
                startActivityForResult(intent, REQUEST_DEFAULT_DIALER)
            }
        } else {
            // For Android 9 and below, use the older TelecomManager API
            val intent = Intent(TelecomManager.ACTION_CHANGE_DEFAULT_DIALER)
            intent.putExtra(TelecomManager.EXTRA_CHANGE_DEFAULT_DIALER_PACKAGE_NAME, packageName)
            startActivityForResult(intent, REQUEST_DEFAULT_DIALER)
        }
    }

    /**
     * Check if this app is currently the default dialer.
     */
    private fun isDefaultDialer(): Boolean {
        val telecomManager = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
        return telecomManager.defaultDialerPackage == packageName
    }

    /**
     * Report an outgoing VoIP call to the Telecom framework.
     */
    private fun reportOutgoingCall(number: String?) {
        try {
            val telecomManager = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
            val extras = Bundle()
            extras.putParcelable(
                TelecomManager.EXTRA_PHONE_ACCOUNT_HANDLE,
                phoneAccountHandle
            )
            if (number != null) {
                val uri = Uri.parse("tel:$number")
                telecomManager.placeCall(uri, extras)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to report outgoing call: ${e.message}")
        }
    }

    /**
     * Report an incoming VoIP call to the Telecom framework.
     */
    private fun reportIncomingCall(number: String?) {
        try {
            val telecomManager = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
            val extras = Bundle()
            extras.putString("number", number ?: "Unknown")
            telecomManager.addNewIncomingCall(phoneAccountHandle, extras)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to report incoming call: ${e.message}")
        }
    }

    /**
     * End the active Telecom connection.
     */
    private fun endTelecomCall() {
        FiribConnectionService.activeConnection?.setCallDisconnected()
    }

    companion object {
        private const val REQUEST_DEFAULT_DIALER = 1002
    }
}
