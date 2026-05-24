import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart' as overlay;
import 'package:shared_preferences/shared_preferences.dart';

import 'fraud_detector.dart';

/// Threat overlay subsystem.
///
/// The overlay is the **floating window** the user sees when a call is being
/// monitored and the fraud score reaches a meaningful level. It runs in a
/// dedicated Flutter engine launched by the `flutter_overlay_window` plugin
/// — main↔overlay communication is exclusively through `shareData`.
///
/// Lifecycle (from the calling code's POV):
///
///   await ThreatOverlayService.initialize();   // once at app start
///   await ThreatOverlayService.update(result, phone);   // per fraud tick
///   await ThreatOverlayService.hide();         // on call end
///
/// `update` is idempotent and threshold-gated:
///   * score < [_showThreshold]  → ensure overlay is hidden, return
///   * score ≥ [_showThreshold]  → show (first time) or push fresh data
///                                  to the already-running overlay
///
/// This replaces the previous service which had a much larger surface
/// (`showThreatOverlay`, `updateThreatOverlay`, internal flags for
/// `_isOverlayActive` / `_isOverlayReady`, SharedPreferences-based bridge,
/// pending-data buffer, etc).
class ThreatOverlayService {
  /// Fraud score that triggers the overlay. Anything below stays quiet.
  /// Matches the in-app "Shubhali" threshold used elsewhere.
  static const double _showThreshold = 30.0;

  /// Settle time after `showOverlay` returns before the overlay's Dart side
  /// has registered its `overlayListener` and is ready to receive `shareData`.
  /// 500ms is the plugin's documented "safe" wait on slow devices.
  static const Duration _overlayMountDelay = Duration(milliseconds: 500);

  static const int _notificationId = 1001;
  static const String _notifChannelId = 'fraud_detection_channel';
  static const String _notifChannelName = 'Fraud Detection Alerts';

  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static bool _shown = false;
  static FraudResult? _lastResult;
  static String? _lastPhoneNumber;

  /// Last fraud result that crossed the show threshold. Read by
  /// `main.dart`'s threat-deeplink logic on cold-start.
  static FraudResult? get currentThreat => _lastResult;
  static String? get currentPhoneNumber => _lastPhoneNumber;

  /// Whether the floating window is currently visible.
  static bool get isOverlayActive => _shown;

  /// Show the overlay at call start in its "analyzing" state. This bypasses
  /// the score threshold — we want the user to *see* that monitoring is
  /// active from the moment the call begins, even if no fraud has been
  /// detected yet. Subsequent calls to [update] will refresh the score in
  /// place.
  static Future<void> showInitial(String phoneNumber) async {
    final placeholder = FraudResult(
      score: 0,
      mlScore: 0,
      isFraud: false,
      riskLevel: 'SAFE',
      keywordsFound: const {},
      totalKeywords: 0,
      warningMessage: "Qo'ng'iroq tahlil qilinmoqda...",
    );
    _lastResult = placeholder;
    _lastPhoneNumber = phoneNumber;
    await _storeThreatData(placeholder, phoneNumber);
    if (!_shown) {
      await _show(placeholder, phoneNumber);
    } else {
      await _shareData(placeholder, phoneNumber);
    }
  }

