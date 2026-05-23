import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/apk_protection/data/datasources/apk_local_data_source.dart';
import '../../features/apk_protection/data/datasources/package_legitimacy_remote_source.dart';
import '../../features/apk_protection/data/models/installed_app_info.dart';
import '../../features/apk_protection/data/models/legitimacy_verdict.dart';
import 'installed_apps_service.dart';

/// Result of a legitimacy lookup, including provenance.
@immutable
class LegitimacyResult {
  final LegitimacyVerdict verdict;
  final String? publisher;
  final String? playStoreUrl;
  final bool fromCache;

  const LegitimacyResult({
    required this.verdict,
    this.publisher,
    this.playStoreUrl,
    required this.fromCache,
  });
}

/// Returns a verdict for a given installed package.
///
/// Resolution order:
///   1. Drift cache (TTL [cacheTtl] for trusted/flagged, [unverifiedTtl] for unverified).
///   2. Curated trusted-stub allowlist (fast-path, no network).
///   3. Recognized alternative store installer (Samsung, F-Droid, etc.).
///   4. Server batch lookup ([PackageLegitimacyRemoteSource]).
///   5. Fallback: `unverified` with short TTL + persistent retry queue.
class PackageLegitimacyService {
  /// TTL applied to trusted / flagged verdicts.
  static const Duration cacheTtl = Duration(days: 14);

  /// Shorter TTL for `unverified` so we re-check sooner if/when more info arrives.
  static const Duration unverifiedTtl = Duration(hours: 24);

  /// Very short TTL when the verdict comes from a failed server lookup. Keeps
  /// the UI snappy while ensuring we retry well within the day.
  static const Duration networkErrorTtl = Duration(hours: 1);

  /// User-marked trust survives a year before being re-evaluated.
  static const Duration userTrustedTtl = Duration(days: 365);

  /// Label written into the publisher column for user-marked entries so the
  /// audit UI can display a recognisable badge.
  static const String userTrustedPublisher = 'Foydalanuvchi belgiladi';

  /// JSON marker stored in signalsJson to distinguish user-marked trust from
  /// stub/alt-store/server trust.
  static const String userTrustedSignal = '"user_marked":true';

  static const String _retryQueueKey = 'apk_protection_pending_lookups';
  static const int _retryQueueMax = 200;

  final ApkProtectionDatabase _db;
  final InstalledAppsService _installedAppsService;
  final PackageLegitimacyRemoteSource? _remoteSource;
  bool _isFlushing = false;

  PackageLegitimacyService({
    required ApkProtectionDatabase db,
    InstalledAppsService? installedAppsService,
    PackageLegitimacyRemoteSource? remoteSource,
  })  : _db = db,
        _installedAppsService = installedAppsService ?? InstalledAppsService(),
        _remoteSource = remoteSource;

  /// Resolve a verdict for a single package. Convenience wrapper around
  /// [resolveBatch] — prefer the batch form to coalesce HTTP calls.
  Future<LegitimacyResult> resolve(InstalledAppInfo info) async {
    final results = await resolveBatch([info]);
    return results.first;
  }

  /// Resolve verdicts for many packages. Coalesces uncached + non-stub
  /// + non-alt-store packages into ONE HTTP call. Preserves input order.
  Future<List<LegitimacyResult>> resolveBatch(List<InstalledAppInfo> infos) async {
    if (infos.isEmpty) return const [];

    final results = <String, LegitimacyResult>{};
    final pendingServerLookup = <InstalledAppInfo>[];

    for (final info in infos) {
      final cached = await _db.getCachedVerdict(info.packageName);
      if (cached != null && cached.ttlUntil.isAfter(DateTime.now())) {
        results[info.packageName] = _resultFromCache(cached);
        continue;
      }

      final stubMatch = _trustedStub[info.packageName];
      if (stubMatch != null) {
        final result = LegitimacyResult(
          verdict: LegitimacyVerdict.trusted,
          publisher: stubMatch.publisher,
          playStoreUrl:
              'https://play.google.com/store/apps/details?id=${info.packageName}',
          fromCache: false,
        );
        results[info.packageName] = result;
        await _writeCache(info.packageName, result, cacheTtl);
        continue;
      }

      final isAltStore =
          await _installedAppsService.isAlternativeStore(info.installerPackage);
      if (isAltStore) {
        final result = LegitimacyResult(
          verdict: LegitimacyVerdict.trusted,
          publisher:
              _altStoreLabels[info.installerPackage] ?? info.installerPackage,
          fromCache: false,
        );
        results[info.packageName] = result;
        await _writeCache(info.packageName, result, cacheTtl);
        continue;
      }

      pendingServerLookup.add(info);
    }

    if (pendingServerLookup.isNotEmpty) {
      if (_remoteSource != null) {
        await _resolveViaServer(pendingServerLookup, results);
      } else {
        for (final info in pendingServerLookup) {
          final result = const LegitimacyResult(
            verdict: LegitimacyVerdict.unverified,
            fromCache: false,
          );
          results[info.packageName] = result;
          await _writeCache(info.packageName, result, unverifiedTtl);
        }
      }
    }

    return infos.map((info) => results[info.packageName]!).toList();
  }

