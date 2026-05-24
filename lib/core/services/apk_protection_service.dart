import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/apk_protection/data/datasources/apk_local_data_source.dart';
import '../../features/apk_protection/data/datasources/apk_notification_classifier.dart';
import '../../features/apk_protection/data/models/apk_notification_event.dart';
import '../../features/apk_protection/data/models/legitimacy_verdict.dart';
import '../../features/apk_protection/domain/entities/installed_app.dart';
import 'installed_apps_service.dart';
import 'notification_listener_bridge.dart';
import 'package_legitimacy_service.dart';

/// Aggregated outcome of an installed-app audit.
@immutable
class ApkAuditResult {
  final List<InstalledApp> trusted;
  final List<InstalledApp> unverified;
  final List<InstalledApp> flagged;
  final int totalScanned;
  final DateTime scannedAt;

  const ApkAuditResult({
    required this.trusted,
    required this.unverified,
    required this.flagged,
    required this.totalScanned,
    required this.scannedAt,
  });

  bool get hasConcerns => unverified.isNotEmpty || flagged.isNotEmpty;

  ApkAuditResult.empty()
      : trusted = const [],
        unverified = const [],
        flagged = const [],
        totalScanned = 0,
        scannedAt = DateTime.now();
}

/// Severity for an APK warning surfaced by Capability A.
enum ApkWarningSeverity {
  /// Sender is not in the user's contacts. Loudest warning.
  high,

  /// Sender IS in contacts but the file is still an APK. Compromised accounts
  /// are common — we warn, just more gently.
  medium,

  /// Heuristic match but low confidence. Reserved; not emitted by Phase 3.
  low;

  String get storageKey => name;

  static ApkWarningSeverity fromStorageKey(String value) {
    return ApkWarningSeverity.values.firstWhere(
      (v) => v.name == value,
      orElse: () => ApkWarningSeverity.medium,
    );
  }
}

/// Snapshot of a classified APK notification.
@immutable
class ApkWarning {
  final int? id;
  final String sourcePackage;
  final String? senderDisplayName;
  final String? detectedFilename;
  final ApkWarningSeverity severity;
  final bool senderInContacts;
  final DateTime timestamp;

  const ApkWarning({
    this.id,
    required this.sourcePackage,
    this.senderDisplayName,
    this.detectedFilename,
    required this.severity,
    required this.senderInContacts,
    required this.timestamp,
  });

  static ApkWarning fromData(ApkWarningData data) {
    return ApkWarning(
      id: data.id,
      sourcePackage: data.sourcePackage,
      senderDisplayName: data.senderDisplayName,
      detectedFilename: data.detectedFilename,
      severity: ApkWarningSeverity.fromStorageKey(data.severity),
      senderInContacts: data.senderInContacts,
      timestamp: data.timestamp,
    );
  }
}

/// Lookup function for "does this sender display name match a saved contact?"
/// Pluggable so tests can stub it and so we don't add `flutter_contacts` as a
/// hard dependency of this orchestrator.
typedef ContactsResolver = Future<bool> Function(String displayName);

/// Callback when a new classified APK-receipt warning is emitted.
typedef ApkWarningCallback = void Function(ApkWarning warning);

/// Orchestrator for the APK protection feature.
///
/// - Capability B: [scanInstalledApps] (Phase 1+2).
/// - Capability A1–A3: notification subscription, classification, dedup,
///   persistence, and emission via [onApkWarning].
class ApkProtectionService {
  static final ApkProtectionService _instance = ApkProtectionService._internal();
  factory ApkProtectionService() => _instance;
  ApkProtectionService._internal();

  static const Duration _dedupTtl = Duration(seconds: 60);
  static const String _lastScanAtKey = 'apk_protection_last_scan_at';

  InstalledAppsService _installedAppsService = InstalledAppsService();
  PackageLegitimacyService? _legitimacyService;
  ApkProtectionDatabase? _db;
  NotificationListenerBridge _bridge = NotificationListenerBridge();
  ApkNotificationClassifier _classifier = const ApkNotificationClassifier();
  ContactsResolver? _contactsResolver;

  StreamSubscription<ApkNotificationEvent>? _eventSubscription;
  final Map<String, DateTime> _dedupCache = {};
  bool _isScanning = false;
  bool _initialized = false;

