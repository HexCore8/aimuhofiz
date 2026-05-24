import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/api_config.dart';
import '../../../../core/services/auth_service.dart';
import '../models/legitimacy_verdict.dart';

/// Rich scan result returned by `POST /api/v1/app/scan`.
///
/// Combines four signals server-side: permission risk, reputation DB, Google
/// Play lookup, and (when `sha256` is supplied) VirusTotal. The Uzbek-
/// localized [reasons] are produced by the server so we don't have to
/// re-localize on the device.
@immutable
class ServerScanResult {
  /// Authoritative verdict the UI should drive off:
  /// `trusted` / `store_listed` / `suspicious` / `suspicious_permissions`
  /// / `malicious` / `unknown`.
  final LegitimacyVerdict verdict;

  /// Friendly publisher label (e.g. "WhatsApp", "Gmail"). Comes from the
  /// reputation block's `label` field when available.
  final String? publisher;

  /// Play Store URL when reputation says the package is store-listed.
  final String? playStoreUrl;

  /// Server's permission-risk reasons (already in Uzbek). Use these in the
  /// audit-card explanation row.
  final List<String> reasons;

  /// Short Uzbek warning string from the permission-risk block
  /// (e.g. "🔴 XAVF: ..."). Often a one-liner suitable for the card title.
  final String? warning;

  /// 0-100 permission risk score; null if the server didn't grade it.
  final int? permissionRiskScore;

  /// Best-effort VirusTotal stats when sha256 was provided.
  final int? virusTotalMaliciousCount;
  final int? virusTotalEngineCount;

  /// Original JSON payload. Persisted in the legitimacy cache's `signalsJson`
  /// column so the audit UI can present richer info later without re-fetching.
  final Map<String, dynamic> rawJson;

  const ServerScanResult({
    required this.verdict,
    this.publisher,
    this.playStoreUrl,
    this.reasons = const [],
    this.warning,
    this.permissionRiskScore,
    this.virusTotalMaliciousCount,
    this.virusTotalEngineCount,
    required this.rawJson,
  });

  static ServerScanResult fromJson(Map<String, dynamic> json) {
    final overall = (json['overall_verdict'] as String?) ?? 'unknown';
    final reputation = (json['reputation'] as Map?)?.cast<String, dynamic>();
    final permRisk = (json['permission_risk'] as Map?)?.cast<String, dynamic>();
    final vt = (json['virustotal'] as Map?)?.cast<String, dynamic>();

    final reasons = ((permRisk?['reasons'] as List?) ?? const [])
        .whereType<String>()
        .toList(growable: false);

    String? playStoreUrl;
    if (reputation?['source'] == 'play_store' && reputation?['package_id'] != null) {
      playStoreUrl =
          'https://play.google.com/store/apps/details?id=${reputation!['package_id']}';
    }
    playStoreUrl ??= reputation?['play_url'] as String?;

    return ServerScanResult(
      verdict: ServerVerdict._parseVerdict(overall),
      publisher: reputation?['label'] as String?,
      playStoreUrl: playStoreUrl,
      reasons: reasons,
      warning: permRisk?['warning'] as String?,
      permissionRiskScore: _intOrNull(permRisk?['risk_score']),
      virusTotalMaliciousCount: _intOrNull(vt?['malicious_count']),
      virusTotalEngineCount: _intOrNull(vt?['total_engines']),
      rawJson: json,
    );
  }

  static int? _intOrNull(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw);
    return null;
  }
}

/// Server-side verdict shape returned by `POST /api/v1/packages/legitimacy`.
@immutable
class ServerVerdict {
  final LegitimacyVerdict verdict;
  final String? publisher;
  final String? playUrl;
  final String? installCountBand;
  final DateTime? lastCheckedAt;
  final Map<String, dynamic>? signals;

  const ServerVerdict({
    required this.verdict,
    this.publisher,
    this.playUrl,
    this.installCountBand,
    this.lastCheckedAt,
    this.signals,
  });

