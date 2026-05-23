import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:get_it/get_it.dart';
import 'core/services/apk_protection_service.dart';
import 'core/services/package_legitimacy_service.dart';
import 'core/services/sip_service.dart';
import 'features/apk_protection/data/datasources/apk_local_data_source.dart';
import 'features/apk_protection/data/datasources/package_legitimacy_remote_source.dart';
import 'features/apk_protection/presentation/bloc/apk_protection_bloc.dart';
import 'features/fraud_detection/data/datasources/local_data_source.dart';
import 'features/fraud_detection/data/datasources/model_data_source.dart';
import 'features/fraud_detection/data/repositories/fraud_detection_repository_impl.dart';
import 'features/fraud_detection/domain/repositories/fraud_detection_repository.dart';
import 'features/fraud_detection/domain/usecases/detect_fraud.dart';
import 'features/fraud_detection/domain/usecases/get_recent_detections.dart';
import 'features/fraud_detection/presentation/bloc/detection_bloc.dart';
import 'features/fraud_detection/presentation/bloc/call_history_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Bloc
  sl.registerFactory(() => DetectionBloc(
        detectFraud: sl(),
        getRecentDetections: sl(),
      ));
  sl.registerFactory(() => CallHistoryBloc(localDb: sl()));
  sl.registerFactory(() => ApkProtectionBloc(service: ApkProtectionService()));

  // Services
  sl.registerLazySingleton<SipService>(() => SipService());
  sl.registerLazySingleton<PackageLegitimacyRemoteSource>(
    () => PackageLegitimacyRemoteSource(),
  );
  sl.registerLazySingleton<PackageLegitimacyService>(
    () => PackageLegitimacyService(
      db: sl<ApkProtectionDatabase>(),
      remoteSource: sl<PackageLegitimacyRemoteSource>(),
    ),
  );

  // Use cases
  sl.registerLazySingleton(() => DetectFraud(sl()));
  sl.registerLazySingleton(() => GetRecentDetections(sl()));

  // Repository
  sl.registerLazySingleton<FraudDetectionRepository>(
    () => FraudDetectionRepositoryImpl(
      localDataSource: sl(),
      modelDataSource: sl(),
    ),
  );

  // Data sources
  sl.registerLazySingleton(() => AppDatabase());
  sl.registerLazySingleton<ApkProtectionDatabase>(() => ApkProtectionDatabase());
  sl.registerLazySingleton<ModelDataSource>(() => ModelDataSourceImpl());

  // Wire orchestrator -> legitimacy service + database (singleton service).
  ApkProtectionService()
    ..attachLegitimacyService(sl<PackageLegitimacyService>())
    ..attachDatabase(sl<ApkProtectionDatabase>())
    ..attachContactsResolver(_defaultContactsResolver);

  // Seed sample data on first launch
  await sl<AppDatabase>().seedSampleData();
}

/// Default contacts resolver. Checks the device contacts via flutter_contacts
/// for any contact whose display name matches the supplied [displayName].
/// Best-effort — denied permission means "not in contacts" (high severity).
Future<bool> _defaultContactsResolver(String displayName) async {
  try {
    final granted = await FlutterContacts.requestPermission(readonly: true);
    if (!granted) return false;
    final cleaned = displayName.trim();
    if (cleaned.isEmpty) return false;
    final matches = await FlutterContacts.getContacts(
      withProperties: false,
      withPhoto: false,
    );
    for (final c in matches) {
      if (c.displayName.trim().toLowerCase() == cleaned.toLowerCase()) {
        return true;
      }
    }
    return false;
  } catch (_) {
    return false;
  }
}
