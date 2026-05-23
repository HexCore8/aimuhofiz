/// Central API configuration.
class ApiConfig {
  static const String baseUrl = 'http://38.210.227.189:8080';
  static const String wsUrl = 'ws://38.210.227.189:8080';
  static const String apiKey = 'muhofiz-demo-key-2024';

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
