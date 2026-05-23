import 'package:equatable/equatable.dart';

import '../../data/models/legitimacy_verdict.dart';

/// Domain entity representing an installed application with its trust verdict.
class InstalledApp extends Equatable {
  final String packageName;
  final String appLabel;
  final String? versionName;
  final String? installerPackage;
  final DateTime? firstInstallTime;
  final DateTime? lastUpdateTime;
  final bool isSystemApp;
  final String? signingCertSha256;
  final LegitimacyVerdict verdict;
  final String? publisher;
  final String? playStoreUrl;

  const InstalledApp({
    required this.packageName,
    required this.appLabel,
    required this.isSystemApp,
    required this.verdict,
    this.versionName,
    this.installerPackage,
    this.firstInstallTime,
    this.lastUpdateTime,
    this.signingCertSha256,
    this.publisher,
    this.playStoreUrl,
  });

  InstalledApp copyWith({
    LegitimacyVerdict? verdict,
    String? publisher,
    String? playStoreUrl,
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
      verdict: verdict ?? this.verdict,
      publisher: publisher ?? this.publisher,
      playStoreUrl: playStoreUrl ?? this.playStoreUrl,
    );
  }

  @override
  List<Object?> get props => [
        packageName,
        appLabel,
        versionName,
        installerPackage,
        firstInstallTime,
        lastUpdateTime,
        isSystemApp,
        signingCertSha256,
        verdict,
        publisher,
        playStoreUrl,
      ];
}
