import 'package:firib_lock/core/services/apk_install_interceptor_service.dart';
import 'package:firib_lock/features/apk_protection/data/models/apk_install_payload.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channelName = 'uz.aisurface.aimuhofiz/apk_intercept';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(_channelName), (call) async {
      calls.add(call);
      if (call.method == 'proceedInstall' || call.method == 'cancelInstall') {
        return true;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(_channelName), null);
  });

  test('proceedInstall invokes the matching native method', () async {
    final svc = ApkInstallInterceptorService();
    addTearDown(svc.dispose);

    final result = await svc.proceedInstall();
    expect(result, isTrue);
    expect(calls.single.method, 'proceedInstall');
  });

  test('cancelInstall invokes the matching native method', () async {
    final svc = ApkInstallInterceptorService();
    addTearDown(svc.dispose);

    final result = await svc.cancelInstall();
    expect(result, isTrue);
    expect(calls.single.method, 'cancelInstall');
  });

  test('onWarningReady native push flows into the payloads stream', () async {
    final svc = ApkInstallInterceptorService();
    addTearDown(svc.dispose);

    final fut = svc.payloads.first;
    await svc.handleTestCall(MethodCall('onWarningReady', {
      'filename': 'a.apk',
      'sizeBytes': 1000,
    }));
    final payload = await fut.timeout(const Duration(seconds: 1));
    expect(payload, isA<ApkInstallPayload>());
    expect(payload.filename, 'a.apk');
  });

  test('Malformed onWarningReady payload routes to errors stream', () async {
    final svc = ApkInstallInterceptorService();
    addTearDown(svc.dispose);

    final fut = svc.errors.first;
    await svc.handleTestCall(MethodCall('onWarningReady', {
      'sizeBytes': 0, // filename missing — should trigger format error
    }));
    final err = await fut.timeout(const Duration(seconds: 1));
    expect(err, contains('Yaroqsiz'));
  });

  test('onWarningError native push flows into the errors stream', () async {
    final svc = ApkInstallInterceptorService();
    addTearDown(svc.dispose);

    final fut = svc.errors.first;
    await svc.handleTestCall(
      const MethodCall('onWarningError', 'fs read failed'),
    );
    final err = await fut.timeout(const Duration(seconds: 1));
    expect(err, 'fs read failed');
  });
}