  /// One-time setup. Initialises the local-notification plugin so the
  /// fallback path works even when the overlay permission was denied.
  static Future<void> initialize() async {
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );
    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (_) {
        // The main app picks up the stored threat data on next foreground.
      },
    );
  }

  /// Push the latest fraud result. If the overlay isn't visible yet (no
  /// prior [showInitial] call) and the score crosses [_showThreshold], the
  /// overlay is shown then. If it's already visible, we just push fresh
  /// data — the overlay stays up for the lifetime of the call (it's only
  /// torn down by [hide]).
  static Future<void> update({
    required FraudResult fraudResult,
    required String phoneNumber,
  }) async {
    _lastResult = fraudResult;
    _lastPhoneNumber = phoneNumber;
    await _storeThreatData(fraudResult, phoneNumber);

    if (_shown) {
      await _shareData(fraudResult, phoneNumber);
      return;
    }

    // Not yet shown: bring it up only once the score is meaningful.
    if (fraudResult.score >= _showThreshold) {
      await _show(fraudResult, phoneNumber);
    }
  }

  /// Tear down the overlay and any active notification. Called at call end.
  static Future<void> hide() async {
    if (_shown) await _hideOverlayInternal();
    try {
      await _notifications.cancel(_notificationId);
    } catch (e) {
      debugPrint('ThreatOverlayService.hide: cancel notif: $e');
    }
  }

  // --- Internal -------------------------------------------------------------

  static Future<void> _show(FraudResult result, String phoneNumber) async {
    debugPrint(
      'ThreatOverlayService: _show (score=${result.score.toStringAsFixed(1)})',
    );

    // Always fire the notification — it's the universal fallback.
    await _fireNotification(result, phoneNumber);

    if (!Platform.isAndroid) return;
    final hasPerm = await _hasOverlayPermission();
    if (!hasPerm) {
      debugPrint(
        'ThreatOverlayService: SYSTEM_ALERT_WINDOW not granted — '
        'notification-only mode',
      );
      return;
    }

    try {
      await overlay.FlutterOverlayWindow.showOverlay(
        overlayTitle: 'AI Muhofiz',
        overlayContent: 'Tahdid aniqlandi',
        flag: overlay.OverlayFlag.defaultFlag,
        visibility: overlay.NotificationVisibility.visibilityPublic,
        positionGravity: overlay.PositionGravity.auto,
        height: -2, // wrap_content
        width: -1, // match_parent
        alignment: overlay.OverlayAlignment.topCenter,
        enableDrag: true,
      );
      _shown = true;
      // Give the secondary Flutter engine time to mount its widget tree and
      // register the overlay listener; otherwise the first `shareData` is
      // dropped on the floor.
      await Future.delayed(_overlayMountDelay);
      await _shareData(result, phoneNumber);
    } catch (e) {
      debugPrint('ThreatOverlayService: showOverlay failed: $e');
      _shown = false;
    }
  }

  static Future<void> _hideOverlayInternal() async {
    if (!Platform.isAndroid) {
      _shown = false;
      return;
    }
    try {
      await overlay.FlutterOverlayWindow.closeOverlay();
    } catch (e) {
      debugPrint('ThreatOverlayService: closeOverlay failed: $e');
    }
    _shown = false;
  }

  static Future<void> _shareData(FraudResult result, String phoneNumber) async {
    if (!Platform.isAndroid) return;
    try {
      await overlay.FlutterOverlayWindow.shareData(
        jsonEncode({
          'fraud_result': result.toJson(),
          'phone_number': phoneNumber,
        }),
      );
    } catch (e) {
      debugPrint('ThreatOverlayService: shareData failed: $e');
    }
  }

  static Future<bool> _hasOverlayPermission() async {
    if (!Platform.isAndroid) return false;
    try {
      final v = await overlay.FlutterOverlayWindow.isPermissionGranted();
      return v == true;
    } catch (e) {
      debugPrint('ThreatOverlayService: permission probe failed: $e');
      return false;
    }
  }

  static Future<void> _fireNotification(
    FraudResult result,
    String phoneNumber,
  ) async {
    final score = result.score.toStringAsFixed(0);
    final title = result.score >= 70 ? '🔴 Firibgarlik xavfi' : '🟠 Shubhali';
    final body = '${result.warningMessage}\nXavf darajasi: $score%';

    final androidDetails = AndroidNotificationDetails(
      _notifChannelId,
      _notifChannelName,
      channelDescription: 'Qo\'ng\'iroq paytida firibgarlik ogohlantirishlari',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(body),
      ongoing: result.score >= 70,
      autoCancel: false,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    try {
      await _notifications.show(
        _notificationId,
        title,
        body,
        NotificationDetails(android: androidDetails, iOS: iosDetails),
        payload: jsonEncode({
          'type': 'fraud_alert',
          'phone_number': phoneNumber,
          'score': result.score,
        }),
      );
    } catch (e) {
      debugPrint('ThreatOverlayService: notification show failed: $e');
    }
  }

  // --- Cold-start deeplink storage -----------------------------------------

  /// Persist the latest threat so `main.dart` can re-open the threat page
  /// when the user comes back to the app from a notification or overlay tap.
  static Future<void> _storeThreatData(
    FraudResult fraudResult,
    String phoneNumber,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'last_threat_data',
        jsonEncode({
          'fraud_result': fraudResult.toJson(),
          'phone_number': phoneNumber,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      );
    } catch (e) {
      debugPrint('ThreatOverlayService: storeThreatData failed: $e');
    }
  }

  static Future<Map<String, dynamic>?> getStoredThreatData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('last_threat_data');
      if (raw == null) return null;
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('ThreatOverlayService: getStoredThreatData failed: $e');
      return null;
    }
  }

  static Future<void> clearStoredThreatData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('last_threat_data');
    } catch (e) {
      debugPrint('ThreatOverlayService: clearStoredThreatData failed: $e');
    }
  }
}
