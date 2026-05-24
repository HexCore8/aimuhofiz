import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central API configuration.
///
/// Endpoint URLs are compile-time constants (overridable via `--dart-define`
/// for CI). The API key is a runtime value loaded from `.env` so it never
/// has to be hardcoded — set `MUHOFIZ_API_KEY` in `.env` (gitignored).
///
/// Call [ApiConfig.init] once at app startup BEFORE any network call.
///
/// Example for CI:
///   flutter build apk --dart-define=MUHOFIZ_BASE_URL=https://api.example.com \
///                     --dart-define=MUHOFIZ_WS_URL=wss://api.example.com \
///                     --dart-define=MUHOFIZ_API_KEY=...
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'MUHOFIZ_BASE_URL',
    defaultValue: 'http://64.225.110.100',
  );

  static const String wsUrl = String.fromEnvironment(
    'MUHOFIZ_WS_URL',
    defaultValue: 'ws://64.225.110.100',
  );

  /// Resolved API key. Empty string until [init] has run; downstream calls
  /// that hit the server with an empty key will fail with 401, which is the
  /// expected loud signal that init was skipped.
  static String _apiKey = const String.fromEnvironment('MUHOFIZ_API_KEY');
  static String get apiKey => _apiKey;

  /// Load secrets from `.env`. Idempotent — safe to call from every Flutter
  /// entry point (`main`, `apkWarningMain`, etc.). Order of precedence:
  ///
  /// 1. `--dart-define=MUHOFIZ_API_KEY=...` (CI / release pipeline)
  /// 2. `.env` file shipped with the build
  /// 3. Empty string (caller sees a 401 from the server)
  static Future<void> init() async {
    // Respect a compile-time override if present.
    const compileTimeKey =
        String.fromEnvironment('MUHOFIZ_API_KEY', defaultValue: '');
    if (compileTimeKey.isNotEmpty) {
      _apiKey = compileTimeKey;
      return;
    }

    try {
      if (!dotenv.isInitialized) {
        await dotenv.load(fileName: '.env');
      }
      final fromEnv = dotenv.env['MUHOFIZ_API_KEY'];
      if (fromEnv != null && fromEnv.isNotEmpty) {
        _apiKey = fromEnv.replaceAll('"', '').replaceAll("'", '').trim();
      }
    } catch (e) {
      debugPrint('ApiConfig.init: could not load .env: $e');
    }
  }

  // --- Endpoints ---
  /// Batch legitimacy lookup for installed Android package ids.
  ///
  /// Request: `POST {baseUrl}{packagesLegitimacyPath}` with body
  /// `{"package_ids": ["com.x.y", ...]}` and `Authorization: Bearer <token>`.
  /// Response: `{"verdicts": {"com.x.y": {verdict, publisher, play_url, ...}}}`.
  static const String packagesLegitimacyPath = '/api/v1/packages/legitimacy';

  /// Hard upper limit on per-request batch size (server-enforced).
  static const int packagesLegitimacyMaxBatch = 200;

  /// Timeout for the legitimacy HTTP call. Kept conservative because the
  /// server may be scraping Play Store on cache miss.
  static const Duration packagesLegitimacyTimeout = Duration(seconds: 10);
}
