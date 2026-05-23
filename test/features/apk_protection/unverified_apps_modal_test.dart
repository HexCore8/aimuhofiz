import 'package:firib_lock/core/services/apk_protection_service.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:firib_lock/features/apk_protection/domain/entities/installed_app.dart';
import 'package:firib_lock/features/apk_protection/presentation/pages/unverified_apps_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

InstalledApp _app(String pkg, LegitimacyVerdict verdict) {
  return InstalledApp(
    packageName: pkg,
    appLabel: 'App $pkg',
    isSystemApp: false,
    verdict: verdict,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Stub the installed_apps MethodChannel so icon loads don't throw in tests.
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('uz.aisurface.firiblock/installed_apps'),
      (call) async {
        if (call.method == 'getAppIcon') return null;
        if (call.method == 'openAppDetailsSettings') return true;
        return null;
      },
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('uz.aisurface.firiblock/installed_apps'),
      null,
    );
  });

  testWidgets('renders unverified-only title in soft yellow tier', (tester) async {
    final result = ApkAuditResult(
      trusted: const [],
      unverified: [_app('com.x.y', LegitimacyVerdict.unverified)],
      flagged: const [],
      totalScanned: 5,
      scannedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(home: UnverifiedAppsModal(result: result)),
    );

    expect(find.text('Tasdiqlanmagan ilovalar topildi'), findsOneWidget);
    expect(find.text('Xavfli ilovalar topildi'), findsNothing);
  });

  testWidgets('renders flagged title in red tier when flagged apps present',
      (tester) async {
    final result = ApkAuditResult(
      trusted: const [],
      unverified: const [],
      flagged: [_app('com.bad.app', LegitimacyVerdict.flagged)],
      totalScanned: 5,
      scannedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(home: UnverifiedAppsModal(result: result)),
    );

    expect(find.text('Xavfli ilovalar topildi'), findsOneWidget);
    expect(find.text('Tasdiqlanmagan ilovalar topildi'), findsNothing);
  });

  testWidgets('shows count of concerning apps', (tester) async {
    final result = ApkAuditResult(
      trusted: const [],
      unverified: [
        _app('com.a', LegitimacyVerdict.unverified),
        _app('com.b', LegitimacyVerdict.unverified),
      ],
      flagged: const [],
      totalScanned: 10,
      scannedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(home: UnverifiedAppsModal(result: result)),
    );

    expect(find.textContaining('2 ta ilova'), findsOneWidget);
    expect(find.textContaining('10 ta tekshirildi'), findsOneWidget);
  });

  testWidgets('dismiss button invokes onDismiss callback', (tester) async {
    var dismissed = false;
    final result = ApkAuditResult(
      trusted: const [],
      unverified: [_app('com.a', LegitimacyVerdict.unverified)],
      flagged: const [],
      totalScanned: 1,
      scannedAt: DateTime.now(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () => UnverifiedAppsModal.show(
                  ctx,
                  result: result,
                  onDismiss: () => dismissed = true,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Yopish'), findsOneWidget);

    await tester.tap(find.text('Yopish'));
    await tester.pumpAndSettle();
    expect(dismissed, isTrue);
  });
}
