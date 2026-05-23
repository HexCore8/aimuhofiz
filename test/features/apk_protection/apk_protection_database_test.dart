import 'package:drift/native.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/apk_local_data_source.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ApkProtectionDatabase db;

  setUp(() {
    db = ApkProtectionDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('upsertVerdict and getCachedVerdict roundtrip', () async {
    await db.upsertVerdict(
      packageId: 'com.example.app',
      verdict: LegitimacyVerdict.trusted,
      publisher: 'Example LLC',
      playUrl: 'https://example.com',
      ttl: const Duration(days: 14),
    );

    final cached = await db.getCachedVerdict('com.example.app');
    expect(cached, isNotNull);
    expect(cached!.packageId, 'com.example.app');
    expect(cached.verdict, LegitimacyVerdict.trusted.storageKey);
    expect(cached.publisher, 'Example LLC');
    expect(cached.ttlUntil.isAfter(DateTime.now()), isTrue);
  });

  test('upsertVerdict updates existing record on conflict', () async {
    await db.upsertVerdict(
      packageId: 'com.x.y',
      verdict: LegitimacyVerdict.unverified,
      ttl: const Duration(days: 1),
    );
    await db.upsertVerdict(
      packageId: 'com.x.y',
      verdict: LegitimacyVerdict.trusted,
      publisher: 'Upgraded',
      ttl: const Duration(days: 14),
    );

    final cached = await db.getCachedVerdict('com.x.y');
    expect(cached!.verdict, LegitimacyVerdict.trusted.storageKey);
    expect(cached.publisher, 'Upgraded');
  });

  test('deleteExpired removes only entries past TTL', () async {
    // Drift stores DateTime at second precision by default, so use seconds for
    // the TTL gap to avoid same-second collisions.
    final past = DateTime.now().subtract(const Duration(minutes: 5));
    final future = DateTime.now();

    await db.upsertVerdict(
      packageId: 'com.expired.app',
      verdict: LegitimacyVerdict.trusted,
      now: past,
      ttl: const Duration(minutes: 1),
    );
    await db.upsertVerdict(
      packageId: 'com.fresh.app',
      verdict: LegitimacyVerdict.trusted,
      now: future,
      ttl: const Duration(days: 14),
    );

    final deleted = await db.deleteExpired();
    expect(deleted, 1);
    expect(await db.getCachedVerdict('com.expired.app'), isNull);
    expect(await db.getCachedVerdict('com.fresh.app'), isNotNull);
  });

  test('getCachedVerdicts batch lookup returns matching subset', () async {
    await db.upsertVerdict(
      packageId: 'a',
      verdict: LegitimacyVerdict.trusted,
      ttl: const Duration(days: 1),
    );
    await db.upsertVerdict(
      packageId: 'b',
      verdict: LegitimacyVerdict.unverified,
      ttl: const Duration(days: 1),
    );
    final results = await db.getCachedVerdicts(['a', 'b', 'c']);
    expect(results, hasLength(2));
    final ids = results.map((r) => r.packageId).toSet();
    expect(ids, containsAll(['a', 'b']));
  });

  test('clearAll wipes the table', () async {
    await db.upsertVerdict(
      packageId: 'a',
      verdict: LegitimacyVerdict.trusted,
      ttl: const Duration(days: 1),
    );
    await db.clearAll();
    expect(await db.getCachedVerdict('a'), isNull);
  });
}