  /// Callback consumed by the bloc layer. Set in injection_container.dart.
  ApkWarningCallback? onApkWarning;

  /// Provide overrides for tests. Must be called before [initialize].
  @visibleForTesting
  void configureForTesting({
    InstalledAppsService? installedAppsService,
    PackageLegitimacyService? legitimacyService,
    ApkProtectionDatabase? db,
    NotificationListenerBridge? bridge,
    ApkNotificationClassifier? classifier,
    ContactsResolver? contactsResolver,
  }) {
    if (installedAppsService != null) _installedAppsService = installedAppsService;
    if (legitimacyService != null) _legitimacyService = legitimacyService;
    if (db != null) _db = db;
    if (bridge != null) _bridge = bridge;
    if (classifier != null) _classifier = classifier;
    if (contactsResolver != null) _contactsResolver = contactsResolver;
  }

  /// Inject the legitimacy service. Called by the DI container during init.
  void attachLegitimacyService(PackageLegitimacyService service) {
    _legitimacyService = service;
  }

  /// Inject the local database. Called by the DI container during init.
  void attachDatabase(ApkProtectionDatabase db) {
    _db = db;
  }

  /// Inject the contacts resolver. Optional — when missing, every sender is
  /// treated as "not in contacts" (i.e. high severity).
  void attachContactsResolver(ContactsResolver resolver) {
    _contactsResolver = resolver;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    if (_legitimacyService == null) {
      debugPrint(
        'ApkProtectionService: WARNING — legitimacyService not attached; '
        'audit will be skipped until injection is complete.',
      );
    } else {
      unawaited(_legitimacyService!.retryPendingLookups());
    }

    _eventSubscription = _bridge.events.listen(
      _onNotificationEvent,
      onError: (e) => debugPrint('ApkProtectionService: bridge error: $e'),
    );

    _initialized = true;
    debugPrint('ApkProtectionService: initialized');
  }

  /// Scan installed apps and return categorized results.
  Future<ApkAuditResult> scanInstalledApps() async {
    if (_legitimacyService == null) {
      debugPrint('ApkProtectionService: legitimacy service missing — empty result');
      return ApkAuditResult.empty();
    }
    if (_isScanning) {
      debugPrint('ApkProtectionService: scan already in progress; skipping');
      return ApkAuditResult.empty();
    }
    _isScanning = true;
    try {
      final apps = await _installedAppsService.listInstalledApps();
      debugPrint('ApkProtectionService: scanning ${apps.length} packages');

      // Resolve all packages in a single batched call. The legitimacy
      // service coalesces server lookups internally, so this collapses
      // up to N round-trips into one chunked POST instead of issuing N
      // serial HTTP requests (which on a 200-app device with cache misses
      // could take minutes).
      final results = await _legitimacyService!.resolveBatch(apps);

      final trusted = <InstalledApp>[];
      final unverified = <InstalledApp>[];
      final flagged = <InstalledApp>[];

      for (var i = 0; i < apps.length; i++) {
        final info = apps[i];
        final result = results[i];
        final entity = info.toDomain(
          verdict: result.verdict,
          publisher: result.publisher,
          playStoreUrl: result.playStoreUrl,
          scanSignalsJson: result.scanSignalsJson,
        );
        switch (result.verdict) {
          case LegitimacyVerdict.trusted:
            trusted.add(entity);
            break;
          case LegitimacyVerdict.unverified:
            unverified.add(entity);
            break;
          case LegitimacyVerdict.flagged:
            flagged.add(entity);
            break;
          case LegitimacyVerdict.selfApp:
          case LegitimacyVerdict.systemApp:
            break;
        }
      }

      debugPrint(
        'ApkProtectionService: scan complete — '
        'trusted=${trusted.length}, unverified=${unverified.length}, '
        'flagged=${flagged.length}',
      );

      final scannedAt = DateTime.now();
      unawaited(_persistLastScanAt(scannedAt));
      return ApkAuditResult(
        trusted: trusted,
        unverified: unverified,
        flagged: flagged,
        totalScanned: apps.length,
        scannedAt: scannedAt,
      );
    } finally {
      _isScanning = false;
    }
  }

