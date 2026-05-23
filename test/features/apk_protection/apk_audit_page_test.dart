import 'package:firib_lock/core/services/apk_protection_service.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:firib_lock/features/apk_protection/domain/entities/installed_app.dart';
import 'package:firib_lock/features/apk_protection/presentation/bloc/apk_protection_bloc.dart';
import 'package:firib_lock/features/apk_protection/presentation/pages/apk_audit_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockApkProtectionService extends Mock implements ApkProtectionService {}

InstalledApp _app(String pkg, LegitimacyVerdict verdict) {
  return InstalledApp(
    packageName: pkg,
    appLabel: pkg.split('.').last,
    isSystemApp: false,
    verdict: verdict,
  );
}

class _TestApkProtectionBloc extends ApkProtectionBloc {
  _TestApkProtectionBloc(ApkProtectionService service) : super(service: service);

  void seedState(ApkProtectionState s) {
    // ignore: invalid_use_of_visible_for_testing_member
    emit(s);
  }
}

_TestApkProtectionBloc _bloc({required ApkProtectionState seed}) {
  final svc = _MockApkProtectionService();
  when(() => svc.scanInstalledApps())
      .thenAnswer((_) async => ApkAuditResult.empty());
  when(() => svc.getLastScanAt()).thenAnswer((_) async => null);
  final bloc = _TestApkProtectionBloc(svc);
  bloc.seedState(seed);
  return bloc;
}

Future<void> _pump(WidgetTester tester, ApkProtectionState seed) async {
  final bloc = _bloc(seed: seed);
  addTearDown(bloc.close);
  await tester.pumpWidget(
    MaterialApp(
      home: BlocProvider<ApkProtectionBloc>.value(
        value: bloc,
        child: const ApkAuditPage(),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('uz.aisurface.firiblock/installed_apps'),
      (call) async => null,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('uz.aisurface.firiblock/installed_apps'),
      null,
    );
  });

  testWidgets('All-clear state shows verified empty message', (tester) async {
    await _pump(tester, const ApkProtectionAllClear(totalScanned: 5));
    await tester.pump();
    expect(find.text('Barcha ilovalar tasdiqlangan'), findsOneWidget);
    expect(find.text('5 ta ilova tekshirildi'), findsOneWidget);
  });

  testWidgets('Concerned state shows headers + concerning apps', (tester) async {
    final result = ApkAuditResult(
      trusted: [_app('com.trusted', LegitimacyVerdict.trusted)],
      unverified: [_app('com.unverified', LegitimacyVerdict.unverified)],
      flagged: [_app('com.flagged', LegitimacyVerdict.flagged)],
      totalScanned: 3,
      scannedAt: DateTime.now(),
    );
    await _pump(tester, ApkProtectionConcerned(result: result));
    await tester.pump();
    expect(find.text('flagged'), findsOneWidget);
    expect(find.text('unverified'), findsOneWidget);
    expect(find.text('3 ta ilova tekshirildi'), findsOneWidget);
  });

  testWidgets('Unavailable state shows friendly empty', (tester) async {
    await _pump(tester, const ApkProtectionUnavailable());
    await tester.pump();
    expect(find.text('Ilovalar roʻyxati olinmadi'), findsOneWidget);
  });

  testWidgets('Error state surfaces the message', (tester) async {
    await _pump(tester, const ApkProtectionError(message: 'kaboom'));
    await tester.pump();
    expect(find.text('Tekshiruv xatosi'), findsOneWidget);
    expect(find.text('kaboom'), findsOneWidget);
  });

  testWidgets('Scanning state shows in-progress label on the rescan button',
      (tester) async {
    // The visible label is gated by `state is ApkProtectionScanning ?
    // "Tekshirilmoqda..." : "Hozir tekshirish"`. Asserting the label
    // proves we entered the disabled branch. Introspecting the internal
    // widget structure of FilledButton.icon for `onPressed == null` is
    // implementation-detail and brittle across Flutter versions.
    await _pump(tester, ApkProtectionScanning());
    await tester.pump();
    expect(find.text('Tekshirilmoqda...'), findsOneWidget);
    expect(find.text('Hozir tekshirish'), findsNothing);
  });

  testWidgets('Initial state shows progress indicator', (tester) async {
    await _pump(tester, ApkProtectionInitial());
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
