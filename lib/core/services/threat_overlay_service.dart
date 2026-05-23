import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart' as overlay;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../services/fraud_detector.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service to manage floating threat overlay during calls
class ThreatOverlayService {
  static bool _isOverlayActive = false;
  static bool _isOverlayReady = false;
  static String? _pendingShareData;
  static FraudResult? _currentThreat;
  static String? _currentPhoneNumber;
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static bool get isOverlayActive => _isOverlayActive;
  static FraudResult? get currentThreat => _currentThreat;
  static String? get currentPhoneNumber => _currentPhoneNumber;

  /// Initialize the overlay service
  static Future<void> initialize() async {
    // Initialize local notifications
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

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
  }

  /// Handle notification tap
  static void _onNotificationTapped(NotificationResponse response) {
    // When notification is tapped, the app will open
    // Navigation will be handled by the main app checking for stored threat data
    if (response.payload != null) {
      try {
        final payload = jsonDecode(response.payload!);
        if (payload['type'] == 'fraud_alert') {
          // The threat data is already stored, so the main app will pick it up
          debugPrint('Notification tapped - fraud alert');
        }
      } catch (e) {
        debugPrint('Error parsing notification payload: $e');
      }
    }
  }

  /// Show the threat overlay when fraud is detected (first time only)
  static Future<void> showThreatOverlay({
    required FraudResult fraudResult,
    required String phoneNumber,
  }) async {
    debugPrint('ThreatOverlayService.showThreatOverlay called');
    debugPrint('  - Score: ${fraudResult.score}');
    debugPrint('  - Phone: $phoneNumber');

    _currentThreat = fraudResult;
    _currentPhoneNumber = phoneNumber;

    // Store threat data for navigation
    await _storeThreatData(fraudResult, phoneNumber);

    // Only show overlay if not already active — otherwise use shareData for updates
    if (!_isOverlayActive) {
      await _showSystemOverlay(fraudResult);
      // Show notification only on first display
      await _showNotification(fraudResult, phoneNumber);
    }

    debugPrint('ThreatOverlayService.showThreatOverlay complete');
  }

  /// Update an already-visible overlay with new fraud data (no close/reopen)
  static Future<void> updateThreatOverlay({
    required FraudResult fraudResult,
    required String phoneNumber,
  }) async {
    _currentThreat = fraudResult;
    _currentPhoneNumber = phoneNumber;
    await _storeThreatData(fraudResult, phoneNumber);

    // Send data to the running overlay via shareData — no close/reopen
    if (_isOverlayActive && Platform.isAndroid) {
      final data = jsonEncode({
        'fraud_result': fraudResult.toJson(),
        'phone_number': phoneNumber,
      });

      if (!_isOverlayReady) {
        // Overlay widget hasn't mounted yet — buffer the latest data
        _pendingShareData = data;
        return;
      }

      try {
        await overlay.FlutterOverlayWindow.shareData(data);
      } catch (e) {
        debugPrint('Error sending data to overlay: $e');
      }
    }
  }

