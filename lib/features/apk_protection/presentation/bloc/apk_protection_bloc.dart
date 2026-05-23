import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/apk_protection_service.dart';

part 'apk_protection_event.dart';
part 'apk_protection_state.dart';

/// Manages the state of the installed-app audit AND incoming APK-receipt
/// warnings (Phase 3).
///
/// State machine:
///   `ApkProtectionInitial`
///       └── ScanInstalledAppsEvent ───────► Scanning ─► AllClear | Concerned | Unavailable | Error
///   `ApkWarningActive` is *transient*: it surfaces a banner via the main
///   widget tree's BlocListener, then transitions back to whichever audit
///   state was active beforehand. The bloc holds the previous audit state in
///   `lastAuditState` so we can restore it.
class ApkProtectionBloc extends Bloc<ApkProtectionEvent, ApkProtectionState> {
  final ApkProtectionService _service;
  ApkProtectionState? _lastAuditState;

  ApkProtectionBloc({ApkProtectionService? service})
      : _service = service ?? ApkProtectionService(),
        super(ApkProtectionInitial()) {
    on<ScanInstalledAppsEvent>(_onScan);
    on<DismissModalEvent>(_onDismiss);
    on<ApkNotificationReceivedEvent>(_onNotificationReceived);
    on<ApkWarningDismissedEvent>(_onWarningDismissed);
    on<MarkAppTrustedEvent>(_onMarkTrusted);
    on<RevokeAppTrustEvent>(_onRevokeTrust);

    // Bridge service callbacks -> bloc events.
    _service.onApkWarning = (warning) =>
        add(ApkNotificationReceivedEvent(warning: warning));
  }

  @override
  Future<void> close() {
    if (_service.onApkWarning != null) {
      _service.onApkWarning = null;
    }
    return super.close();
  }

  Future<void> _onScan(
    ScanInstalledAppsEvent event,
    Emitter<ApkProtectionState> emit,
  ) async {
    emit(ApkProtectionScanning());
    try {
      final result = await _service.scanInstalledApps();
      final ApkProtectionState next;
      if (result.totalScanned == 0) {
        next = const ApkProtectionUnavailable();
      } else if (result.hasConcerns) {
        next = ApkProtectionConcerned(result: result);
      } else {
        next = ApkProtectionAllClear(totalScanned: result.totalScanned);
      }
      _lastAuditState = next;
      emit(next);
    } catch (e, stack) {
      debugPrint('ApkProtectionBloc: scan failed: $e\n$stack');
      final next = ApkProtectionError(message: e.toString());
      _lastAuditState = next;
      emit(next);
    }
  }

  void _onDismiss(
    DismissModalEvent event,
    Emitter<ApkProtectionState> emit,
  ) {
    final current = state;
    if (current is ApkProtectionConcerned && !current.modalDismissed) {
      final updated = current.copyWith(modalDismissed: true);
      _lastAuditState = updated;
      emit(updated);
    }
  }

  void _onNotificationReceived(
    ApkNotificationReceivedEvent event,
    Emitter<ApkProtectionState> emit,
  ) {
    // Stash whatever audit state we were in so we can restore on dismissal.
    if (state is! ApkWarningActive) {
      _lastAuditState = state;
    }
    emit(ApkWarningActive(warning: event.warning));
  }

  void _onWarningDismissed(
    ApkWarningDismissedEvent event,
    Emitter<ApkProtectionState> emit,
  ) {
    final restore = _lastAuditState ?? ApkProtectionInitial();
    emit(restore);
  }

  Future<void> _onMarkTrusted(
    MarkAppTrustedEvent event,
    Emitter<ApkProtectionState> emit,
  ) async {
    try {
      await _service.markUserTrusted(event.packageId);
    } catch (e) {
      debugPrint('ApkProtectionBloc: markUserTrusted failed: $e');
    }
    // Rescan so the audit modal updates immediately.
    add(const ScanInstalledAppsEvent());
  }

  Future<void> _onRevokeTrust(
    RevokeAppTrustEvent event,
    Emitter<ApkProtectionState> emit,
  ) async {
    try {
      await _service.revokeUserTrusted(event.packageId);
    } catch (e) {
      debugPrint('ApkProtectionBloc: revokeUserTrusted failed: $e');
    }
  }
}