  /// Parse a single verdict map. Unknown verdict strings collapse to
  /// [LegitimacyVerdict.unverified] so a misbehaving server can't push the
  /// app into an inconsistent state.
  ///
  /// Supports both the legacy batch shape (`publisher`, `play_url`, ...) and
  /// the modern single-app shape (`label`, `source`, `confidence`, `report_count`).
  static ServerVerdict fromMap(Map<String, dynamic> map) {
    final verdict = _parseVerdict(map['verdict']);
    final publisher = (map['publisher'] as String?) ?? (map['label'] as String?);
    final source = map['source'] as String?;

    // Fold the modern fields into [signals] so downstream debug UI still has
    // access to them without changing the model surface.
    final extraSignals = <String, dynamic>{
      if (source != null) 'source': source,
      if (map['confidence'] != null) 'confidence': map['confidence'],
      if (map['report_count'] != null) 'report_count': map['report_count'],
      if (map['is_verified'] != null) 'is_verified': map['is_verified'],
      if (map['found'] != null) 'found': map['found'],
    };
    final mergedSignals = <String, dynamic>{
      ...?(map['signals'] as Map?)?.cast<String, dynamic>(),
      ...extraSignals,
    };

    return ServerVerdict(
      verdict: verdict,
      publisher: publisher,
      playUrl: map['play_url'] as String? ??
          (source == 'play_store'
              ? 'https://play.google.com/store/apps/details?id=${map['package_id']}'
              : null),
      installCountBand: map['install_count_band'] as String?,
      lastCheckedAt: _parseDate(map['last_checked_at']),
      signals: mergedSignals.isEmpty ? null : mergedSignals,
    );
  }

  static LegitimacyVerdict _parseVerdict(Object? raw) {
    if (raw is! String) return LegitimacyVerdict.unverified;
    switch (raw.toLowerCase()) {
      // Database-confirmed trusted publisher
      case 'trusted':
        return LegitimacyVerdict.trusted;
      // Server confirmed the package is on the official Play Store —
      // treat as trusted in the UI (label distinguishes the source).
      case 'store_listed':
      case 'store-listed':
      case 'storelisted':
      case 'play':
      case 'play_store':
        return LegitimacyVerdict.trusted;
      // Confirmed bad — explicit malware tier
      case 'malicious':
      case 'malware':
      case 'flagged':
        return LegitimacyVerdict.flagged;
      // User-reported (1-4 reports per the spec) — surface as "unverified"
      // (warn) until we add a dedicated tier.
      case 'suspicious':
        return LegitimacyVerdict.unverified;
      case 'unverified':
      case 'unknown':
        return LegitimacyVerdict.unverified;
      default:
        return LegitimacyVerdict.unverified;
    }
  }

  static DateTime? _parseDate(Object? raw) {
    if (raw is String) return DateTime.tryParse(raw);
    if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
    return null;
  }
}

/// Exception thrown by [PackageLegitimacyRemoteSource] on any failure path
/// (HTTP non-2xx, timeout, malformed payload, network error).
class PackageLegitimacyRemoteException implements Exception {
  final String message;
  final int? statusCode;
  const PackageLegitimacyRemoteException(this.message, {this.statusCode});

  @override
  String toString() =>
      'PackageLegitimacyRemoteException(${statusCode ?? "-"}): $message';
}

/// HTTP client for the batch legitimacy lookup endpoint.
///
/// Single responsibility — translates `[packageIds]` into a
/// `Map<packageId, ServerVerdict>` (or throws). Caching + retry queue logic
/// lives in [PackageLegitimacyService].
class PackageLegitimacyRemoteSource {
  final http.Client _client;
  final bool _ownsClient;
  final Future<String?> Function() _tokenProvider;