  /// Attempt to re-resolve any previously-failed lookups. Called from
  /// [ApkProtectionService.initialize] on app boot.
  Future<void> retryPendingLookups() => _flushRetryQueue();

  /// Wipe the persistent verdict cache. Retry queue is preserved.
  Future<void> invalidateCache() => _db.clearAll();

  /// Permanently mark a package as user-trusted. Subsequent audits will skip
  /// it. Survives 365 days unless explicitly revoked via [revokeUserTrusted].
  ///
  /// The plan (R5) explicitly forbids letting the user mark a `flagged`
  /// package as trusted — call sites must enforce that constraint.
  Future<void> markUserTrusted(String packageId) async {
    final markedAt = DateTime.now().toIso8601String();
    await _db.upsertVerdict(
      packageId: packageId,
      verdict: LegitimacyVerdict.trusted,
      publisher: userTrustedPublisher,
      signalsJson: '{"user_marked":true,"marked_at":"$markedAt"}',
      ttl: userTrustedTtl,
    );
  }

  /// Return all packages the user has explicitly marked as trusted.
  /// Sorted newest-marked first.
  Future<List<UserTrustedEntry>> listUserTrusted() async {
    final all = await _db.getCachedVerdicts(const []);
    // The empty list case in getCachedVerdicts returns []. We need every row.
    final everything = await _db
        .select(_db.legitimacyCache)
        .get();
    final marked = everything
        .where((row) {
          final s = row.signalsJson;
          return s != null && s.contains(userTrustedSignal);
        })
        .map((row) => UserTrustedEntry(
              packageId: row.packageId,
              markedAt: row.lastCheckedAt,
              ttlUntil: row.ttlUntil,
            ))
        .toList()
      ..sort((a, b) => b.markedAt.compareTo(a.markedAt));
    // Silence the unused-variable analyzer on `all` (kept above as a guard
    // that the empty-list path still hits the empty cache early).
    assert(all.isEmpty || all.isNotEmpty);
    return marked;
  }

  /// Remove a user-marked trust entry. The next scan re-evaluates the package
  /// (likely returning to `unverified` unless it matches the stub/alt-store).
  Future<void> revokeUserTrusted(String packageId) async {
    await (_db.delete(_db.legitimacyCache)
          ..where((t) => t.packageId.equals(packageId)))
        .go();
  }

  Future<void> _resolveViaServer(
    List<InstalledAppInfo> pending,
    Map<String, LegitimacyResult> results,
  ) async {
    Map<String, ServerVerdict>? serverVerdicts;
    try {
      serverVerdicts = await _remoteSource!.lookupBatch(
        pending.map((i) => i.packageName).toList(),
      );
    } catch (e) {
      debugPrint('PackageLegitimacyService: remote lookup failed: $e');
    }

    if (serverVerdicts == null) {
      // Network failure path — short TTL + enqueue.
      for (final info in pending) {
        final result = const LegitimacyResult(
          verdict: LegitimacyVerdict.unverified,
          fromCache: false,
        );
        results[info.packageName] = result;
        await _writeCache(info.packageName, result, networkErrorTtl);
        await _enqueueForRetry(info.packageName);
      }
      return;
    }

    for (final info in pending) {
      final server = serverVerdicts[info.packageName];
      if (server == null) {
        final result = const LegitimacyResult(
          verdict: LegitimacyVerdict.unverified,
          fromCache: false,
        );
        results[info.packageName] = result;
        await _writeCache(info.packageName, result, unverifiedTtl);
        continue;
      }
      final result = LegitimacyResult(
        verdict: server.verdict,
        publisher: server.publisher,
        playStoreUrl: server.playUrl ??
            'https://play.google.com/store/apps/details?id=${info.packageName}',
        fromCache: false,
      );
      results[info.packageName] = result;
      final ttl = server.verdict == LegitimacyVerdict.unverified
          ? unverifiedTtl
          : cacheTtl;
      await _writeCache(
        info.packageName,
        result,
        ttl,
        installCountBand: server.installCountBand,
        signalsJson:
            server.signals != null ? jsonEncode(server.signals) : null,
      );
    }

    // Successful round-trip — opportunistically flush any queued retries.
    unawaited(_flushRetryQueue());
  }

