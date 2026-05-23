part of 'demo_fraud_bloc.dart';

abstract class DemoFraudEvent extends Equatable {
  const DemoFraudEvent();

  @override
  List<Object?> get props => const [];
}

/// User tapped Start.
class StartDemoEvent extends DemoFraudEvent {
  const StartDemoEvent();
}

/// User tapped Stop (or score crossed the auto-block threshold).
class StopDemoEvent extends DemoFraudEvent {
  const StopDemoEvent();
}

/// User tapped "Yangi demo" from the summary screen — go back to idle.
class ResetDemoEvent extends DemoFraudEvent {
  const ResetDemoEvent();
}

/// Local pipeline emitted a fraud result.
class DemoFraudResultArrivedEvent extends DemoFraudEvent {
  final FraudResult result;
  const DemoFraudResultArrivedEvent(this.result);

  @override
  List<Object?> get props => [result];
}

/// Server WebSocket emitted a stream result.
class DemoServerStreamResultArrivedEvent extends DemoFraudEvent {
  final ServerStreamResult result;
  const DemoServerStreamResultArrivedEvent(this.result);

  @override
  List<Object?> get props => [result];
}

/// Periodic timer tick — drives the duration display.
class DemoTimerTickEvent extends DemoFraudEvent {
  const DemoTimerTickEvent();
}

/// Periodic poll of the live transcript so the UI updates even when no new
/// fraud result has arrived yet (e.g. user speaking benign content).
class DemoTranscriptPolledEvent extends DemoFraudEvent {
  const DemoTranscriptPolledEvent();
}

/// Mic permission was denied — bounce back to idle with a banner.
class DemoPermissionDeniedEvent extends DemoFraudEvent {
  const DemoPermissionDeniedEvent();
}
