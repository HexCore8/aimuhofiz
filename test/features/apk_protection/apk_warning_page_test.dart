import 'package:firib_lock/core/services/apk_install_interceptor_service.dart';
import 'package:firib_lock/features/apk_protection/data/models/apk_install_payload.dart';
import 'package:firib_lock/features/apk_protection/presentation/pages/apk_warning_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channelName = 'uz.aisurface.aimuhofiz/apk_intercept';

ApkInstallPayload _payload({String filename = 'fresh.apk'}) {
  return ApkInstallPayload.fromMap({
    'filename': filename,
    'sizeBytes': 5 * 1024 * 1024,
    'sha256':
        '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
    'sourcePackage': 'com.whatsapp',
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> nativeCalls;

  setUp(() {
    nativeCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(_channelName), (call) async {
      nativeCalls.add(call.method);
      return true;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(_channelName), null);
  });

  testWidgets('shows loading state when no payload yet', (tester) async {
    final service = ApkInstallInterceptorService();
    addTearDown(service.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ApkWarningPage(service: service),
    ));

    expect(find.text('Fayl tekshirilmoqda...'), findsOneWidget);
    expect(find.text('Bekor qilish (tavsiya)'), findsNothing);
  });

  testWidgets('renders payload details after initialPayload provided',
      (tester) async {
    final service = ApkInstallInterceptorService();
    addTearDown(service.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ApkWarningPage(
        service: service,
        initialPayload: _payload(),
        countdown: const Duration(seconds: 1),
      ),
    ));
    await tester.pump();

    expect(find.text('fresh.apk'), findsOneWidget);
    expect(find.text('5.0 MB'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.textContaining('01234567'), findsOneWidget);
    expect(find.text('Bekor qilish (tavsiya)'), findsOneWidget);
  });

  testWidgets('Install anyway button is disabled during countdown',
      (tester) async {
    final service = ApkInstallInterceptorService();
    addTearDown(service.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ApkWarningPage(
        service: service,
        initialPayload: _payload(),
        countdown: const Duration(seconds: 3),
      ),
    ));
    await tester.pump();

    final installBtn = find.widgetWithText(
      OutlinedButton,
      "Baribir o'rnatish (3)",
    );
    expect(installBtn, findsOneWidget);
    expect(tester.widget<OutlinedButton>(installBtn).onPressed, isNull);

    // Tap shouldn't call native while disabled.
    await tester.tap(installBtn);
    expect(nativeCalls, isEmpty);
  });

  testWidgets('Install anyway becomes enabled and invokes proceedInstall',
      (tester) async {
    final service = ApkInstallInterceptorService();
    addTearDown(service.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ApkWarningPage(
        service: service,
        initialPayload: _payload(),
        countdown: const Duration(seconds: 1),
      ),
    ));
    await tester.pump();

    // Advance just past the countdown.
    await tester.pump(const Duration(seconds: 2));

    final installBtn = find.widgetWithText(OutlinedButton, "Baribir o'rnatish");
    expect(installBtn, findsOneWidget);
    expect(tester.widget<OutlinedButton>(installBtn).onPressed, isNotNull);

    await tester.tap(installBtn);
    await tester.pumpAndSettle();

    expect(nativeCalls, contains('proceedInstall'));
  });

  testWidgets('Cancel button invokes cancelInstall immediately', (tester) async {
    final service = ApkInstallInterceptorService();
    addTearDown(service.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ApkWarningPage(
        service: service,
        initialPayload: _payload(),
        countdown: const Duration(seconds: 5),
      ),
    ));
    await tester.pump();

    await tester.tap(find.text('Bekor qilish (tavsiya)'));
    await tester.pumpAndSettle();

    expect(nativeCalls, contains('cancelInstall'));
  });

  testWidgets('Payload pushed via channel updates the UI', (tester) async {
    final service = ApkInstallInterceptorService();
    addTearDown(service.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ApkWarningPage(
        service: service,
        countdown: const Duration(seconds: 1),
      ),
    ));
    await tester.pump();
    expect(find.text('Fayl tekshirilmoqda...'), findsOneWidget);

    await service.handleTestCall(MethodCall('onWarningReady', {
      'filename': 'pushed.apk',
      'sizeBytes': 1024,
      'sha256': 'b' * 64,
      'sourcePackage': 'org.telegram.messenger',
    }));
    await tester.pump();

    expect(find.text('pushed.apk'), findsOneWidget);
    expect(find.text('Telegram'), findsOneWidget);
  });

  testWidgets('Error pushed via channel renders error block', (tester) async {
    final service = ApkInstallInterceptorService();
    addTearDown(service.dispose);

    await tester.pumpWidget(MaterialApp(
      home: ApkWarningPage(
        service: service,
        initialPayload: _payload(),
        countdown: const Duration(seconds: 1),
      ),
    ));
    await tester.pump();

    await service.handleTestCall(
      const MethodCall('onWarningError', 'permission denied'),
    );
    await tester.pump();

    expect(find.textContaining('permission denied'), findsOneWidget);
  });
}
