import 'package:drift/native.dart';
import 'package:firib_lock/core/services/apk_protection_service.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/apk_local_data_source.dart';
import 'package:firib_lock/features/apk_protection/data/datasources/apk_notification_classifier.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:firib_lock/features/apk_protection/domain/entities/installed_app.dart';
import 'package:firib_lock/features/apk_protection/presentation/bloc/apk_protection_bloc.dart';
import 'package:firib_lock/core/services/notification_listener_bridge.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockService extends Mock implements ApkProtectionService {}

InstalledApp _app(String pkg, LegitimacyVerdict verdict) {
  return InstalledApp(
    packageName: pkg,
    appLabel: pkg.split('.').last,
    isSystemApp: false,
    verdict: verdict,
  );
}

ApkWarning _warning({
  String pkg = 'com.whatsapp',
  String? sender = 'Anon',
  String? filename = 'app.apk',
  ApkWarningSeverity severity = ApkWarningSeverity.high,
  bool senderInContacts = false,
}) {
  return ApkWarning(
    id: 1,
    sourcePackage: pkg,
    senderDisplayName: sender,
    detectedFilename: filename,
    severity: severity,
    senderInContacts: senderInContacts,
    timestamp: DateTime(2026, 5, 23, 12),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ApkProtectionBloc Phase 3 transitions', () {
    test('ApkNotificationReceivedEvent transitions to ApkWarningActive',
        () async {
      final service = _MockService();
      when(() => service.scanInstalledApps()).thenAnswer(
        (_) async => ApkAuditResult(
          trusted: [_app('com.whatsapp', LegitimacyVerdict.trusted)],
          unverified: const [],
          flagged: const [],
          totalScanned: 1,
          scannedAt: DateTime.now(),
        ),
      );

      final bloc = ApkProtectionBloc(service: service);

      bloc.add(const ScanInstalledAppsEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state, isA<ApkProtectionAllClear>());

      bloc.add(ApkNotificationReceivedEvent(warning: _warning()));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state, isA<ApkWarningActive>());

      bloc.add(const ApkWarningDismissedEvent());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state, isA<ApkProtectionAllClear>(),
          reason: 'Dismissing the warning should restore the prior audit state');

      await bloc.close();
    });

    test('Dismissed warning restores Concerned state with modalDismissed=true',
        () async {
      final service = _MockService();
      when(() => service.scanInstalledApps()).thenAnswer(
        (_) async => ApkAuditResult(
          trusted: const [],
          unverified: [_app('com.x', LegitimacyVerdict.unverified)],
          flagged: const [],
          totalScanned: 1,
          scannedAt: DateTime.now(),
        ),
      );

      final bloc = ApkProtectionBloc(service: service);

      bloc.add(const ScanInstalledAppsEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      bloc.add(const DismissModalEvent());
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final beforeWarning = bloc.state as ApkProtectionConcerned;
      expect(beforeWarning.modalDismissed, isTrue);

      bloc.add(ApkNotificationReceivedEvent(warning: _warning()));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state, isA<ApkWarningActive>());

      bloc.add(const ApkWarningDismissedEvent());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      final restored = bloc.state as ApkProtectionConcerned;
      expect(restored.modalDismissed, isTrue, reason: 'Dismiss flag must be preserved');

      await bloc.close();
    });
  });

  group('ApkProtectionService notification path', () {
    late ApkProtectionDatabase db;

    setUp(() async {
      db = ApkProtectionDatabase.forTesting(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('uz.aisurface.firiblock/apk_notifications'),
        null,
      );
    });

    test('classified APK notification persists + invokes callback', () async {
      final svc = ApkProtectionService();
      svc.configureForTesting(
        db: db,
        bridge: NotificationListenerBridge(),
        classifier: const ApkNotificationClassifier(),
        contactsResolver: (_) async => false,
      );

      ApkWarning? captured;
      svc.onApkWarning = (w) => captured = w;
      await svc.initialize();

      // Feed an event through the bridge as if from native code.
      await NotificationListenerBridge().handleTestCall(MethodCall(
        'onNotification',
        {
          'sourcePackage': 'com.whatsapp',
          'title': 'Anon',
          'text': 'install fresh.apk',
          'postTime': DateTime.now().millisecondsSinceEpoch,
        },
      ));
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(captured, isNotNull);
      expect(captured!.severity, ApkWarningSeverity.high);
      expect(captured!.detectedFilename, 'fresh.apk');
      expect(captured!.senderInContacts, isFalse);

      final stored = await db.getRecentApkWarnings();
      expect(stored, hasLength(1));
      expect(stored.first.detectedFilename, 'fresh.apk');
      expect(stored.first.severity, 'high');

      await svc.dispose();
    });

    test('Contacts resolver hit downgrades severity to medium', () async {
      final svc = ApkProtectionService();
      svc.configureForTesting(
        db: db,
        bridge: NotificationListenerBridge(),
        classifier: const ApkNotificationClassifier(),
        contactsResolver: (name) async => name == 'Akmal',
      );

      ApkWarning? captured;
      svc.onApkWarning = (w) => captured = w;
      await svc.initialize();

      await NotificationListenerBridge().handleTestCall(MethodCall(
        'onNotification',
        {
          'sourcePackage': 'com.whatsapp',
          'title': 'Akmal',
          'text': 'apk fayl',
          'postTime': DateTime.now().millisecondsSinceEpoch,
        },
      ));
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(captured, isNotNull);
      expect(captured!.severity, ApkWarningSeverity.medium);
      expect(captured!.senderInContacts, isTrue);

      await svc.dispose();
    });

    test('Duplicate event within dedup TTL is ignored', () async {
      final svc = ApkProtectionService();
      svc.configureForTesting(
        db: db,
        bridge: NotificationListenerBridge(),
        classifier: const ApkNotificationClassifier(),
        contactsResolver: (_) async => false,
      );

      var count = 0;
      svc.onApkWarning = (_) => count++;
      await svc.initialize();

      final payload = {
        'sourcePackage': 'com.whatsapp',
        'title': 'Anon',
        'text': 'install fresh.apk',
        'postTime': DateTime.now().millisecondsSinceEpoch,
      };

      await NotificationListenerBridge().handleTestCall(
        MethodCall('onNotification', payload),
      );
      await NotificationListenerBridge().handleTestCall(
        MethodCall('onNotification', payload),
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(count, 1);
      await svc.dispose();
    });

    test('Non-APK notification produces no callback', () async {
      final svc = ApkProtectionService();
      svc.configureForTesting(
        db: db,
        bridge: NotificationListenerBridge(),
        classifier: const ApkNotificationClassifier(),
        contactsResolver: (_) async => false,
      );

      var count = 0;
      svc.onApkWarning = (_) => count++;
      await svc.initialize();

      await NotificationListenerBridge().handleTestCall(MethodCall(
        'onNotification',
        {
          'sourcePackage': 'com.whatsapp',
          'title': 'Anon',
          'text': 'Hello :)',
          'postTime': DateTime.now().millisecondsSinceEpoch,
        },
      ));
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(count, 0);
      final stored = await db.getRecentApkWarnings();
      expect(stored, isEmpty);

      await svc.dispose();
    });
  });
}
