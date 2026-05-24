import '../../domain/entities/installed_app.dart';
import 'legitimacy_verdict.dart';

/// Channel-layer DTO used to marshal app info between Kotlin and Dart.
///
/// The native side sends a Map; this class parses it defensively (missing
/// fields are tolerated because OEM ROMs sometimes omit `versionName` etc.).
class InstalledAppInfo {
  final String packageName;
  final String appLabel;
  final String? versionName;
  final String? installerPackage;
  final DateTime? firstInstallTime;
  final DateTime? lastUpdateTime;
  final bool isSystemApp;
  final String? signingCertSha256;

  const InstalledAppInfo({
    required this.packageName,
    required this.appLabel,
    required this.isSystemApp,
    this.versionName,
    this.installerPackage,
    this.firstInstallTime,
    this.lastUpdateTime,
    this.signingCertSha256,
  });

  /// Parse a map received over MethodChannel into an [InstalledAppInfo].
  /// Missing optional fields are kept as `null`; missing required fields throw.
  static InstalledAppInfo fromMap(Map<dynamic, dynamic> map) {
    final packageName = map['packageName'] as String?;
    if (packageName == null || packageName.isEmpty) {
      throw const FormatException('packageName is required');
    }

    final appLabel = (map['appLabel'] as String?) ?? packageName;

    return InstalledAppInfo(
      packageName: packageName,
      appLabel: appLabel,
      versionName: map['versionName'] as String?,
      installerPackage: map['installerPackage'] as String?,
      firstInstallTime: _parseDate(map['firstInstallTime']),
      lastUpdateTime: _parseDate(map['lastUpdateTime']),
      isSystemApp: (map['isSystemApp'] as bool?) ?? false,
      signingCertSha256: map['signingCertSha256'] as String?,
    );
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw == null) return null;
    if (raw is int) {
      return DateTime.fromMillisecondsSinceEpoch(raw);
    }
    if (raw is String) {
      return DateTime.tryParse(raw);
    }
    return null;
  }

  /// Promote the DTO into a domain [InstalledApp] with the given verdict.
  InstalledApp toDomain({
    required LegitimacyVerdict verdict,
    String? publisher,
    String? playStoreUrl,
    String? scanSignalsJson,
  }) {
    return InstalledApp(
      packageName: packageName,
      appLabel: appLabel,
      versionName: versionName,
      installerPackage: installerPackage,
      firstInstallTime: firstInstallTime,
      lastUpdateTime: lastUpdateTime,
      isSystemApp: isSystemApp,
      signingCertSha256: signingCertSha256,
      verdict: verdict,
      publisher: publisher,
      playStoreUrl: playStoreUrl,
      scanSignalsJson: scanSignalsJson,
    );
  }
}