  /// Store threat data for navigation
  static Future<void> _storeThreatData(
    FraudResult fraudResult,
    String phoneNumber,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_threat_data', jsonEncode({
      'fraud_result': fraudResult.toJson(),
      'phone_number': phoneNumber,
      'timestamp': DateTime.now().toIso8601String(),
    }));
  }

  /// Show system overlay (Android only)
  /// IMPORTANT: Never request permission during a call - only check if granted
  static Future<void> _showSystemOverlay(FraudResult fraudResult) async {
    if (!Platform.isAndroid) return;
    try {
      debugPrint('_showSystemOverlay: Checking permission...');

      // Check if overlay permission is granted - DO NOT request during call
      final hasPermission = await overlay.FlutterOverlayWindow.isPermissionGranted();
      debugPrint('_showSystemOverlay: Permission granted = $hasPermission');

      if (!hasPermission) {
        // DO NOT request permission during a call - just use notification fallback
        debugPrint('_showSystemOverlay: Permission not granted, using notification fallback');
        return;
      }

      // Close any existing overlay first
      if (_isOverlayActive) {
        debugPrint('_showSystemOverlay: Closing existing overlay...');
        try {
          await overlay.FlutterOverlayWindow.closeOverlay();
        } catch (e) {
          debugPrint('_showSystemOverlay: Error closing existing overlay: $e');
        }
        _isOverlayActive = false;
        await Future.delayed(const Duration(milliseconds: 200));
      }

      debugPrint('_showSystemOverlay: Showing new overlay...');

      // Show overlay with responsive size — matchParent width (-1) and
      // wrapContent height (-2) so the overlay adapts to any screen size.
      await overlay.FlutterOverlayWindow.showOverlay(
        height: -2,
        width: 300,
        alignment: overlay.OverlayAlignment.topCenter,
        overlayTitle: "AI Muhofiz - Fraud Alert",
        flag: overlay.OverlayFlag.defaultFlag,
        visibility: overlay.NotificationVisibility.visibilityPublic,
        enableDrag: true,
        positionGravity: overlay.PositionGravity.auto,
      );

      _isOverlayActive = true;
      _isOverlayReady = false;
      debugPrint('_showSystemOverlay: Overlay shown, waiting for widget to mount...');

      // Wait for overlay widget to mount and register its listener
      await Future.delayed(const Duration(milliseconds: 600));
      _isOverlayReady = true;

      // Flush any data that was queued while the overlay was mounting
      if (_pendingShareData != null) {
        try {
          await overlay.FlutterOverlayWindow.shareData(_pendingShareData!);
        } catch (e) {
          debugPrint('_showSystemOverlay: Error flushing pending data: $e');
        }
        _pendingShareData = null;
      }

      debugPrint('_showSystemOverlay: Overlay ready!');
    } catch (e) {
      debugPrint('_showSystemOverlay: Error showing overlay: $e');
      _isOverlayActive = false;
      _isOverlayReady = false;
      // Fallback to notification if overlay fails
    }
  }

  /// Show notification
  static Future<void> _showNotification(
    FraudResult fraudResult,
    String phoneNumber,
  ) async {
    final androidDetails = AndroidNotificationDetails(
      'fraud_detection_channel',
      'Fraud Detection Alerts',
      channelDescription: 'Notifications for detected fraud during calls',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      styleInformation: BigTextStyleInformation(
        '${fraudResult.warningMessage}\nRisk Score: ${fraudResult.score.toStringAsFixed(0)}%',
      ),
      ongoing: true,
      autoCancel: false,
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    final notificationDetails = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notificationsPlugin.show(
      1001, // Unique ID for fraud alert
      '🔴 Fraud Alert',
      '${fraudResult.warningMessage}\nRisk: ${fraudResult.score.toStringAsFixed(0)}%',
      notificationDetails,
      payload: jsonEncode({
        'type': 'fraud_alert',
        'phone_number': phoneNumber,
      }),
    );
  }

  /// Hide the threat overlay
  static Future<void> hideThreatOverlay() async {
    if (_isOverlayActive && Platform.isAndroid) {
      try {
        await overlay.FlutterOverlayWindow.closeOverlay();
      } catch (e) {
        debugPrint('Error hiding threat overlay: $e');
      }
    }
    _isOverlayActive = false;
    _isOverlayReady = false;
    _pendingShareData = null;

    // Cancel notification
    await _notificationsPlugin.cancel(1001);

    // Clear stored threat data after a delay (to allow navigation)
    // Don't clear immediately in case app needs to read it
  }

  /// Get stored threat data
  static Future<Map<String, dynamic>?> getStoredThreatData() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('last_threat_data');
    if (data != null) {
      return jsonDecode(data) as Map<String, dynamic>;
    }
    return null;
  }

  /// Clear stored threat data
  static Future<void> clearStoredThreatData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('last_threat_data');
  }
}

