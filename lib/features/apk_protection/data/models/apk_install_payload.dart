import 'package:flutter/foundation.dart';

/// Metadata about an intercepted APK install attempt.
///
/// Sent over the `uz.aisurface.firiblock/apk_intercept` MethodChannel as the
/// payload of `onWarningReady`. The Dart side parses this into a domain object
/// for the warning page.
@immutable
class ApkInstallPayload {
  final String filename;
  final int sizeBytes;
  final String? sha256;
  final String? sourcePackage;
  final String? cachedPath;

  const ApkInstallPayload({
    required this.filename,
    required this.sizeBytes,
    this.sha256,
    this.sourcePackage,
    this.cachedPath,
  });

  static ApkInstallPayload fromMap(Map<dynamic, dynamic> map) {
    final filename = map['filename'] as String?;
    if (filename == null || filename.isEmpty) {
      throw const FormatException('filename is required');
    }
    final size = map['sizeBytes'];
    final sizeBytes = switch (size) {
      int v => v,
      double v => v.toInt(),
      String v => int.tryParse(v) ?? 0,
      _ => 0,
    };
    return ApkInstallPayload(
      filename: filename,
      sizeBytes: sizeBytes,
      sha256: map['sha256'] as String?,
      sourcePackage: map['sourcePackage'] as String?,
      cachedPath: map['cachedPath'] as String?,
    );
  }

  /// Human-readable size in MB or KB. Returns "?" when missing.
  String get humanSize {
    if (sizeBytes <= 0) return '?';
    if (sizeBytes < 1024) return '$sizeBytes B';
    if (sizeBytes < 1024 * 1024) {
      final kb = sizeBytes / 1024;
      return '${kb.toStringAsFixed(1)} KB';
    }
    final mb = sizeBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  /// Short prefix of the SHA-256 (first 16 hex chars). Used for the warning
  /// page's "file fingerprint" so the user can compare with the system
  /// installer's own info.
  String get shortSha256 {
    final h = sha256;
    if (h == null || h.length < 16) return h ?? '';
    return '${h.substring(0, 8)}...${h.substring(h.length - 8)}';
  }

  /// Friendly display name for the source app (or null if unknown).
  String? get sourceAppLabel {
    final pkg = sourcePackage;
    if (pkg == null) return null;
    switch (pkg) {
      case 'org.telegram.messenger':
      case 'org.telegram.messenger.web':
      case 'org.thunderdog.challegram':
        return 'Telegram';
      case 'com.whatsapp':
      case 'com.whatsapp.w4b':
        return 'WhatsApp';
      case 'com.viber.voip':
        return 'Viber';
      case 'com.imo.android.imoim':
        return 'IMO';
      case 'org.thoughtcrime.securesms':
        return 'Signal';
      case 'com.facebook.orca':
        return 'Messenger';
      case 'com.google.android.apps.messaging':
        return 'Messages';
      case 'com.skype.raider':
        return 'Skype';
      case 'jp.naver.line.android':
        return 'LINE';
      case 'com.kakao.talk':
        return 'KakaoTalk';
      case 'ru.ok.messages':
        return 'TamTam';
      case 'com.discord':
        return 'Discord';
      case 'com.zing.zalo':
        return 'Zalo';
      case 'com.tencent.mm':
        return 'WeChat';
      default:
        return pkg;
    }
  }
}