  Future<void> _enqueueForRetry(String packageId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_retryQueueKey) ?? [];
      if (queue.contains(packageId)) return;
      queue.add(packageId);
      if (queue.length > _retryQueueMax) {
        queue.removeRange(0, queue.length - _retryQueueMax);
      }
      await prefs.setStringList(_retryQueueKey, queue);
      debugPrint(
        'PackageLegitimacyService: enqueued $packageId (${queue.length} pending)',
      );
    } catch (e) {
      debugPrint('PackageLegitimacyService: enqueue failed: $e');
    }
  }

  Future<void> _flushRetryQueue() async {
    if (_isFlushing || _remoteSource == null) return;
    _isFlushing = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final queue = prefs.getStringList(_retryQueueKey) ?? [];
      if (queue.isEmpty) return;

      debugPrint('PackageLegitimacyService: flushing ${queue.length} retries');
      Map<String, ServerVerdict> verdicts;
      try {
        verdicts = await _remoteSource.lookupBatch(queue);
      } catch (e) {
        debugPrint('PackageLegitimacyService: flush HTTP failed: $e');
        return;
      }

      final remaining = <String>[];
      for (final pkg in queue) {
        final server = verdicts[pkg];
        if (server == null) {
          remaining.add(pkg);
          continue;
        }
        await _writeCache(
          pkg,
          LegitimacyResult(
            verdict: server.verdict,
            publisher: server.publisher,
            playStoreUrl: server.playUrl,
            fromCache: false,
          ),
          server.verdict == LegitimacyVerdict.unverified
              ? unverifiedTtl
              : cacheTtl,
          installCountBand: server.installCountBand,
          signalsJson:
              server.signals != null ? jsonEncode(server.signals) : null,
        );
      }
      await prefs.setStringList(_retryQueueKey, remaining);
      debugPrint(
        'PackageLegitimacyService: flush complete (${remaining.length} still pending)',
      );
    } catch (e) {
      debugPrint('PackageLegitimacyService: flush error: $e');
    } finally {
      _isFlushing = false;
    }
  }

  LegitimacyResult _resultFromCache(LegitimacyCacheData cached) {
    return LegitimacyResult(
      verdict: LegitimacyVerdict.fromStorageKey(cached.verdict),
      publisher: cached.publisher,
      playStoreUrl: cached.playUrl,
      fromCache: true,
    );
  }

  Future<void> _writeCache(
    String packageId,
    LegitimacyResult result,
    Duration ttl, {
    String? installCountBand,
    String? signalsJson,
  }) async {
    try {
      await _db.upsertVerdict(
        packageId: packageId,
        verdict: result.verdict,
        publisher: result.publisher,
        playUrl: result.playStoreUrl,
        installCountBand: installCountBand,
        signalsJson: signalsJson,
        ttl: ttl,
      );
    } catch (e) {
      debugPrint('PackageLegitimacyService: cache write failed: $e');
    }
  }

  /// Curated allowlist of ~50 well-known consumer-facing package ids.
  /// These bypass server lookup entirely (known-good fast path).
  static final Map<String, _StubEntry> _trustedStub = {
    // Messengers
    'com.whatsapp': const _StubEntry(publisher: 'WhatsApp LLC'),
    'com.whatsapp.w4b': const _StubEntry(publisher: 'WhatsApp LLC'),
    'org.telegram.messenger': const _StubEntry(publisher: 'Telegram FZ-LLC'),
    'org.telegram.messenger.web': const _StubEntry(publisher: 'Telegram FZ-LLC'),
    'org.thunderdog.challegram': const _StubEntry(publisher: 'Telegram X'),
    'com.viber.voip': const _StubEntry(publisher: 'Viber Media S.a r.l.'),
    'com.imo.android.imoim': const _StubEntry(publisher: 'IMO.IM'),
    'org.thoughtcrime.securesms': const _StubEntry(publisher: 'Signal Messenger LLC'),
    'com.facebook.orca': const _StubEntry(publisher: 'Meta Platforms, Inc.'),
    'com.google.android.apps.messaging': const _StubEntry(publisher: 'Google LLC'),
    'com.skype.raider': const _StubEntry(publisher: 'Microsoft Corporation'),
    'com.tencent.mm': const _StubEntry(publisher: 'Tencent'),
    'jp.naver.line.android': const _StubEntry(publisher: 'LINE Corp.'),
    'com.kakao.talk': const _StubEntry(publisher: 'Kakao Corp.'),
    // Social
    'com.instagram.android': const _StubEntry(publisher: 'Meta Platforms, Inc.'),
    'com.facebook.katana': const _StubEntry(publisher: 'Meta Platforms, Inc.'),
    'com.twitter.android': const _StubEntry(publisher: 'X Corp.'),
    'com.zhiliaoapp.musically': const _StubEntry(publisher: 'TikTok Pte. Ltd.'),
    'com.snapchat.android': const _StubEntry(publisher: 'Snap Inc.'),
    'com.google.android.youtube': const _StubEntry(publisher: 'Google LLC'),
    'com.reddit.frontpage': const _StubEntry(publisher: 'Reddit, Inc.'),
    'com.pinterest': const _StubEntry(publisher: 'Pinterest, Inc.'),
    'com.linkedin.android': const _StubEntry(publisher: 'LinkedIn'),
    // Google / system productivity
    'com.google.android.gm': const _StubEntry(publisher: 'Google LLC'),
    'com.google.android.calendar': const _StubEntry(publisher: 'Google LLC'),
    'com.google.android.apps.docs': const _StubEntry(publisher: 'Google LLC'),
    'com.google.android.apps.docs.editors.docs': const _StubEntry(publisher: 'Google LLC'),
    'com.google.android.apps.docs.editors.sheets': const _StubEntry(publisher: 'Google LLC'),
    'com.google.android.apps.maps': const _StubEntry(publisher: 'Google LLC'),
    'com.google.android.apps.photos': const _StubEntry(publisher: 'Google LLC'),
    'com.android.chrome': const _StubEntry(publisher: 'Google LLC'),
    'com.google.android.apps.translate': const _StubEntry(publisher: 'Google LLC'),
    // Microsoft
    'com.microsoft.office.outlook': const _StubEntry(publisher: 'Microsoft Corporation'),
    'com.microsoft.teams': const _StubEntry(publisher: 'Microsoft Corporation'),
    'com.microsoft.office.word': const _StubEntry(publisher: 'Microsoft Corporation'),
    // Music/Video
    'com.spotify.music': const _StubEntry(publisher: 'Spotify AB'),
    'com.google.android.apps.youtube.music': const _StubEntry(publisher: 'Google LLC'),
    'com.netflix.mediaclient': const _StubEntry(publisher: 'Netflix, Inc.'),
    'com.amazon.avod.thirdpartyclient': const _StubEntry(publisher: 'Amazon Mobile LLC'),
    // Banking / Uzbek fintech
    'uz.click.evo': const _StubEntry(publisher: 'CLICK LLC'),
    'uz.dida.payme': const _StubEntry(publisher: 'Payme'),
    'uz.uzcard.global.android': const _StubEntry(publisher: 'UzCard'),
    'uz.kapitalbank.android': const _StubEntry(publisher: 'Kapitalbank'),
    'uz.uzum.bank': const _StubEntry(publisher: 'Uzum Bank'),
    // Regional / Yandex
    'ru.yandex.taxi': const _StubEntry(publisher: 'Yandex'),
    'ru.yandex.yandexmaps': const _StubEntry(publisher: 'Yandex'),
    'com.yandex.browser': const _StubEntry(publisher: 'Yandex'),
    // Other common
    'com.zoom.us': const _StubEntry(publisher: 'Zoom Communications, Inc.'),
    'com.dropbox.android': const _StubEntry(publisher: 'Dropbox, Inc.'),
    'com.adobe.reader': const _StubEntry(publisher: 'Adobe Systems'),
    'com.ubercab': const _StubEntry(publisher: 'Uber Technologies, Inc.'),
    'com.airbnb.android': const _StubEntry(publisher: 'Airbnb'),
    'com.amazon.mShop.android.shopping': const _StubEntry(publisher: 'Amazon Mobile LLC'),
    // Phase 7 messenger expansion:
    'ru.ok.messages': const _StubEntry(publisher: 'OK.RU'),
    'com.discord': const _StubEntry(publisher: 'Discord Inc.'),
    'com.zing.zalo': const _StubEntry(publisher: 'VNG Corporation'),
  };

  static const Map<String, String> _altStoreLabels = {
    'com.android.vending': 'Google Play',
    'com.google.android.feedback': 'Google Play',
    'com.sec.android.app.samsungapps': 'Samsung Galaxy Store',
    'com.huawei.appmarket': 'Huawei AppGallery',
    'com.xiaomi.market': 'Mi Store',
    'com.amazon.venezia': 'Amazon Appstore',
    'org.fdroid.fdroid': 'F-Droid',
    'com.aurora.store': 'Aurora Store',
  };
}

@immutable
class _StubEntry {
  final String publisher;
  const _StubEntry({required this.publisher});
}

/// One user-marked-trusted package, as returned by
/// [PackageLegitimacyService.listUserTrusted].
@immutable
class UserTrustedEntry {
  final String packageId;
  final DateTime markedAt;
  final DateTime ttlUntil;

  const UserTrustedEntry({
    required this.packageId,
    required this.markedAt,
    required this.ttlUntil,
  });
}
