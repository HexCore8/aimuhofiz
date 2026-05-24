import 'package:flutter/foundation.dart';

/// VirusTotal-backed verdict returned by `POST /api/v1/apk/check`.
///
/// Only the APK's SHA-256 is sent to the server; the file itself is never
/// uploaded. The server forwards the hash to VirusTotal.
enum ApkHashVerdictKind {
  /// File is known and considered safe.
  clean,

  /// File has some negative signals but isn't conclusively malicious.
  suspicious,

  /// File is known-bad (malware / fraud).
  malicious,

  /// File is unknown to the threat-intel backend. Not the same as "safe".
  unknown;

  /// Parse the server's `verdict` string. Unknown values fall through to
  /// [unknown] so a misbehaving server can't push the app into an
  /// inconsistent state.
  static ApkHashVerdictKind fromString(String? raw) {
    if (raw == null) return ApkHashVerdictKind.unknown;
    switch (raw.toLowerCase().trim()) {
      case 'clean':
      case 'safe':
        return ApkHashVerdictKind.clean;
      case 'suspicious':
        return ApkHashVerdictKind.suspicious;
      case 'malicious':
      case 'malware':
        return ApkHashVerdictKind.malicious;
      default:
        return ApkHashVerdictKind.unknown;
    }
  }

  /// Uzbek user-facing label.
  String get uzbekLabel {
    switch (this) {
      case ApkHashVerdictKind.clean:
        return 'Xavfsiz';
      case ApkHashVerdictKind.suspicious:
        return 'Shubhali';
      case ApkHashVerdictKind.malicious:
        return 'Zararli';
      case ApkHashVerdictKind.unknown:
        return "Noma'lum";
    }
  }
}

/// Full response payload from `/api/v1/apk/check`. Optional fields default to
/// null when the server omits them.
///
/// Real server response shape (observed 2026-05-24):
///   {
///     "sha256": "...",
///     "verdict": "clean|suspicious|malicious|unknown",
///     "malicious_count": 0,
///     "total_engines": 75,
///     "status": "ok|unavailable|...",
///     "cached": true,
///     "checked_at": "ISO-8601"
///   }
@immutable
class ApkHashVerdict {
  final ApkHashVerdictKind kind;

  /// Number of AV engines that flagged the sample (when available).
  final int? enginesPositive;

  /// Total number of AV engines consulted (when available).
  final int? enginesTotal;

  /// Server-side status hint. `"unavailable"` means the upstream threat-intel
  /// backend (VirusTotal) couldn't be reached — the [kind] will be
  /// [ApkHashVerdictKind.unknown] in that case, and we surface a distinct
  /// "couldn't check" hint instead of pretending nothing was found.
  final String? status;

  /// VirusTotal permalink for the sample (when available).
  final String? permalink;

  /// Optional human-readable detail message from the server.
  final String? message;

  const ApkHashVerdict({
    required this.kind,
    this.enginesPositive,
    this.enginesTotal,
    this.status,
    this.permalink,
    this.message,
  });

  /// Parse a server JSON payload defensively. Field names match the real
  /// server first, then fall back to common alternate spellings.
  static ApkHashVerdict fromJson(Map<String, dynamic> json) {
    return ApkHashVerdict(
      kind: ApkHashVerdictKind.fromString(json['verdict'] as String?),
      enginesPositive: _intOrNull(json['malicious_count']) ??
          _intOrNull(json['engines_positive']) ??
          _intOrNull(json['positives']) ??
          _intOrNull(json['malicious']),
      enginesTotal: _intOrNull(json['total_engines']) ??
          _intOrNull(json['engines_total']) ??
          _intOrNull(json['total']),
      status: json['status'] as String?,
      permalink: json['permalink'] as String? ?? json['url'] as String?,
      message: json['detail'] as String? ??
          json['message'] as String? ??
          json['description'] as String?,
    );
  }

  static int? _intOrNull(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }

  /// True when the upstream threat-intel backend wasn't actually consulted.
  /// Used by the UI to distinguish "VirusTotal had no record" from
  /// "we couldn't reach VirusTotal at all".
  bool get isBackendUnavailable {
    final s = status?.toLowerCase();
    if (s == 'unavailable' || s == 'unreachable' || s == 'error') return true;
    // Heuristic: an `unknown` verdict with zero engines consulted means the
    // lookup didn't actually run.
    return kind == ApkHashVerdictKind.unknown &&
        (enginesTotal ?? 0) == 0;
  }

  /// Concise detection summary like "3/75" when both fields are present and
  /// meaningful; otherwise null.
  String? get detectionSummary {
    final p = enginesPositive;
    final t = enginesTotal;
    if (p == null || t == null || t <= 0) return null;
    return '$p/$t';
  }
}
