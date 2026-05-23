import 'package:drift/native.dart';
import 'package:firib_lock/core/services/apk_protection_service.dart';
import 'package:firib_lock/core/services/installed_apps_service.dart';
import 'package:firib_lock/core/services/notification_listener_bridge.dart';
import 'package:firib_lock/core/services/package_legitimacy_service.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/apk_local_data_source.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/apk_notification_classifier.dart';
import 'package:firib_lock/features/apk_protection/data/models/installed_app_info.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockInstalledAppsService extends Mock implements InstalledAppsService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApkProtectionDatabase db;
  late _MockInstalledAppsService installed;
  late PackageLegitimacyService legitimacy;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = ApkProtectionDatabase.forTesting(NativeDatabase.memory());
    installed = _MockInstalledAppsService();
    when(() => installed.listInstalledApps()).thenAnswer(
      (_) async => [
        InstalledAppInfo.fromMap({
          'packageName': 'com.whatsapp',
          'appLabel': 'WhatsApp',
          'isSystemApp': false,
        }),
      ],
    );
    when(() => installed.isAlternativeStore(any()))
        .thenAnswer((_) async => false);
    legitimacy = PackageLegitimacyService(
      db: db,
      installedAppsService: installed,
    );
  });

  tearDown(() async {
    await db.close();
    await ApkProtectionService().dispose();
  });

  test('getLastScanAt is null before any scan completes', () async {
    final svc = ApkProtectionService();
    svc.configureForTesting(
      installedAppsService: installed,
      legitimacyService: legitimacy,
      db: db,
      bridge: NotificationListenerBridge(),
      classifier: const ApkNotificationClassifier(),
      contactsResolver: (_) async => false,
    );

    expect(await svc.getLastScanAt(), isNull);
  });

  test('scanInstalledApps persists the completion timestamp', () async {
    final svc = ApkProtectionService();
    svc.configureForTesting(
      installedAppsService: installed,
      legitimacyService: legitimacy,
      db: db,
      bridge: NotificationListenerBridge(),
      classifier: const ApkNotificationClassifier(),
      contactsResolver: (_) async => false,
    );

    final before = DateTime.now();
    await svc.scanInstalledApps();
    // Yield to give SharedPreferences write a chance to flush.
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final persisted = await svc.getLastScanAt();
    expect(persisted, isNotNull);
    expect(
      persisted!.isAfter(before.subtract(const Duration(seconds: 1))) &&
          persisted.isBefore(DateTime.now().add(const Duration(seconds: 1))),
      isTrue,
    );
  });

  test('lastScanAt survives a fresh service lookup', () async {
    final svc = ApkProtectionService();
    svc.configureForTesting(
      installedAppsService: installed,
      legitimacyService: legitimacy,
      db: db,
      bridge: NotificationListenerBridge(),
      classifier: const ApkNotificationClassifier(),
      contactsResolver: (_) async => false,
    );
    await svc.scanInstalledApps();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    // The service is a singleton, but the value lives in SharedPreferences
    // and would be visible to any caller after restart.
    final raw = (await SharedPreferences.getInstance())
        .getString('apk_protection_last_scan_at');
    expect(raw, isNotNull);
    expect(DateTime.parse(raw!).year, DateTime.now().year);
  });

  test('scan with empty installed list still persists timestamp', () async {
    when(() => installed.listInstalledApps()).thenAnswer((_) async => []);

    final svc = ApkProtectionService();
    svc.configureForTesting(
      installedAppsService: installed,
      legitimacyService: legitimacy,
      db: db,
      bridge: NotificationListenerBridge(),
      classifier: const ApkNotificationClassifier(),
      contactsResolver: (_) async => false,
    );
    final result = await svc.scanInstalledApps();
    expect(result.totalScanned, 0);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    // Even an empty scan counts as a "successful" pass.
    expect(await svc.getLastScanAt(), isNotNull);
  });

  // Verifies the verdict written matches the expected enum so the audit
  // page's counters reflect the actual results.
  test('Trusted result is preserved end-to-end', () async {
    final svc = ApkProtectionService();
    svc.configureForTesting(
      installedAppsService: installed,
      legitimacyService: legitimacy,
      db: db,
      bridge: NotificationListenerBridge(),
      classifier: const ApkNotificationClassifier(),
      contactsResolver: (_) async => false,
    );
    final result = await svc.scanInstalledApps();
    expect(result.trusted, hasLength(1));
    expect(result.trusted.single.verdict, LegitimacyVerdict.trusted);
  });
}
