import 'package:firib_lock/core/services/apk_protection_service.dart';
import 'package:firib_lock/features/apk_protection/domain/entities/installed_app.dart';
import 'package:firib_lock/features/apk_protection/data/models/legitimacy_verdict.dart';
import 'package:firib_lock/features/apk_protection/presentation/bloc/apk_protection_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockApkProtectionService extends Mock implements ApkProtectionService {}

InstalledApp _app(String pkg, LegitimacyVerdict verdict) {
  return InstalledApp(
    packageName: pkg,
    appLabel: pkg.split('.').last,
    isSystemApp: false,
    verdict: verdict,
  );
}

void main() {
  late _MockApkProtectionService service;

  setUp(() {
    service = _MockApkProtectionService();
  });

  test('initial state is ApkProtectionInitial', () {
    final bloc = ApkProtectionBloc(service: service);
    expect(bloc.state, isA<ApkProtectionInitial>());
    bloc.close();
  });

  test('scan with no installed apps -> Unavailable', () async {
    when(() => service.scanInstalledApps())
        .thenAnswer((_) async => ApkAuditResult.empty());

    final bloc = ApkProtectionBloc(service: service);
    final emitted = <ApkProtectionState>[];
    final sub = bloc.stream.listen(emitted.add);

    bloc.add(const ScanInstalledAppsEvent());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(emitted.first, isA<ApkProtectionScanning>());
    expect(emitted.last, isA<ApkProtectionUnavailable>());

    await sub.cancel();
    await bloc.close();
  });

  test('scan with only trusted apps -> AllClear', () async {
    when(() => service.scanInstalledApps()).thenAnswer(
      (_) async => ApkAuditResult(
        trusted: [_app('com.whatsapp', LegitimacyVerdict.trusted)],
        unverified: const [],
        flagged: const [],
        totalScanned: 1,
        scannedAt: DateTime.now(),
      ),
    );

    final bloc = ApkProtectionBloc(service: service);
    final emitted = <ApkProtectionState>[];
    final sub = bloc.stream.listen(emitted.add);

    bloc.add(const ScanInstalledAppsEvent());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(emitted.last, isA<ApkProtectionAllClear>());
    expect((emitted.last as ApkProtectionAllClear).totalScanned, 1);

    await sub.cancel();
    await bloc.close();
  });

  test('scan with unverified apps -> Concerned with modalDismissed=false', () async {
    when(() => service.scanInstalledApps()).thenAnswer(
      (_) async => ApkAuditResult(
        trusted: const [],
        unverified: [_app('com.suspicious.app', LegitimacyVerdict.unverified)],
        flagged: const [],
        totalScanned: 1,
        scannedAt: DateTime.now(),
      ),
    );

    final bloc = ApkProtectionBloc(service: service);
    final emitted = <ApkProtectionState>[];
    final sub = bloc.stream.listen(emitted.add);

    bloc.add(const ScanInstalledAppsEvent());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(emitted.last, isA<ApkProtectionConcerned>());
    final concerned = emitted.last as ApkProtectionConcerned;
    expect(concerned.result.unverified, hasLength(1));
    expect(concerned.modalDismissed, isFalse);

    await sub.cancel();
    await bloc.close();
  });

  test('DismissModalEvent flips modalDismissed when in Concerned state', () async {
    when(() => service.scanInstalledApps()).thenAnswer(
      (_) async => ApkAuditResult(
        trusted: const [],
        unverified: [_app('com.x.y', LegitimacyVerdict.unverified)],
        flagged: const [],
        totalScanned: 1,
        scannedAt: DateTime.now(),
      ),
    );

    final bloc = ApkProtectionBloc(service: service);
    bloc.add(const ScanInstalledAppsEvent());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(bloc.state, isA<ApkProtectionConcerned>());

    bloc.add(const DismissModalEvent());
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect((bloc.state as ApkProtectionConcerned).modalDismissed, isTrue);
    await bloc.close();
  });

  test('service throws -> emits Error', () async {
    when(() => service.scanInstalledApps())
        .thenThrow(Exception('boom'));

    final bloc = ApkProtectionBloc(service: service);
    final emitted = <ApkProtectionState>[];
    final sub = bloc.stream.listen(emitted.add);

    bloc.add(const ScanInstalledAppsEvent());
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(emitted.last, isA<ApkProtectionError>());
    expect((emitted.last as ApkProtectionError).message, contains('boom'));

    await sub.cancel();
    await bloc.close();
  });
}