  PackageLegitimacyRemoteSource({
    http.Client? client,
    Future<String?> Function()? tokenProvider,
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null,
        _tokenProvider = tokenProvider ?? AuthService.getAccessToken;

  /// Full scan against `POST /api/v1/app/scan`.
  ///
  /// One call returns a combined verdict from permissions + reputation + Play
  /// + (optionally) VirusTotal. Per `docs/FRONTEND_CHANGELOG.md` §4, this is
  /// the endpoint the UI should drive off for sideloaded apps.
  ///
  /// Throws [PackageLegitimacyRemoteException] on any failure so the caller
  /// can fall back to its retry queue.
  Future<ServerScanResult> scanApp({
    required String packageId,
    required bool installerTrusted,
    required List<String> permissions,
    String? sha256,
  }) async {
    final url = Uri.parse('${ApiConfig.baseUrl}/api/v1/app/scan');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-API-Key': ApiConfig.apiKey,
    };
    final body = jsonEncode({
      'package_id': packageId,
      'installer_trusted': installerTrusted,
      'permissions': permissions,
      if (sha256 != null && sha256.isNotEmpty) 'sha256': sha256,
    });

    final http.Response response;
    try {
      response = await _client
          .post(url, headers: headers, body: body)
          .timeout(ApiConfig.packagesLegitimacyTimeout);
    } on TimeoutException catch (e) {
      throw PackageLegitimacyRemoteException('Timeout: $e');
    } catch (e) {
      throw PackageLegitimacyRemoteException('Network error: $e');
    }

    if (response.statusCode != 200) {
      throw PackageLegitimacyRemoteException(
        'Server returned ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw PackageLegitimacyRemoteException('Malformed JSON: $e');
    }

    try {
      return ServerScanResult.fromJson(decoded);
    } catch (e) {
      throw PackageLegitimacyRemoteException('Malformed scan payload: $e');
    }
  }

  /// Per-package lookup against `GET /api/v1/app/check?package_id=X`.
  ///
  /// This is the modern endpoint introduced 2026-05-25 (see
  /// `docs/08_ONDEVICE_APP_CHECK.md`). It returns one verdict at a time and
  /// includes a `source` field (`database` / `play_store` / `none`) plus an
  /// optional `label`. We call this only for *sideloaded* packages —
  /// system / store-installed apps are trusted on-device and never hit the
  /// network.
  ///
  /// Throws [PackageLegitimacyRemoteException] on any failure. The caller is
  /// expected to fall through to its retry queue.
  Future<ServerVerdict> checkSingle(String packageId) async {
    final url = Uri.parse(
      '${ApiConfig.baseUrl}/api/v1/app/check'
      '?package_id=${Uri.encodeQueryComponent(packageId)}',
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      'X-API-Key': ApiConfig.apiKey,
    };

    final http.Response response;
    try {
      response = await _client
          .get(url, headers: headers)
          .timeout(ApiConfig.packagesLegitimacyTimeout);
    } on TimeoutException catch (e) {
      throw PackageLegitimacyRemoteException('Timeout: $e');
    } catch (e) {
      throw PackageLegitimacyRemoteException('Network error: $e');
    }

    if (response.statusCode != 200) {
      throw PackageLegitimacyRemoteException(
        'Server returned ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw PackageLegitimacyRemoteException('Malformed JSON: $e');
    }

    try {
      return ServerVerdict.fromMap(decoded);
    } catch (e) {
      throw PackageLegitimacyRemoteException('Malformed verdict payload: $e');
    }
  }

  Future<Map<String, ServerVerdict>> lookupBatch(List<String> packageIds) async {
    if (packageIds.isEmpty) return const {};

    // Server-side limit: chunk and merge.
    if (packageIds.length > ApiConfig.packagesLegitimacyMaxBatch) {
      final merged = <String, ServerVerdict>{};
      for (var i = 0; i < packageIds.length;
          i += ApiConfig.packagesLegitimacyMaxBatch) {
        final end = (i + ApiConfig.packagesLegitimacyMaxBatch)
            .clamp(0, packageIds.length);
        final chunk = packageIds.sublist(i, end);
        merged.addAll(await lookupBatch(chunk));
      }
      return merged;
    }

    final url = Uri.parse('${ApiConfig.baseUrl}${ApiConfig.packagesLegitimacyPath}');
    final token = await _tokenProvider();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
    final body = jsonEncode({'package_ids': packageIds});

    final http.Response response;
    try {
      response = await _client
          .post(url, headers: headers, body: body)
          .timeout(ApiConfig.packagesLegitimacyTimeout);
    } on TimeoutException catch (e) {
      throw PackageLegitimacyRemoteException('Timeout: $e');
    } catch (e) {
      throw PackageLegitimacyRemoteException('Network error: $e');
    }

    if (response.statusCode != 200) {
      throw PackageLegitimacyRemoteException(
        'Server returned ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw PackageLegitimacyRemoteException('Malformed JSON: $e');
    }

    final rawVerdicts = decoded['verdicts'];
    if (rawVerdicts is! Map) {
      throw const PackageLegitimacyRemoteException('Missing "verdicts" field');
    }

    final results = <String, ServerVerdict>{};
    rawVerdicts.forEach((pkg, raw) {
      if (pkg is! String || raw is! Map) return;
      try {
        results[pkg] = ServerVerdict.fromMap(raw.cast<String, dynamic>());
      } catch (e) {
        debugPrint('PackageLegitimacyRemoteSource: skipping malformed verdict for $pkg: $e');
      }
    });
    return results;
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
