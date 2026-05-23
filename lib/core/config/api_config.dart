/// Central API configuration.
///
/// Endpoint and credentials are read from `--dart-define` at build time so
/// CI / release builds can inject production values without source changes.
/// The dev defaults baked into the binary keep local builds working without
/// extra flags.
///
/// Example:
///   flutter build apk --dart-define=MUHOFIZ_BASE_URL=https://api.example.com \
///                     --dart-define=MUHOFIZ_WS_URL=wss://api.example.com \
///                     --dart-define=MUHOFIZ_API_KEY=...
class ApiConfig {
  static const String baseUrl = String.fromEnvironment(
    'MUHOFIZ_BASE_URL',
    defaultValue: 'http://38.210.227.189:8080',
  );

  static const String wsUrl = String.fromEnvironment(
    'MUHOFIZ_WS_URL',
    defaultValue: 'ws://38.210.227.189:8080',
  );

  static const String apiKey = String.fromEnvironment(
    'MUHOFIZ_API_KEY',
    defaultValue: 'muhofiz-demo-key-2024',
  );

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
