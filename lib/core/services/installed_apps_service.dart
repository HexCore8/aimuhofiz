import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../features/apk_protection/data/models/app_scan_data.dart';
import '../../features/apk_protection/data/models/installed_app_info.dart';

/// Dart-side wrapper for the native [uz.aisurface.aimuhofiz/installed_apps] MethodChannel.
///
/// All methods are Android-only — iOS calls return safe defaults (empty list, null icon).
class InstalledAppsService {
  static const _channel = MethodChannel('uz.aisurface.aimuhofiz/installed_apps');

  static final InstalledAppsService _instance = InstalledAppsService._internal();
  factory InstalledAppsService() => _instance;
  InstalledAppsService._internal();

  /// Allow tests to inject a mock channel by overriding the platform handler.
  @visibleForTesting
  static MethodChannel get channel => _channel;

  /// List user-installed (non-system, non-self) apps. Empty on iOS.
  Future<List<InstalledAppInfo>> listInstalledApps() async {
    if (!Platform.isAndroid) return const [];
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('listInstalledApps');
      if (raw == null) return const [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map((m) {
            try {
              return InstalledAppInfo.fromMap(m);
            } catch (e) {
              debugPrint('InstalledAppsService: skipping malformed entry: $e');
              return null;
            }
          })
          .whereType<InstalledAppInfo>()
          .toList(growable: false);
    } on PlatformException catch (e) {
      debugPrint('InstalledAppsService.listInstalledApps PlatformException: $e');
      return const [];
    }
  }

  /// Get a base64-encoded PNG icon for [packageName]. Returns null on iOS or failure.
  Future<String?> getAppIcon(String packageName) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<String?>(
        'getAppIcon',
        {'packageName': packageName},
      );
    } on PlatformException catch (e) {
      debugPrint('InstalledAppsService.getAppIcon($packageName): $e');
      return null;
    }
  }

  /// Deep-link to the system app details page for [packageName].
  Future<bool> openAppDetailsSettings(String packageName) async {
    if (!Platform.isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openAppDetailsSettings',
        {'packageName': packageName},
      );
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('InstalledAppsService.openAppDetailsSettings($packageName): $e');
      return false;
    }
  }

  /// Open the Play Store listing for [packageName] (native app if available,
  /// otherwise the public web URL).
  Future<bool> openPlayStorePage(String packageName) async {
    if (!Platform.isAndroid) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openPlayStorePage',
        {'packageName': packageName},
      );
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('InstalledAppsService.openPlayStorePage($packageName): $e');
      return false;
    }
  }

  /// Compute the on-device payload for `POST /api/v1/app/scan` — permissions
  /// (with injected special-access markers) and the APK's SHA-256.
  ///
  /// Returns null if the package is uninstalled or the native side fails.
  /// SHA-256 alone can be tens of milliseconds to seconds depending on APK
  /// size, so callers should cache the result.
  Future<AppScanData?> getAppScanData(String packageName) async {
    if (!Platform.isAndroid) return null;
    try {
      final raw = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getAppScanData',
        {'packageName': packageName},
      );
      if (raw == null) return null;
      return AppScanData.fromMap(raw);
    } on PlatformException catch (e) {
      debugPrint('InstalledAppsService.getAppScanData($packageName): $e');
      return null;
    }
  }

  /// Whether [installerPackage] is a recognized alternative store
  /// (e.g. Galaxy Store, F-Droid). Used during legitimacy classification.
  Future<bool> isAlternativeStore(String? installerPackage) async {
    if (!Platform.isAndroid || installerPackage == null) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'isAlternativeStore',
        {'installerPackage': installerPackage},
      );
      return ok ?? false;
    } on PlatformException catch (e) {
      debugPrint('InstalledAppsService.isAlternativeStore: $e');
      return false;
    }
  }
}
