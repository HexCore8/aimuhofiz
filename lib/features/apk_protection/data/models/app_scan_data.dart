import 'package:flutter/foundation.dart';

/// On-device data gathered for `POST /api/v1/app/scan`.
///
/// Computed lazily per-package by the native side because hashing the APK
/// file is multi-MB I/O — we only want to pay that cost for genuinely
/// sideloaded apps. Cached for 14 days via the existing legitimacy cache.
@immutable
class AppScanData {
  /// Effective permissions for the scan: the manifest's
  /// `requestedPermissions` merged with injected markers for special-access
  /// state (BIND_ACCESSIBILITY_SERVICE when the service is enabled,
  /// BIND_DEVICE_ADMIN when the package is an active admin). The server
  /// keys all of its fraud-combination detection off this list.
  final List<String> permissions;

  /// SHA-256 hex of the APK file at `applicationInfo.sourceDir`. Null when
  /// the native side couldn't read the APK (rare). Sending it triggers the
  /// VirusTotal leg of the scan.
  final String? sha256;

  /// True if the user has turned on the package's accessibility service
  /// (informational only — already reflected in [permissions]).
  final bool accessibilityEnabled;

  /// True if the package is an active device admin (informational only —
  /// already reflected in [permissions]).
  final bool deviceAdminActive;

  const AppScanData({
    required this.permissions,
    this.sha256,
    this.accessibilityEnabled = false,
    this.deviceAdminActive = false,
  });

  static AppScanData fromMap(Map<dynamic, dynamic> map) {
    final perms = (map['permissions'] as List?)
            ?.whereType<String>()
            .toList(growable: false) ??
        const <String>[];
    return AppScanData(
      permissions: perms,
      sha256: map['sha256'] as String?,
      accessibilityEnabled: (map['accessibilityEnabled'] as bool?) ?? false,
      deviceAdminActive: (map['deviceAdminActive'] as bool?) ?? false,
    );
  }
}
