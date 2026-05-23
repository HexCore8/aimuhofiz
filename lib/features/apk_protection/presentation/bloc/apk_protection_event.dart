part of 'apk_protection_bloc.dart';

abstract class ApkProtectionEvent extends Equatable {
  const ApkProtectionEvent();

  @override
  List<Object?> get props => const [];
}

/// Trigger a fresh audit of installed apps.
class ScanInstalledAppsEvent extends ApkProtectionEvent {
  const ScanInstalledAppsEvent();
}

/// User dismissed the auto-shown unverified-apps modal.
class DismissModalEvent extends ApkProtectionEvent {
  const DismissModalEvent();
}

/// A new classified APK-receipt warning arrived from the notification stream.
class ApkNotificationReceivedEvent extends ApkProtectionEvent {
  final ApkWarning warning;
  const ApkNotificationReceivedEvent({required this.warning});

  @override
  List<Object?> get props => [warning.timestamp, warning.sourcePackage];
}

/// User dismissed (or banner auto-hid) the APK-receipt warning.
class ApkWarningDismissedEvent extends ApkProtectionEvent {
  const ApkWarningDismissedEvent();
}

/// User explicitly marked an unverified package as trusted. The bloc will
/// persist the mark and trigger a fresh scan so the modal refreshes.
class MarkAppTrustedEvent extends ApkProtectionEvent {
  final String packageId;
  const MarkAppTrustedEvent({required this.packageId});

  @override
  List<Object?> get props => [packageId];
}

/// User revoked a previously-marked trust for a package.
class RevokeAppTrustEvent extends ApkProtectionEvent {
  final String packageId;
  const RevokeAppTrustEvent({required this.packageId});

  @override
  List<Object?> get props => [packageId];
}
