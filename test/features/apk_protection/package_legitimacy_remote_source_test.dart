import 'dart:async';
import 'dart:convert';

import 'package:firib_lock/core/config/api_config.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/package_legitimacy_remote_source.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

PackageLegitimacyRemoteSource _build(
  http.Client client, {
  String? token = 'test-token',
}) {
  return PackageLegitimacyRemoteSource(
    client: client,
    tokenProvider: () async => token,
  );
}

Map<String, Object?> _verdictsPayload(Map<String, Map<String, Object?>> raw) {
  return {'verdicts': raw};
}

void main() {
  group('PackageLegitimacyRemoteSource.lookupBatch', () {
    test('empty input returns empty map without hitting the network', () async {
      var callCount = 0;
      final client = MockClient((_) async {
        callCount++;
        return http.Response('{}', 200);
      });
      final source = _build(client);

      final result = await source.lookupBatch(const []);
      expect(result, isEmpty);
      expect(callCount, 0);
    });

    test('200 response parses verdicts correctly', () async {
      final client = MockClient((req) async {
        expect(
          req.url.toString(),
          '${ApiConfig.baseUrl}${ApiConfig.packagesLegitimacyPath}',
        );
        expect(req.headers['Content-Type'], 'application/json');
        expect(req.headers['Authorization'], 'Bearer test-token');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        expect(body['package_ids'], ['com.a', 'com.b']);

        return http.Response(
          jsonEncode(_verdictsPayload({
            'com.a': {
              'verdict': 'trusted',
              'publisher': 'A Corp',
              'play_url': 'https://play.google.com/store/apps/details?id=com.a',
              'install_count_band': '1M-5M',
              'last_checked_at': '2026-05-23T10:00:00Z',
              'signals': {'in_play_store': true},
            },
            'com.b': {'verdict': 'flagged', 'publisher': 'B'},
          })),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final source = _build(client);
      final result = await source.lookupBatch(['com.a', 'com.b']);

      expect(result, hasLength(2));
      expect(result['com.a']!.verdict, LegitimacyVerdict.trusted);
      expect(result['com.a']!.publisher, 'A Corp');
      expect(result['com.a']!.installCountBand, '1M-5M');
      expect(result['com.a']!.signals, isNotNull);
      expect(result['com.a']!.signals!['in_play_store'], isTrue);
      expect(result['com.b']!.verdict, LegitimacyVerdict.flagged);
    });

    test('omits Authorization header when no token available', () async {
      final client = MockClient((req) async {
        expect(req.headers.containsKey('Authorization'), isFalse);
        return http.Response(jsonEncode(_verdictsPayload({})), 200);
      });
      final source = _build(client, token: null);
      await source.lookupBatch(['com.x']);
    });

    test('500 response throws PackageLegitimacyRemoteException with statusCode',
        () async {
      final client = MockClient(
        (_) async => http.Response('boom', 500),
      );
      final source = _build(client);

      await expectLater(
        source.lookupBatch(['com.x']),
        throwsA(
          isA<PackageLegitimacyRemoteException>().having(
            (e) => e.statusCode,
            'statusCode',
            500,
          ),
        ),
      );
    });

    test('malformed JSON throws PackageLegitimacyRemoteException', () async {
      final client = MockClient(
        (_) async => http.Response('<<<not json>>>', 200),
      );
      final source = _build(client);
      await expectLater(
        source.lookupBatch(['com.x']),
        throwsA(isA<PackageLegitimacyRemoteException>()),
      );
    });

    test('missing "verdicts" key throws', () async {
      final client = MockClient(
        (_) async => http.Response('{"data": []}', 200),
      );
      final source = _build(client);
      await expectLater(
        source.lookupBatch(['com.x']),
        throwsA(isA<PackageLegitimacyRemoteException>()),
      );
    });

    test('timeout throws PackageLegitimacyRemoteException', () async {
      final client = MockClient((_) async {
        // Take longer than the configured timeout.
        await Future<void>.delayed(
          ApiConfig.packagesLegitimacyTimeout + const Duration(seconds: 1),
        );
        return http.Response('{}', 200);
      });
      final source = _build(client);
      await expectLater(
        source.lookupBatch(['com.x']),
        throwsA(isA<PackageLegitimacyRemoteException>()),
      );
    }, timeout: const Timeout(Duration(seconds: 30)));

    test('unknown verdict string collapses to unverified', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode(_verdictsPayload({
            'com.weird': {'verdict': 'banana-pancakes'},
          })),
          200,
        ),
      );
      final source = _build(client);
      final result = await source.lookupBatch(['com.weird']);
      expect(result['com.weird']!.verdict, LegitimacyVerdict.unverified);
    });

    test('chunks large batches into multiple requests', () async {
      var callCount = 0;
      var seenPackages = <String>{};
      final client = MockClient((req) async {
        callCount++;
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        final ids = (body['package_ids'] as List).cast<String>();
        seenPackages.addAll(ids);
        return http.Response(
          jsonEncode(_verdictsPayload({
            for (final id in ids) id: {'verdict': 'unverified'},
          })),
          200,
        );
      });
      final source = _build(client);

      final big = List.generate(
        ApiConfig.packagesLegitimacyMaxBatch + 5,
        (i) => 'com.batch.$i',
      );
      final result = await source.lookupBatch(big);

      expect(callCount, 2);
      expect(seenPackages, hasLength(big.length));
      expect(result, hasLength(big.length));
    });

    test('skips entries with malformed individual verdict shape but keeps others',
        () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'verdicts': {
              'com.ok': {'verdict': 'trusted'},
              'com.bad': 'not-a-map',
            },
          }),
          200,
        ),
      );
      final source = _build(client);
      final result = await source.lookupBatch(['com.ok', 'com.bad']);
      expect(result.containsKey('com.ok'), isTrue);
      expect(result.containsKey('com.bad'), isFalse);
    });
  });
}
