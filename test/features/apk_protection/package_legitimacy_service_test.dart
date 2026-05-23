import 'dart:convert';

import 'package:drift/native.dart';
import 'package:firib_lock/core/services/installed_apps_service.dart';
import 'package:firib_lock/core/services/package_legitimacy_service.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/apk_local_data_source.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/package_legitimacy_remote_source.dart';
import 'package:firib_lock/features/apk_protection/data/models/installed_app_info.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockInstalledAppsService extends Mock implements InstalledAppsService {}

PackageLegitimacyRemoteSource _remote(
  Future<http.Response> Function(http.Request) handler,
) {
  return PackageLegitimacyRemoteSource(
    client: MockClient(handler),
    tokenProvider: () async => 'test-token',
  );
}

InstalledAppInfo _info(String pkg, {String? installer}) {
  return InstalledAppInfo.fromMap({
    'packageName': pkg,
    'appLabel': pkg.split('.').last,
    'installerPackage': installer,
    'isSystemApp': false,
  });
}

const _channel = MethodChannel('plugins.flutter.io/shared_preferences');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApkProtectionDatabase db;
  late _MockInstalledAppsService mockInstalled;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = ApkProtectionDatabase.forTesting(NativeDatabase.memory());
    mockInstalled = _MockInstalledAppsService();
    when(() => mockInstalled.isAlternativeStore(any()))
        .thenAnswer((_) async => false);
  });

  tearDown(() async {
    await db.close();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_channel, null);
  });

  group('Phase 1 behavior preserved when remoteSource is null', () {
    late PackageLegitimacyService service;

    setUp(() {
      service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        // remoteSource intentionally null
      );
    });

    test('trusted stub package returns trusted with publisher', () async {
      final result = await service.resolve(_info('com.whatsapp'));
      expect(result.verdict, LegitimacyVerdict.trusted);
      expect(result.publisher, contains('WhatsApp'));
    });

    test('non-stub package with no remote source -> unverified (fallback)',
        () async {
      final result = await service.resolve(_info('com.random.mysteriouspkg'));
      expect(result.verdict, LegitimacyVerdict.unverified);
    });

    test('alternative store -> trusted', () async {
      when(() => mockInstalled.isAlternativeStore('org.fdroid.fdroid'))
          .thenAnswer((_) async => true);
      final result = await service.resolve(
        _info('org.example.fdroidapp', installer: 'org.fdroid.fdroid'),
      );
      expect(result.verdict, LegitimacyVerdict.trusted);
      expect(result.publisher, 'F-Droid');
    });

    test('cache hit on second lookup', () async {
      await service.resolve(_info('com.cache.x'));
      reset(mockInstalled);
      when(() => mockInstalled.isAlternativeStore(any()))
          .thenAnswer((_) async => false);

      final second = await service.resolve(_info('com.cache.x'));
      expect(second.fromCache, isTrue);
      verifyNever(() => mockInstalled.isAlternativeStore(any()));
    });

    test('invalidateCache wipes all entries', () async {
      await service.resolve(_info('com.whatsapp'));
      await service.invalidateCache();
      expect(await db.getCachedVerdict('com.whatsapp'), isNull);
    });
  });

  group('Phase 2 server-backed resolution', () {
    test('trusted server verdict caches with 14d TTL', () async {
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote((_) async {
          return http.Response(
            jsonEncode({
              'verdicts': {
                'com.example.unknown': {
                  'verdict': 'trusted',
                  'publisher': 'Example LLC',
                  'play_url': 'https://play.google.com/store/apps/details?id=com.example.unknown',
                  'install_count_band': '500K-1M',
                  'signals': {'in_play_store': true},
                },
              },
            }),
            200,
          );
        }),
      );

      final result = await service.resolve(_info('com.example.unknown'));
      expect(result.verdict, LegitimacyVerdict.trusted);
      expect(result.publisher, 'Example LLC');
      expect(result.playStoreUrl, contains('com.example.unknown'));

      final cached = await db.getCachedVerdict('com.example.unknown');
      expect(cached, isNotNull);
      expect(cached!.installCountBand, '500K-1M');
      // 14d TTL ≈ at least 13 days from now.
      expect(
        cached.ttlUntil.difference(DateTime.now()).inDays,
        greaterThanOrEqualTo(13),
      );
    });

    test('server omits a package -> caches as unverified', () async {
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote(
          (_) async => http.Response(jsonEncode({'verdicts': {}}), 200),
        ),
      );

      final result = await service.resolve(_info('com.ghost.app'));
      expect(result.verdict, LegitimacyVerdict.unverified);
      final cached = await db.getCachedVerdict('com.ghost.app');
      expect(cached, isNotNull);
    });

    test('500 error -> unverified with short TTL + enqueue for retry', () async {
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote((_) async => http.Response('err', 500)),
      );

      final result = await service.resolve(_info('com.network.fail'));
      expect(result.verdict, LegitimacyVerdict.unverified);

      final cached = await db.getCachedVerdict('com.network.fail');
      expect(cached, isNotNull);
      // networkErrorTtl is 1 hour — way less than the 24h unverified TTL.
      expect(
        cached!.ttlUntil.difference(DateTime.now()).inMinutes,
        lessThanOrEqualTo(70),
      );

      // The package should have been enqueued for retry.
      final prefs = await SharedPreferences.getInstance();
      final queue =
          prefs.getStringList('apk_protection_pending_lookups') ?? [];
      expect(queue, contains('com.network.fail'));
    });

    test('batched call: stub + alt-store hit local; unknowns hit server once',
        () async {
      var serverCalls = 0;
      List<String>? requestedIds;
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote((req) async {
          serverCalls++;
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          requestedIds = (body['package_ids'] as List).cast<String>();
          return http.Response(
            jsonEncode({
              'verdicts': {
                'com.unknown.one': {'verdict': 'trusted', 'publisher': 'X'},
                'com.unknown.two': {'verdict': 'unverified'},
              },
            }),
            200,
          );
        }),
      );
      when(() => mockInstalled.isAlternativeStore('org.fdroid.fdroid'))
          .thenAnswer((_) async => true);

      final results = await service.resolveBatch([
        _info('com.whatsapp'),                                        // stub
        _info('org.example.fdroidapp', installer: 'org.fdroid.fdroid'), // alt
        _info('com.unknown.one'),                                     // server
        _info('com.unknown.two'),                                     // server
      ]);

      expect(serverCalls, 1);
      expect(requestedIds, ['com.unknown.one', 'com.unknown.two']);
      expect(results, hasLength(4));
      expect(results[0].verdict, LegitimacyVerdict.trusted); // whatsapp
      expect(results[1].verdict, LegitimacyVerdict.trusted); // f-droid
      expect(results[2].verdict, LegitimacyVerdict.trusted); // server-trusted
      expect(results[3].verdict, LegitimacyVerdict.unverified);
    });

    test('cache hit avoids server call entirely', () async {
      var serverCalls = 0;
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote((_) async {
          serverCalls++;
          return http.Response(
            jsonEncode({
              'verdicts': {
                'com.fresh.app': {'verdict': 'trusted', 'publisher': 'X'},
              },
            }),
            200,
          );
        }),
      );

      await service.resolve(_info('com.fresh.app'));
      expect(serverCalls, 1);

      await service.resolve(_info('com.fresh.app'));
      expect(serverCalls, 1, reason: 'second call should be served from cache');
    });
  });

  group('Retry queue', () {
    test('retryPendingLookups consumes the queue on successful lookup',
        () async {
      // Pre-seed the queue with a failed package.
      SharedPreferences.setMockInitialValues({
        'apk_protection_pending_lookups': ['com.previously.failed'],
      });
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote(
          (_) async => http.Response(
            jsonEncode({
              'verdicts': {
                'com.previously.failed': {
                  'verdict': 'trusted',
                  'publisher': 'Now Known',
                },
              },
            }),
            200,
          ),
        ),
      );

      await service.retryPendingLookups();

      final cached = await db.getCachedVerdict('com.previously.failed');
      expect(cached, isNotNull);
      expect(cached!.publisher, 'Now Known');

      final prefs = await SharedPreferences.getInstance();
      final queue =
          prefs.getStringList('apk_protection_pending_lookups') ?? [];
      expect(queue, isEmpty);
    });

    test('retryPendingLookups keeps unresolved entries in queue', () async {
      SharedPreferences.setMockInitialValues({
        'apk_protection_pending_lookups': ['com.a', 'com.b'],
      });
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        // Server only returns a verdict for com.a, omits com.b.
        remoteSource: _remote(
          (_) async => http.Response(
            jsonEncode({
              'verdicts': {
                'com.a': {'verdict': 'trusted', 'publisher': 'A'},
              },
            }),
            200,
          ),
        ),
      );

      await service.retryPendingLookups();

      final prefs = await SharedPreferences.getInstance();
      final queue =
          prefs.getStringList('apk_protection_pending_lookups') ?? [];
      expect(queue, ['com.b']);
    });

    test('retryPendingLookups silently skips when remote call fails', () async {
      SharedPreferences.setMockInitialValues({
        'apk_protection_pending_lookups': ['com.a'],
      });
      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote((_) async => http.Response('err', 500)),
      );

      await service.retryPendingLookups();

      // Queue is preserved untouched.
      final prefs = await SharedPreferences.getInstance();
      final queue =
          prefs.getStringList('apk_protection_pending_lookups') ?? [];
      expect(queue, ['com.a']);
    });

    test('enqueue is idempotent — duplicate package id is not re-added',
        () async {
      SharedPreferences.setMockInitialValues({});

      final service = PackageLegitimacyService(
        db: db,
        installedAppsService: mockInstalled,
        remoteSource: _remote((_) async => http.Response('err', 500)),
      );

      await service.resolve(_info('com.dup'));
      await service.resolve(_info('com.dup'));

      // The second call hits cache (negative TTL is 1h), so no re-enqueue.
      final prefs = await SharedPreferences.getInstance();
      final queue =
          prefs.getStringList('apk_protection_pending_lookups') ?? [];
      expect(queue, ['com.dup']);
    });
  });
}
