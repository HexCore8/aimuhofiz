import 'package:drift/native.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/apk_local_data_source.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late ApkProtectionDatabase db;

  setUp(() {
    db = ApkProtectionDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  test('insertApkWarning round-trips and orders newest first', () async {
    await db.insertApkWarning(
      sourcePackage: 'com.whatsapp',
      senderDisplayName: 'Akmal',
      detectedFilename: 'a.apk',
      severity: 'high',
      timestamp: DateTime(2026, 5, 22),
    );
    await db.insertApkWarning(
      sourcePackage: 'org.telegram.messenger',
      senderDisplayName: 'Bonu',
      detectedFilename: null,
      severity: 'medium',
      senderInContacts: true,
      timestamp: DateTime(2026, 5, 23),
    );

    final all = await db.getRecentApkWarnings();
    expect(all, hasLength(2));
    expect(all[0].senderDisplayName, 'Bonu');
    expect(all[0].severity, 'medium');
    expect(all[0].senderInContacts, isTrue);
    expect(all[1].senderDisplayName, 'Akmal');
    expect(all[1].detectedFilename, 'a.apk');
  });

  test('markApkWarningDismissed flips the flag', () async {
    final id = await db.insertApkWarning(
      sourcePackage: 'com.whatsapp',
      severity: 'high',
    );
    await db.markApkWarningDismissed(id);
    final all = await db.getRecentApkWarnings();
    expect(all.first.dismissed, isTrue);
  });

  test('deleteApkWarning removes a single row', () async {
    final id = await db.insertApkWarning(
      sourcePackage: 'com.whatsapp',
      severity: 'high',
    );
    await db.deleteApkWarning(id);
    expect(await db.getRecentApkWarnings(), isEmpty);
  });

  test('clearApkWarnings wipes the table', () async {
    await db.insertApkWarning(sourcePackage: 'com.x', severity: 'high');
    await db.insertApkWarning(sourcePackage: 'com.y', severity: 'medium');
    final removed = await db.clearApkWarnings();
    expect(removed, 2);
    expect(await db.getRecentApkWarnings(), isEmpty);
  });

  test('limit parameter is respected', () async {
    for (int i = 0; i < 5; i++) {
      await db.insertApkWarning(
        sourcePackage: 'com.x.$i',
        severity: 'high',
        timestamp: DateTime(2026, 1, i + 1),
      );
    }
    final limited = await db.getRecentApkWarnings(limit: 3);
    expect(limited, hasLength(3));
  });
}
