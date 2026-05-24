import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/api_config.dart';
import '../models/apk_hash_verdict.dart';

class ApkHashCheckException implements Exception {
  final String message;
  final int? statusCode;
  const ApkHashCheckException(this.message, {this.statusCode});

  @override
  String toString() =>
      'ApkHashCheckException(${statusCode ?? "-"}): $message';
}

/// HTTP client for `POST /api/v1/apk/check`.
///
/// Sends only a SHA-256 hex string; the APK bytes never leave the device.
/// Server forwards to VirusTotal and returns a `verdict`.
class ApkHashRemoteSource {
  static const String _path = '/api/v1/apk/check';

  /// `^[0-9a-f]{64}$` — what the server expects.
  static final RegExp _hexSha256 = RegExp(r'^[0-9a-fA-F]{64}$');

  final http.Client _client;
  final bool _ownsClient;
  final Duration timeout;

  ApkHashRemoteSource({
    http.Client? client,
    this.timeout = const Duration(seconds: 8),
  })  : _client = client ?? http.Client(),
        _ownsClient = client == null;

  /// Query the server for a verdict on this APK hash.
  ///
  /// Throws [ApkHashCheckException] on any failure (invalid input, timeout,
  /// non-2xx, malformed JSON). Caller is expected to fall back to the
  /// existing UI when this throws.
  Future<ApkHashVerdict> check(String sha256Hex) async {
    final normalised = sha256Hex.trim().toLowerCase();
    if (!_hexSha256.hasMatch(normalised)) {
      throw const ApkHashCheckException('Invalid SHA-256 hex');
    }

    final url = Uri.parse('${ApiConfig.baseUrl}$_path');
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      'X-API-Key': ApiConfig.apiKey,
    };
    final body = jsonEncode({'sha256': normalised});

    final http.Response response;
    try {
      response = await _client
          .post(url, headers: headers, body: body)
          .timeout(timeout);
    } on TimeoutException catch (e) {
      throw ApkHashCheckException('Timeout: $e');
    } catch (e) {
      throw ApkHashCheckException('Network error: $e');
    }

    if (response.statusCode != 200) {
      throw ApkHashCheckException(
        'Server returned ${response.statusCode}',
        statusCode: response.statusCode,
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (e) {
      throw ApkHashCheckException('Malformed JSON: $e');
    }

    try {
      return ApkHashVerdict.fromJson(decoded);
    } catch (e) {
      throw ApkHashCheckException('Malformed verdict payload: $e');
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

/// Lightweight in-memory cache keyed by SHA-256. Same hash always yields the
/// same verdict, so we never need to re-hit the network within a session.
///
/// Survives only for the lifetime of the host Activity (which is per-install
/// for the interceptor). Persistent cache would be over-engineering — APK
/// installs are rare events.
class ApkHashCheckCache {
  final Map<String, ApkHashVerdict> _byHash = <String, ApkHashVerdict>{};

  ApkHashVerdict? get(String sha256Hex) =>
      _byHash[sha256Hex.trim().toLowerCase()];

  void put(String sha256Hex, ApkHashVerdict verdict) {
    _byHash[sha256Hex.trim().toLowerCase()] = verdict;
  }

  @visibleForTesting
  void clear() => _byHash.clear();
}
