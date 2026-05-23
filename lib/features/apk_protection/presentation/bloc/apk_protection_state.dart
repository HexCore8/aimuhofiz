part of 'apk_protection_bloc.dart';

abstract class ApkProtectionState extends Equatable {
  const ApkProtectionState();

  @override
  List<Object?> get props => const [];
}

class ApkProtectionInitial extends ApkProtectionState {}

class ApkProtectionScanning extends ApkProtectionState {}

/// No unverified or flagged apps — user is clean.
class ApkProtectionAllClear extends ApkProtectionState {
  final int totalScanned;
  const ApkProtectionAllClear({required this.totalScanned});

  @override
  List<Object?> get props => [totalScanned];
}

/// Audit surfaced concerning apps. `modalDismissed` tracks whether the auto-modal
/// has already been shown for this scan so we don't re-prompt on every rebuild.
class ApkProtectionConcerned extends ApkProtectionState {
  final ApkAuditResult result;
  final bool modalDismissed;

  const ApkProtectionConcerned({
    required this.result,
    this.modalDismissed = false,
  });

  ApkProtectionConcerned copyWith({bool? modalDismissed}) {
    return ApkProtectionConcerned(
      result: result,
      modalDismissed: modalDismissed ?? this.modalDismissed,
    );
  }

  @override
  List<Object?> get props => [result.scannedAt, result.totalScanned, modalDismissed];
}

/// Service didn't return any results (e.g. iOS, or native channel missing).
class ApkProtectionUnavailable extends ApkProtectionState {
  const ApkProtectionUnavailable();
}

class ApkProtectionError extends ApkProtectionState {
  final String message;
  const ApkProtectionError({required this.message});

  @override
  List<Object?> get props => [message];
}

/// Transient: a classified APK-receipt notification just landed. The widget
/// tree listens for this state and surfaces a top-of-screen banner. Dismissal
/// (or auto-hide) transitions back to the previous audit state.
class ApkWarningActive extends ApkProtectionState {
  final ApkWarning warning;
  const ApkWarningActive({required this.warning});

  @override
  List<Object?> get props => [
        warning.sourcePackage,
        warning.senderDisplayName,
        warning.detectedFilename,
        warning.timestamp,
      ];
}
