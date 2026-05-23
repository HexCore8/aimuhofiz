import 'package:firib_lock/features/demo/presentation/bloc/demo_fraud_bloc.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Required so platform-channel-backed services constructed transitively by
  // CallMonitoringService (e.g. SoundAlertService -> AudioPlayer) don't blow
  // up under the test runner.
  TestWidgetsFlutterBinding.ensureInitialized();

  // Stub out the audioplayers global channel so AudioPlayer.init() succeeds.
  setUpAll(() {
    final binding = TestDefaultBinaryMessengerBinding.instance;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers.global'),
      (call) async => null,
    );
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('xyz.luan/audioplayers'),
      (call) async => null,
    );
  });

  group('DemoFraudBloc — pure state transitions', () {
    test('initial state is DemoIdleState', () async {
      final bloc = DemoFraudBloc();
      expect(bloc.state, isA<DemoIdleState>());
      await bloc.close();
    });

    test('DemoIdleState has permissionDenied=false and no errorMessage by default',
        () {
      const idle = DemoIdleState();
      expect(idle.permissionDenied, isFalse);
      expect(idle.errorMessage, isNull);
    });

    test('ResetDemoEvent transitions to a fresh DemoIdleState', () async {
      final bloc = DemoFraudBloc();
      // Force a non-idle state first via emit-helper -> we can't access emit,
      // so we just send Reset; even from idle the resulting state should be
      // a DemoIdleState with cleared flags.
      bloc.add(const ResetDemoEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state, isA<DemoIdleState>());
      final idle = bloc.state as DemoIdleState;
      expect(idle.permissionDenied, isFalse);
      expect(idle.errorMessage, isNull);
      await bloc.close();
    });

    test('DemoPermissionDeniedEvent transitions to permissionDenied idle',
        () async {
      final bloc = DemoFraudBloc();
      bloc.add(const DemoPermissionDeniedEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state, isA<DemoIdleState>());
      final idle = bloc.state as DemoIdleState;
      expect(idle.permissionDenied, isTrue);
      await bloc.close();
    });

    test(
        'StopDemoEvent from idle is a no-op (no exception, state stays idle)',
        () async {
      final bloc = DemoFraudBloc();
      bloc.add(const StopDemoEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state, isA<DemoIdleState>());
      await bloc.close();
    });
  });

  group('DemoFraudBloc — state value-equality', () {
    test('DemoIdleState with same flags is equal', () {
      const a = DemoIdleState(permissionDenied: true);
      const b = DemoIdleState(permissionDenied: true);
      expect(a, equals(b));
    });

    test('DemoIdleState with different flags is not equal', () {
      const a = DemoIdleState(permissionDenied: true);
      const b = DemoIdleState(permissionDenied: false);
      expect(a, isNot(equals(b)));
    });
  });
}
