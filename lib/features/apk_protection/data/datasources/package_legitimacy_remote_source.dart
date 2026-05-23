import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/api_config.dart';
import '../../../../core/services/auth_service.dart';
import '../models/legitimacy_verdict.dart';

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
  static ServerVerdict fromMap(Map<String, dynamic> map) {
    return ServerVerdict(
      verdict: _parseVerdict(map['verdict']),
      publisher: map['publisher'] as String?,
      playUrl: map['play_url'] as String?,
      installCountBand: map['install_count_band'] as String?,
      lastCheckedAt: _parseDate(map['last_checked_at']),
      signals: (map['signals'] as Map?)?.cast<String, dynamic>(),
    );
  }

  static LegitimacyVerdict _parseVerdict(Object? raw) {
    if (raw is! String) return LegitimacyVerdict.unverified;
    switch (raw.toLowerCase()) {
      case 'trusted':
        return LegitimacyVerdict.trusted;
      case 'flagged':
        return LegitimacyVerdict.flagged;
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
