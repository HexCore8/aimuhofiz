import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/services/call_monitoring_service.dart';
import '../../../../core/services/fraud_detector.dart';
import '../../../../core/services/websocket_streaming_service.dart';

part 'demo_fraud_event.dart';
part 'demo_fraud_state.dart';

/// Sentinel phone number used so the underlying CallMonitoringService can
/// be reused while still keeping the demo distinguishable in history.
const String _demoPhoneNumber = 'DEMO';

/// Auto-block threshold — matches the real call flow.
const double _autoBlockThreshold = 95;

/// BLoC powering the demo fraud detection page.
///
/// Wires up [CallMonitoringService] in demo mode (no SIP auto-end) and
/// streams updates from both the local and server pipelines back to the UI.
class DemoFraudBloc extends Bloc<DemoFraudEvent, DemoFraudState> {
  /// Used in tests / by the call_monitoring_service singleton; injected so we
  /// can stub in unit tests if needed.
  final CallMonitoringService _monitoringService;

  /// Live timer that updates the elapsed duration shown in the LIVE state.
  Timer? _timer;

  /// DateTime when the demo started; used to compute elapsed duration.
  DateTime? _startedAt;

  /// Aggregated set of all server warnings observed across the session.
  final Set<String> _accumulatedServerWarnings = <String>{};

  /// Whether we ever received a non-null ServerStreamResult — used to show
  /// the "Server: unavailable" badge in the summary.
  bool _serverEverDelivered = false;

  /// Whether the user has crossed the high-risk threshold at least once;
  /// used by the UI to fire the one-shot haptic feedback.
  bool _hasFiredHighRiskHaptic = false;

  DemoFraudBloc({CallMonitoringService? monitoringService})
      : _monitoringService = monitoringService ?? CallMonitoringService(),
        super(const DemoIdleState()) {
    on<StartDemoEvent>(_onStart);
    on<StopDemoEvent>(_onStop);
    on<ResetDemoEvent>(_onReset);
    on<DemoFraudResultArrivedEvent>(_onFraudResult);
    on<DemoServerStreamResultArrivedEvent>(_onServerResult);
    on<DemoTimerTickEvent>(_onTimerTick);
    on<DemoTranscriptPolledEvent>(_onTranscriptPolled);
    on<DemoPermissionDeniedEvent>(_onPermissionDenied);
  }

  // ---------------------------------------------------------------------------
  // Event handlers
  // ---------------------------------------------------------------------------

  Future<void> _onStart(
    StartDemoEvent event,
    Emitter<DemoFraudState> emit,
  ) async {
    // Guard against double start.
    if (state is DemoLiveState) return;

    // 1. Ensure microphone permission.
    final status = await Permission.microphone.request();
    if (!status.isGranted) {
      add(const DemoPermissionDeniedEvent());
      return;
    }

    // 2. Reset session-level accumulators.
    _accumulatedServerWarnings.clear();
    _serverEverDelivered = false;
    _hasFiredHighRiskHaptic = false;
    _startedAt = DateTime.now();

    // 3. Wire callbacks from the monitoring service into BLoC events.
    _monitoringService.onFraudDetected = (FraudResult result) {
      if (isClosed) return;
      add(DemoFraudResultArrivedEvent(result));
    };
    _monitoringService.onServerStreamResult = (ServerStreamResult result) {
      if (isClosed) return;
      add(DemoServerStreamResultArrivedEvent(result));
    };

    // 4. Start monitoring in demo mode BEFORE emitting LIVE, so a startup
    // failure leaves the UI in idle (no flicker).
    try {
      await _monitoringService.startMonitoringCall(
        _demoPhoneNumber,
        direction: 'outgoing',
        contactName: 'Demo',
        callType: 'demo',
        enableSipAutoEnd: false,
      );
    } catch (e) {
      debugPrint('DemoFraudBloc: failed to start monitoring: $e');
      _resetCallbacks();
      _startedAt = null;
      emit(const DemoIdleState(
        errorMessage:
            "Demoni boshlab bo'lmadi. Iltimos qaytadan urinib ko'ring.",
      ));
      return;
    }

    // 5. Now that the underlying pipeline is up, switch to LIVE.
    emit(DemoLiveState(
      duration: Duration.zero,
      fraudResult: null,
      serverWarnings: const <String>{},
      transcript: '',
      isSpeechActive: _monitoringService.isSpeechActive,
      isSpeechAvailable: _monitoringService.isSpeechAvailable,
      hasCrossedHighRisk: false,
    ));

    // 6. Start the timer that updates duration and polls transcript.
    _startTimer();
  }

