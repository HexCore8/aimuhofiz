part of 'demo_fraud_bloc.dart';

abstract class DemoFraudState extends Equatable {
  const DemoFraudState();

  @override
  List<Object?> get props => const [];
}

/// Transient state shown the moment the user taps "Boshlash" while we wait
/// for the mic permission grant + recorder warmup. Gives immediate visual
/// feedback so the screen doesn't look frozen for the 1-3 seconds that
/// startup can take.
class DemoStartingState extends DemoFraudState {
  /// Human-readable status. Updated as the bloc moves through the steps so
  /// the user knows *what* is currently happening.
  final String step;

  const DemoStartingState({this.step = "Mikrofon ishga tushirilmoqda"});

  @override
  List<Object?> get props => [step];
}

/// Initial / reset state. The user can start a new demo here.
class DemoIdleState extends DemoFraudState {
  /// True if the user previously denied mic permission. The UI shows a
  /// banner pointing to settings.
  final bool permissionDenied;

  /// Optional non-fatal error from a previous start attempt.
  final String? errorMessage;

  const DemoIdleState({
    this.permissionDenied = false,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [permissionDenied, errorMessage];
}

/// Demo is actively running. The UI shows the gauge, transcript and warnings.
class DemoLiveState extends DemoFraudState {
  final Duration duration;
  final FraudResult? fraudResult;
  final Set<String> serverWarnings;
  final String transcript;
  final bool isSpeechActive;
  final bool isSpeechAvailable;

  /// One-shot flag: true once the score has crossed >= 70 at least once.
  /// Used by the UI to fire a haptic feedback exactly once.
  final bool hasCrossedHighRisk;

  const DemoLiveState({
    required this.duration,
    required this.fraudResult,
    required this.serverWarnings,
    required this.transcript,
    required this.isSpeechActive,
    required this.isSpeechAvailable,
    required this.hasCrossedHighRisk,
  });

  DemoLiveState copyWith({
    Duration? duration,
    FraudResult? fraudResult,
    Set<String>? serverWarnings,
    String? transcript,
    bool? isSpeechActive,
    bool? isSpeechAvailable,
    bool? hasCrossedHighRisk,
  }) {
    return DemoLiveState(
      duration: duration ?? this.duration,
      fraudResult: fraudResult ?? this.fraudResult,
      serverWarnings: serverWarnings ?? this.serverWarnings,
      transcript: transcript ?? this.transcript,
      isSpeechActive: isSpeechActive ?? this.isSpeechActive,
      isSpeechAvailable: isSpeechAvailable ?? this.isSpeechAvailable,
      hasCrossedHighRisk: hasCrossedHighRisk ?? this.hasCrossedHighRisk,
    );
  }

  @override
  List<Object?> get props => [
        duration,
        fraudResult,
        serverWarnings,
        transcript,
        isSpeechActive,
        isSpeechAvailable,
        hasCrossedHighRisk,
      ];
}

/// Final summary after the user stops the demo (or the auto-block threshold
/// is reached).
class DemoSummaryState extends DemoFraudState {
  final FraudResult? finalResult;
  final String transcript;
  final Set<String> serverWarnings;
  final String? audioFilePath;
  final Duration duration;

  /// Whether the server ever delivered a result. False → show the
  /// "Server: ulanmagan" badge.
  final bool serverEverDelivered;

  const DemoSummaryState({
    required this.finalResult,
    required this.transcript,
    required this.serverWarnings,
    required this.audioFilePath,
    required this.duration,
    required this.serverEverDelivered,
  });

  @override
  List<Object?> get props => [
        finalResult,
        transcript,
        serverWarnings,
        audioFilePath,
        duration,
        serverEverDelivered,
      ];
}
