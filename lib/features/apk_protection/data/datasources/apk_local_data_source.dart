import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/legitimacy_verdict.dart';

part 'apk_local_data_source.g.dart';

/// Drift table caching per-package legitimacy verdicts.
@DataClassName('LegitimacyCacheData')
class LegitimacyCache extends Table {
  TextColumn get packageId => text()();
  TextColumn get verdict => text()();
  TextColumn get publisher => text().nullable()();
  TextColumn get playUrl => text().nullable()();
  TextColumn get installCountBand => text().nullable()();
  TextColumn get signalsJson => text().nullable()();
  DateTimeColumn get lastCheckedAt => dateTime()();
  DateTimeColumn get ttlUntil => dateTime()();

  @override
  Set<Column> get primaryKey => {packageId};
}

/// Drift table for classified APK-receipt warnings detected from notifications.
///
/// Privacy posture (per decision #6): we store the sender display name to help
/// the user recognise the warning, but we do NOT store the raw notification
/// body text. The classifier extracts a filename if it could find one;
/// otherwise [detectedFilename] is null.
@DataClassName('ApkWarningData')
class ApkWarnings extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get sourcePackage => text()();
  TextColumn get senderDisplayName => text().nullable()();
  TextColumn get detectedFilename => text().nullable()();
  TextColumn get severity => text()(); // 'high' | 'medium' | 'low'
  BoolColumn get senderInContacts =>
      boolean().withDefault(const Constant(false))();
  DateTimeColumn get timestamp => dateTime()();
  BoolColumn get dismissed => boolean().withDefault(const Constant(false))();
}

/// Dedicated database for APK-protection domain.
@DriftDatabase(tables: [LegitimacyCache, ApkWarnings])
class ApkProtectionDatabase extends _$ApkProtectionDatabase {
  ApkProtectionDatabase() : super(_openConnection());

  ApkProtectionDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_legitimacy_ttl ON legitimacy_cache (ttl_until)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_apk_warnings_timestamp ON apk_warnings (timestamp DESC)',
          );
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(apkWarnings);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_apk_warnings_timestamp ON apk_warnings (timestamp DESC)',
            );
          }
        },
      );

  // --- LegitimacyCache helpers ---

  Future<LegitimacyCacheData?> getCachedVerdict(String packageId) {
    return (select(legitimacyCache)
          ..where((t) => t.packageId.equals(packageId)))
        .getSingleOrNull();
  }

  Future<List<LegitimacyCacheData>> getCachedVerdicts(
    List<String> packageIds,
  ) {
    if (packageIds.isEmpty) return Future.value(const []);
    return (select(legitimacyCache)
          ..where((t) => t.packageId.isIn(packageIds)))
        .get();
  }

  Future<int> upsertVerdict({
    required String packageId,
    required LegitimacyVerdict verdict,
    String? publisher,
    String? playUrl,
    String? installCountBand,
    String? signalsJson,
    required Duration ttl,
    DateTime? now,
  }) {
    final timestamp = now ?? DateTime.now();
    return into(legitimacyCache).insertOnConflictUpdate(
      LegitimacyCacheCompanion(
        packageId: Value(packageId),
        verdict: Value(verdict.storageKey),
        publisher: Value(publisher),
        playUrl: Value(playUrl),
        installCountBand: Value(installCountBand),
        signalsJson: Value(signalsJson),
        lastCheckedAt: Value(timestamp),
        ttlUntil: Value(timestamp.add(ttl)),
      ),
    );
  }

  Future<int> deleteExpired({DateTime? now}) {
    final cutoff = now ?? DateTime.now();
    return (delete(legitimacyCache)
          ..where((t) => t.ttlUntil.isSmallerThanValue(cutoff)))
        .go();
  }

  Future<int> clearAll() => delete(legitimacyCache).go();

  // --- ApkWarnings helpers ---

  Future<int> insertApkWarning({
    required String sourcePackage,
    String? senderDisplayName,
    String? detectedFilename,
    required String severity,
    bool senderInContacts = false,
    DateTime? timestamp,
  }) {
    return into(apkWarnings).insert(
      ApkWarningsCompanion(
        sourcePackage: Value(sourcePackage),
        senderDisplayName: Value(senderDisplayName),
        detectedFilename: Value(detectedFilename),
        severity: Value(severity),
        senderInContacts: Value(senderInContacts),
        timestamp: Value(timestamp ?? DateTime.now()),
      ),
    );
  }

  Future<List<ApkWarningData>> getRecentApkWarnings({int limit = 100}) {
    return (select(apkWarnings)
          ..orderBy([
            (t) => OrderingTerm(expression: t.timestamp, mode: OrderingMode.desc),
          ])
          ..limit(limit))
        .get();
  }

  Future<int> markApkWarningDismissed(int id) {
    return (update(apkWarnings)..where((t) => t.id.equals(id)))
        .write(const ApkWarningsCompanion(dismissed: Value(true)));
  }

  Future<int> deleteApkWarning(int id) {
    return (delete(apkWarnings)..where((t) => t.id.equals(id))).go();
  }

  Future<int> clearApkWarnings() => delete(apkWarnings).go();
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'apk_protection_db.sqlite'));
    return NativeDatabase.createInBackground(file);
  });
}