  Future<void> _onStop(
    StopDemoEvent event,
    Emitter<DemoFraudState> emit,
  ) async {
    final current = state;
    if (current is! DemoLiveState) return;

    _stopTimer();
    final summary = await _monitoringService.stopMonitoringCall();
    _resetCallbacks();

    final duration = _startedAt != null
        ? DateTime.now().difference(_startedAt!)
        : Duration(seconds: summary.durationSeconds);
    _startedAt = null;

    emit(DemoSummaryState(
      finalResult: summary.lastFraudResult ?? current.fraudResult,
      transcript: summary.transcript.isNotEmpty
          ? summary.transcript
          : current.transcript,
      serverWarnings: Set<String>.from(_accumulatedServerWarnings),
      audioFilePath: summary.audioFilePath,
      duration: duration,
      serverEverDelivered: _serverEverDelivered,
    ));
  }

  void _onReset(
    ResetDemoEvent event,
    Emitter<DemoFraudState> emit,
  ) {
    _accumulatedServerWarnings.clear();
    _serverEverDelivered = false;
    _hasFiredHighRiskHaptic = false;
    emit(const DemoIdleState());
  }

  void _onFraudResult(
    DemoFraudResultArrivedEvent event,
    Emitter<DemoFraudState> emit,
  ) {
    final current = state;
    if (current is! DemoLiveState) return;

    final crossed = current.hasCrossedHighRisk ||
        event.result.score >= 70 && !_hasFiredHighRiskHaptic;
    if (event.result.score >= 70) {
      _hasFiredHighRiskHaptic = true;
    }

    emit(current.copyWith(
      fraudResult: event.result,
      transcript: _monitoringService.currentTranscript,
      isSpeechActive: _monitoringService.isSpeechActive,
      hasCrossedHighRisk: crossed,
    ));

    // Auto-transition to summary when score reaches the block threshold.
    if (event.result.score >= _autoBlockThreshold) {
      add(const StopDemoEvent());
    }
  }

  void _onServerResult(
    DemoServerStreamResultArrivedEvent event,
    Emitter<DemoFraudState> emit,
  ) {
    _serverEverDelivered = true;
    _accumulatedServerWarnings.addAll(event.result.activeWarnings);

    final current = state;
    if (current is! DemoLiveState) return;

    emit(current.copyWith(
      serverWarnings: Set<String>.from(_accumulatedServerWarnings),
      transcript: _monitoringService.currentTranscript,
    ));
  }

  void _onTimerTick(
    DemoTimerTickEvent event,
    Emitter<DemoFraudState> emit,
  ) {
    final current = state;
    if (current is! DemoLiveState) return;
    final elapsed = _startedAt != null
        ? DateTime.now().difference(_startedAt!)
        : Duration.zero;
    emit(current.copyWith(
      duration: elapsed,
      isSpeechActive: _monitoringService.isSpeechActive,
    ));
  }

  void _onTranscriptPolled(
    DemoTranscriptPolledEvent event,
    Emitter<DemoFraudState> emit,
  ) {
    final current = state;
    if (current is! DemoLiveState) return;
    final transcript = _monitoringService.currentTranscript;
    if (transcript != current.transcript) {
      emit(current.copyWith(transcript: transcript));
    }
  }

  void _onPermissionDenied(
    DemoPermissionDeniedEvent event,
    Emitter<DemoFraudState> emit,
  ) {
    _resetCallbacks();
    _startedAt = null;
    emit(const DemoIdleState(permissionDenied: true));
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  void _startTimer() {
    _stopTimer();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (_) {
      add(const DemoTimerTickEvent());
      add(const DemoTranscriptPolledEvent());
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _resetCallbacks() {
    _monitoringService.onFraudDetected = null;
    _monitoringService.onServerStreamResult = null;
  }

  @override
  Future<void> close() async {
    _stopTimer();
    // If a demo is live when the BLoC closes, stop monitoring so we don't
    // leak resources / leave the mic capturing.
    if (state is DemoLiveState) {
      try {
        await _monitoringService.stopMonitoringCall();
      } catch (e) {
        debugPrint('DemoFraudBloc.close: error stopping monitoring: $e');
      }
    }
    _resetCallbacks();
    return super.close();
  }
}
