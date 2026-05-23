package uz.aisurface.firiblock

import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * Singleton bridge between the [NotificationListener] service and the Flutter
 * MethodChannel.
 *
 * Buffers events that arrive before the MethodChannel is attached (e.g. the
 * listener may bind earlier than [MainActivity.configureFlutterEngine]) and
 * flushes them once the channel is available.
 */
object NotificationListenerBridge {
    private const val TAG = "NotifListenerBridge"
    private const val MAX_PENDING = 100

    private val mainHandler = Handler(Looper.getMainLooper())
    private val pending: ArrayDeque<Map<String, Any?>> = ArrayDeque()
    private val lock = Any()

    @Volatile
    private var channel: MethodChannel? = null

    @Volatile
    private var listenerConnected: Boolean = false

    fun setChannel(ch: MethodChannel?) {
        synchronized(lock) {
            channel = ch
            if (ch == null) return
            // Flush pending events on the main thread.
            val toFlush = ArrayList(pending)
            pending.clear()
            mainHandler.post {
                for (e in toFlush) {
                    try {
                        ch.invokeMethod("onNotification", e)
                    } catch (ex: Exception) {
                        Log.w(TAG, "Failed to deliver pending event: ${ex.message}")
                    }
                }
                // Inform Dart of last known listener-connected state.
                try {
                    ch.invokeMethod("onListenerStatus", listenerConnected)
                } catch (_: Exception) {
                }
            }
        }
    }

    fun emit(event: Map<String, Any?>) {
        val ch = channel
        if (ch != null) {
            mainHandler.post {
                try {
                    ch.invokeMethod("onNotification", event)
                } catch (e: Exception) {
                    Log.w(TAG, "Failed to deliver event: ${e.message}")
                }
            }
            return
        }
        synchronized(lock) {
            pending.addLast(event)
            while (pending.size > MAX_PENDING) {
                pending.removeFirst()
            }
        }
    }

    fun notifyListenerStatus(connected: Boolean) {
        listenerConnected = connected
        val ch = channel ?: return
        mainHandler.post {
            try {
                ch.invokeMethod("onListenerStatus", connected)
            } catch (_: Exception) {
            }
        }
    }
}
