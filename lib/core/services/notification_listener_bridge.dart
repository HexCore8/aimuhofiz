import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../features/apk_protection/data/models/apk_notification_event.dart';

/// Dart-side wrapper around `uz.aisurface.firiblock/apk_notifications` MethodChannel.
///
/// Native -> Dart:
///   - `onNotification(map)` — a messenger notification posted.
///   - `onListenerStatus(bool)` — service bind/unbind transitions.
///
/// Dart -> Native:
///   - `isNotificationListenerEnabled()` — system setting check.
///   - `openNotificationListenerSettings()` — deep-link to system settings.
class NotificationListenerBridge {
  static const _channel =
      MethodChannel('uz.aisurface.firiblock/apk_notifications');

  static final NotificationListenerBridge _instance =
      NotificationListenerBridge._internal();
  factory NotificationListenerBridge() => _instance;
  NotificationListenerBridge._internal() {
    _channel.setMethodCallHandler(_handleMethodCall);
  }

  final _eventController =
      StreamController<ApkNotificationEvent>.broadcast();
  final _statusController = StreamController<bool>.broadcast();

  /// Stream of incoming notification events.
  Stream<ApkNotificationEvent> get events => _eventController.stream;

  /// Stream of listener-bound status transitions.
  Stream<bool> get listenerStatus => _statusController.stream;

  /// Returns true when the system has bound our NotificationListenerService.
  Future<bool> isNotificationListenerEnabled() async {
    if (!Platform.isAndroid) return false;
    try {
      final ok = await _channel
          .invokeMethod<bool>('isNotificationListenerEnabled');
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('NotificationListenerBridge.isEnabled: $e');
      return false;
    }
  }

  /// Open the system settings page where the user grants/revokes the listener.
  Future<bool> openNotificationListenerSettings() async {
    if (!Platform.isAndroid) return false;
    try {
      final ok = await _channel
          .invokeMethod<bool>('openNotificationListenerSettings');
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('NotificationListenerBridge.openSettings: $e');
      return false;
    }
  }

  Future<dynamic> _handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'onNotification':
        final args = call.arguments;
        if (args is Map) {
          try {
            final event = ApkNotificationEvent.fromMap(args);
            _eventController.add(event);
          } catch (e) {
            debugPrint('NotificationListenerBridge: malformed event: $e');
          }
        }
        break;
      case 'onListenerStatus':
        if (call.arguments is bool) {
          _statusController.add(call.arguments as bool);
        }
        break;
    }
    return null;
  }

  @visibleForTesting
  Future<void> handleTestCall(MethodCall call) => _handleMethodCall(call);

  void dispose() {
    _eventController.close();
    _statusController.close();
  }
}
