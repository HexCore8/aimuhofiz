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
import 'features/demo/presentation/bloc/demo_fraud_bloc.dart';

final sl = GetIt.instance;

Future<void> init() async {
  // Bloc
  sl.registerFactory(() => DetectionBloc(
        detectFraud: sl(),
        getRecentDetections: sl(),
      ));
  sl.registerFactory(() => CallHistoryBloc(localDb: sl()));
  sl.registerFactory(() => ApkProtectionBloc(service: ApkProtectionService()));
  sl.registerFactory(() => DemoFraudBloc());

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

// Cached contacts-permission + name index. The cached name index is held
// for [_contactsCacheTtl]; the permission state is held for the lifetime
// of the process (we never re-prompt — a single denial is sticky for the
// session). Without this cache, every classifier hit re-requested the
// runtime permission AND ran a linear scan over the entire address book
// for every messenger notification, which on Android 11+ surfaced repeat
// permission dialogs and stalled the notification listener.
Set<String>? _contactsCache;
DateTime? _contactsCacheLoadedAt;
bool? _contactsPermissionGranted;
const Duration _contactsCacheTtl = Duration(minutes: 5);

Future<Set<String>?> _loadContactsIndex() async {
  final now = DateTime.now();
  final cache = _contactsCache;
  final loadedAt = _contactsCacheLoadedAt;
  if (cache != null &&
      loadedAt != null &&
      now.difference(loadedAt) < _contactsCacheTtl) {
    return cache;
  }

  if (_contactsPermissionGranted == false) return null;

  try {
    final granted = _contactsPermissionGranted ??
        await FlutterContacts.requestPermission(readonly: true);
    _contactsPermissionGranted = granted;
    if (!granted) return null;

    final contacts = await FlutterContacts.getContacts(
      withProperties: false,
      withPhoto: false,
    );
    final index = <String>{};
    for (final c in contacts) {
      final name = c.displayName.trim().toLowerCase();
      if (name.isNotEmpty) index.add(name);
    }
    _contactsCache = index;
    _contactsCacheLoadedAt = now;
    return index;
  } catch (_) {
    return null;
  }
}

/// Default contacts resolver. Checks the device contacts via flutter_contacts
/// for any contact whose display name matches the supplied [displayName].
/// Best-effort — denied permission means "not in contacts" (high severity).
/// Uses an in-process cache so repeated lookups during a notification burst
/// don't hammer permission dialogs or rescan the entire address book.
Future<bool> _defaultContactsResolver(String displayName) async {
  final cleaned = displayName.trim();
  if (cleaned.isEmpty) return false;
  final index = await _loadContactsIndex();
  if (index == null) return false;
  return index.contains(cleaned.toLowerCase());
}