  /// Timestamp of the most recent completed scan. Survives app restarts.
  Future<DateTime?> getLastScanAt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_lastScanAtKey);
      if (raw == null) return null;
      return DateTime.tryParse(raw);
    } catch (e) {
      debugPrint('ApkProtectionService.getLastScanAt: $e');
      return null;
    }
  }

  Future<void> _persistLastScanAt(DateTime when) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastScanAtKey, when.toIso8601String());
    } catch (e) {
      debugPrint('ApkProtectionService._persistLastScanAt: $e');
    }
  }

  /// Mark a package as user-trusted (Phase 7 allowlist). Subsequent audits
  /// will surface it as trusted. Throws [StateError] if the legitimacy
  /// service is not attached (DI not complete).
  Future<void> markUserTrusted(String packageId) async {
    final svc = _legitimacyService;
    if (svc == null) {
      throw StateError('legitimacy service not attached');
    }
    await svc.markUserTrusted(packageId);
  }

  /// Return all user-marked-trusted packages, newest first.
  Future<List<UserTrustedEntry>> listUserTrusted() async {
    final svc = _legitimacyService;
    if (svc == null) return const [];
    return svc.listUserTrusted();
  }

  /// Revoke a previous user-trusted mark for [packageId].
  Future<void> revokeUserTrusted(String packageId) async {
    final svc = _legitimacyService;
    if (svc == null) return;
    await svc.revokeUserTrusted(packageId);
  }

  /// Return the most recent APK warnings (newest first). Persisted by the
  /// notification handler.
  Future<List<ApkWarning>> getRecentApkWarnings({int limit = 100}) async {
    final db = _db;
    if (db == null) return const [];
    try {
      final rows = await db.getRecentApkWarnings(limit: limit);
      return rows.map(ApkWarning.fromData).toList(growable: false);
    } catch (e) {
      debugPrint('ApkProtectionService.getRecentApkWarnings: $e');
      return const [];
    }
  }

  Future<void> _onNotificationEvent(ApkNotificationEvent event) async {
    final classification = _classifier.classify(event);
    if (!classification.isApk) return;

    final senderName = event.senderDisplayName;
    final filename = classification.detectedFilename;
    final dedupKey =
        '${event.sourcePackage}|${senderName ?? "?"}|${filename ?? "?"}';
    if (_isDedup(dedupKey)) {
      debugPrint('ApkProtectionService: skipping duplicate event ($dedupKey)');
      return;
    }

    final inContacts = await _resolveSenderInContacts(senderName);
    final severity =
        inContacts ? ApkWarningSeverity.medium : ApkWarningSeverity.high;

    int? insertedId;
    final db = _db;
    if (db != null) {
      try {
        insertedId = await db.insertApkWarning(
          sourcePackage: event.sourcePackage,
          senderDisplayName: senderName,
          detectedFilename: filename,
          severity: severity.storageKey,
          senderInContacts: inContacts,
          timestamp: event.postTime,
        );
      } catch (e) {
        debugPrint('ApkProtectionService: persist failed: $e');
      }
    }

    final warning = ApkWarning(
      id: insertedId,
      sourcePackage: event.sourcePackage,
      senderDisplayName: senderName,
      detectedFilename: filename,
      severity: severity,
      senderInContacts: inContacts,
      timestamp: event.postTime,
    );
    debugPrint(
      'ApkProtectionService: emitting warning ${severity.name} '
      'from ${event.sourcePackage} filename=$filename',
    );
    try {
      onApkWarning?.call(warning);
    } catch (e) {
      debugPrint('ApkProtectionService: callback threw: $e');
    }
  }

  bool _isDedup(String key) {
    final now = DateTime.now();
    _dedupCache.removeWhere((_, t) => now.difference(t) > _dedupTtl);
    if (_dedupCache.containsKey(key)) return true;
    _dedupCache[key] = now;
    return false;
  }

  Future<bool> _resolveSenderInContacts(String? displayName) async {
    final resolver = _contactsResolver;
    if (resolver == null || displayName == null || displayName.trim().isEmpty) {
      return false;
    }
    try {
      return await resolver(displayName);
    } catch (e) {
      debugPrint('ApkProtectionService: contacts resolver failed: $e');
      return false;
    }
  }

  Future<void> dispose() async {
    await _eventSubscription?.cancel();
    _eventSubscription = null;
    _dedupCache.clear();
    onApkWarning = null;
    // Allow re-initialization (primarily for tests).
    _initialized = false;
  }

  bool get isScanning => _isScanning;
}
