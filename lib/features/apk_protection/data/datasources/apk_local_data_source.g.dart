// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'apk_local_data_source.dart';

// ignore_for_file: type=lint
class $LegitimacyCacheTable extends LegitimacyCache
    with TableInfo<$LegitimacyCacheTable, LegitimacyCacheData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LegitimacyCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packageIdMeta = const VerificationMeta(
    'packageId',
  );
  @override
  late final GeneratedColumn<String> packageId = GeneratedColumn<String>(
    'package_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verdictMeta = const VerificationMeta(
    'verdict',
  );
  @override
  late final GeneratedColumn<String> verdict = GeneratedColumn<String>(
    'verdict',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publisherMeta = const VerificationMeta(
    'publisher',
  );
  @override
  late final GeneratedColumn<String> publisher = GeneratedColumn<String>(
    'publisher',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _playUrlMeta = const VerificationMeta(
    'playUrl',
  );
  @override
  late final GeneratedColumn<String> playUrl = GeneratedColumn<String>(
    'play_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _installCountBandMeta = const VerificationMeta(
    'installCountBand',
  );
  @override
  late final GeneratedColumn<String> installCountBand = GeneratedColumn<String>(
    'install_count_band',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _signalsJsonMeta = const VerificationMeta(
    'signalsJson',
  );
  @override
  late final GeneratedColumn<String> signalsJson = GeneratedColumn<String>(
    'signals_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastCheckedAtMeta = const VerificationMeta(
    'lastCheckedAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastCheckedAt =
      GeneratedColumn<DateTime>(
        'last_checked_at',
        aliasedName,
        false,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: true,
      );
  static const VerificationMeta _ttlUntilMeta = const VerificationMeta(
    'ttlUntil',
  );
  @override
  late final GeneratedColumn<DateTime> ttlUntil = GeneratedColumn<DateTime>(
    'ttl_until',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    packageId,
    verdict,
    publisher,
    playUrl,
    installCountBand,
    signalsJson,
    lastCheckedAt,
    ttlUntil,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'legitimacy_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<LegitimacyCacheData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('package_id')) {
      context.handle(
        _packageIdMeta,
        packageId.isAcceptableOrUnknown(data['package_id']!, _packageIdMeta),
      );
    } else if (isInserting) {
      context.missing(_packageIdMeta);
    }
    if (data.containsKey('verdict')) {
      context.handle(
        _verdictMeta,
        verdict.isAcceptableOrUnknown(data['verdict']!, _verdictMeta),
      );
    } else if (isInserting) {
      context.missing(_verdictMeta);
    }
    if (data.containsKey('publisher')) {
      context.handle(
        _publisherMeta,
        publisher.isAcceptableOrUnknown(data['publisher']!, _publisherMeta),
      );
    }
    if (data.containsKey('play_url')) {
      context.handle(
        _playUrlMeta,
        playUrl.isAcceptableOrUnknown(data['play_url']!, _playUrlMeta),
      );
    }
    if (data.containsKey('install_count_band')) {
      context.handle(
        _installCountBandMeta,
        installCountBand.isAcceptableOrUnknown(
          data['install_count_band']!,
          _installCountBandMeta,
        ),
      );
    }
    if (data.containsKey('signals_json')) {
      context.handle(
        _signalsJsonMeta,
        signalsJson.isAcceptableOrUnknown(
          data['signals_json']!,
          _signalsJsonMeta,
        ),
      );
    }
    if (data.containsKey('last_checked_at')) {
      context.handle(
        _lastCheckedAtMeta,
        lastCheckedAt.isAcceptableOrUnknown(
          data['last_checked_at']!,
          _lastCheckedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_lastCheckedAtMeta);
    }
    if (data.containsKey('ttl_until')) {
      context.handle(
        _ttlUntilMeta,
        ttlUntil.isAcceptableOrUnknown(data['ttl_until']!, _ttlUntilMeta),
      );
    } else if (isInserting) {
      context.missing(_ttlUntilMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packageId};
  @override
  LegitimacyCacheData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LegitimacyCacheData(
      packageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}package_id'],
      )!,
      verdict: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}verdict'],
      )!,
      publisher: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}publisher'],
      ),
      playUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}play_url'],
      ),
      installCountBand: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}install_count_band'],
      ),
      signalsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}signals_json'],
      ),
      lastCheckedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_checked_at'],
      )!,
      ttlUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}ttl_until'],
      )!,
    );
  }

  @override
  $LegitimacyCacheTable createAlias(String alias) {
    return $LegitimacyCacheTable(attachedDatabase, alias);
  }
}

class LegitimacyCacheData extends DataClass
    implements Insertable<LegitimacyCacheData> {
  final String packageId;
  final String verdict;
  final String? publisher;
  final String? playUrl;
  final String? installCountBand;
  final String? signalsJson;
  final DateTime lastCheckedAt;
  final DateTime ttlUntil;
  const LegitimacyCacheData({
    required this.packageId,
    required this.verdict,
    this.publisher,
    this.playUrl,
    this.installCountBand,
    this.signalsJson,
    required this.lastCheckedAt,
    required this.ttlUntil,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['package_id'] = Variable<String>(packageId);
    map['verdict'] = Variable<String>(verdict);
    if (!nullToAbsent || publisher != null) {
      map['publisher'] = Variable<String>(publisher);
    }
    if (!nullToAbsent || playUrl != null) {
      map['play_url'] = Variable<String>(playUrl);
    }
    if (!nullToAbsent || installCountBand != null) {
      map['install_count_band'] = Variable<String>(installCountBand);
    }
    if (!nullToAbsent || signalsJson != null) {
      map['signals_json'] = Variable<String>(signalsJson);
    }
    map['last_checked_at'] = Variable<DateTime>(lastCheckedAt);
    map['ttl_until'] = Variable<DateTime>(ttlUntil);
    return map;
  }

  LegitimacyCacheCompanion toCompanion(bool nullToAbsent) {
    return LegitimacyCacheCompanion(
      packageId: Value(packageId),
      verdict: Value(verdict),
      publisher: publisher == null && nullToAbsent
          ? const Value.absent()
          : Value(publisher),
      playUrl: playUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(playUrl),
      installCountBand: installCountBand == null && nullToAbsent
          ? const Value.absent()
          : Value(installCountBand),
      signalsJson: signalsJson == null && nullToAbsent
          ? const Value.absent()
          : Value(signalsJson),
      lastCheckedAt: Value(lastCheckedAt),
      ttlUntil: Value(ttlUntil),
    );
  }

  factory LegitimacyCacheData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LegitimacyCacheData(
      packageId: serializer.fromJson<String>(json['packageId']),
      verdict: serializer.fromJson<String>(json['verdict']),
      publisher: serializer.fromJson<String?>(json['publisher']),
      playUrl: serializer.fromJson<String?>(json['playUrl']),
      installCountBand: serializer.fromJson<String?>(json['installCountBand']),
      signalsJson: serializer.fromJson<String?>(json['signalsJson']),
      lastCheckedAt: serializer.fromJson<DateTime>(json['lastCheckedAt']),
      ttlUntil: serializer.fromJson<DateTime>(json['ttlUntil']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'packageId': serializer.toJson<String>(packageId),
      'verdict': serializer.toJson<String>(verdict),
      'publisher': serializer.toJson<String?>(publisher),
      'playUrl': serializer.toJson<String?>(playUrl),
      'installCountBand': serializer.toJson<String?>(installCountBand),
      'signalsJson': serializer.toJson<String?>(signalsJson),
      'lastCheckedAt': serializer.toJson<DateTime>(lastCheckedAt),
      'ttlUntil': serializer.toJson<DateTime>(ttlUntil),
    };
  }

  LegitimacyCacheData copyWith({
    String? packageId,
    String? verdict,
    Value<String?> publisher = const Value.absent(),
    Value<String?> playUrl = const Value.absent(),
    Value<String?> installCountBand = const Value.absent(),
    Value<String?> signalsJson = const Value.absent(),
    DateTime? lastCheckedAt,
    DateTime? ttlUntil,
  }) => LegitimacyCacheData(
    packageId: packageId ?? this.packageId,
    verdict: verdict ?? this.verdict,
    publisher: publisher.present ? publisher.value : this.publisher,
    playUrl: playUrl.present ? playUrl.value : this.playUrl,
    installCountBand: installCountBand.present
        ? installCountBand.value
        : this.installCountBand,
    signalsJson: signalsJson.present ? signalsJson.value : this.signalsJson,
    lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    ttlUntil: ttlUntil ?? this.ttlUntil,
  );
  LegitimacyCacheData copyWithCompanion(LegitimacyCacheCompanion data) {
    return LegitimacyCacheData(
      packageId: data.packageId.present ? data.packageId.value : this.packageId,
      verdict: data.verdict.present ? data.verdict.value : this.verdict,
      publisher: data.publisher.present ? data.publisher.value : this.publisher,
      playUrl: data.playUrl.present ? data.playUrl.value : this.playUrl,
      installCountBand: data.installCountBand.present
          ? data.installCountBand.value
          : this.installCountBand,
      signalsJson: data.signalsJson.present
          ? data.signalsJson.value
          : this.signalsJson,
      lastCheckedAt: data.lastCheckedAt.present
          ? data.lastCheckedAt.value
          : this.lastCheckedAt,
      ttlUntil: data.ttlUntil.present ? data.ttlUntil.value : this.ttlUntil,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LegitimacyCacheData(')
          ..write('packageId: $packageId, ')
          ..write('verdict: $verdict, ')
          ..write('publisher: $publisher, ')
          ..write('playUrl: $playUrl, ')
          ..write('installCountBand: $installCountBand, ')
          ..write('signalsJson: $signalsJson, ')
          ..write('lastCheckedAt: $lastCheckedAt, ')
          ..write('ttlUntil: $ttlUntil')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    packageId,
    verdict,
    publisher,
    playUrl,
    installCountBand,
    signalsJson,
    lastCheckedAt,
    ttlUntil,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LegitimacyCacheData &&
          other.packageId == this.packageId &&
          other.verdict == this.verdict &&
          other.publisher == this.publisher &&
          other.playUrl == this.playUrl &&
          other.installCountBand == this.installCountBand &&
          other.signalsJson == this.signalsJson &&
          other.lastCheckedAt == this.lastCheckedAt &&
          other.ttlUntil == this.ttlUntil);
}

class LegitimacyCacheCompanion extends UpdateCompanion<LegitimacyCacheData> {
  final Value<String> packageId;
  final Value<String> verdict;
  final Value<String?> publisher;
  final Value<String?> playUrl;
  final Value<String?> installCountBand;
  final Value<String?> signalsJson;
  final Value<DateTime> lastCheckedAt;
  final Value<DateTime> ttlUntil;
  final Value<int> rowid;
  const LegitimacyCacheCompanion({
    this.packageId = const Value.absent(),
    this.verdict = const Value.absent(),
    this.publisher = const Value.absent(),
    this.playUrl = const Value.absent(),
    this.installCountBand = const Value.absent(),
    this.signalsJson = const Value.absent(),
    this.lastCheckedAt = const Value.absent(),
    this.ttlUntil = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LegitimacyCacheCompanion.insert({
    required String packageId,
    required String verdict,
    this.publisher = const Value.absent(),
    this.playUrl = const Value.absent(),
    this.installCountBand = const Value.absent(),
    this.signalsJson = const Value.absent(),
    required DateTime lastCheckedAt,
    required DateTime ttlUntil,
    this.rowid = const Value.absent(),
  }) : packageId = Value(packageId),
       verdict = Value(verdict),
       lastCheckedAt = Value(lastCheckedAt),
       ttlUntil = Value(ttlUntil);
  static Insertable<LegitimacyCacheData> custom({
    Expression<String>? packageId,
    Expression<String>? verdict,
    Expression<String>? publisher,
    Expression<String>? playUrl,
    Expression<String>? installCountBand,
    Expression<String>? signalsJson,
    Expression<DateTime>? lastCheckedAt,
    Expression<DateTime>? ttlUntil,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packageId != null) 'package_id': packageId,
      if (verdict != null) 'verdict': verdict,
      if (publisher != null) 'publisher': publisher,
      if (playUrl != null) 'play_url': playUrl,
      if (installCountBand != null) 'install_count_band': installCountBand,
      if (signalsJson != null) 'signals_json': signalsJson,
      if (lastCheckedAt != null) 'last_checked_at': lastCheckedAt,
      if (ttlUntil != null) 'ttl_until': ttlUntil,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LegitimacyCacheCompanion copyWith({
    Value<String>? packageId,
    Value<String>? verdict,
    Value<String?>? publisher,
    Value<String?>? playUrl,
    Value<String?>? installCountBand,
    Value<String?>? signalsJson,
    Value<DateTime>? lastCheckedAt,
    Value<DateTime>? ttlUntil,
    Value<int>? rowid,
  }) {
    return LegitimacyCacheCompanion(
      packageId: packageId ?? this.packageId,
      verdict: verdict ?? this.verdict,
      publisher: publisher ?? this.publisher,
      playUrl: playUrl ?? this.playUrl,
      installCountBand: installCountBand ?? this.installCountBand,
      signalsJson: signalsJson ?? this.signalsJson,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
      ttlUntil: ttlUntil ?? this.ttlUntil,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packageId.present) {
      map['package_id'] = Variable<String>(packageId.value);
    }
    if (verdict.present) {
      map['verdict'] = Variable<String>(verdict.value);
    }
    if (publisher.present) {
      map['publisher'] = Variable<String>(publisher.value);
    }
    if (playUrl.present) {
      map['play_url'] = Variable<String>(playUrl.value);
    }
    if (installCountBand.present) {
      map['install_count_band'] = Variable<String>(installCountBand.value);
    }
    if (signalsJson.present) {
      map['signals_json'] = Variable<String>(signalsJson.value);
    }
    if (lastCheckedAt.present) {
      map['last_checked_at'] = Variable<DateTime>(lastCheckedAt.value);
    }
    if (ttlUntil.present) {
      map['ttl_until'] = Variable<DateTime>(ttlUntil.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('LegitimacyCacheCompanion(')
          ..write('packageId: $packageId, ')
          ..write('verdict: $verdict, ')
          ..write('publisher: $publisher, ')
          ..write('playUrl: $playUrl, ')
          ..write('installCountBand: $installCountBand, ')
          ..write('signalsJson: $signalsJson, ')
          ..write('lastCheckedAt: $lastCheckedAt, ')
          ..write('ttlUntil: $ttlUntil, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ApkWarningsTable extends ApkWarnings
    with TableInfo<$ApkWarningsTable, ApkWarningData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ApkWarningsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _sourcePackageMeta = const VerificationMeta(
    'sourcePackage',
  );
  @override
  late final GeneratedColumn<String> sourcePackage = GeneratedColumn<String>(
    'source_package',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderDisplayNameMeta = const VerificationMeta(
    'senderDisplayName',
  );
  @override
  late final GeneratedColumn<String> senderDisplayName =
      GeneratedColumn<String>(
        'sender_display_name',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _detectedFilenameMeta = const VerificationMeta(
    'detectedFilename',
  );
  @override
  late final GeneratedColumn<String> detectedFilename = GeneratedColumn<String>(
    'detected_filename',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _severityMeta = const VerificationMeta(
    'severity',
  );
  @override
  late final GeneratedColumn<String> severity = GeneratedColumn<String>(
    'severity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _senderInContactsMeta = const VerificationMeta(
    'senderInContacts',
  );
  @override
  late final GeneratedColumn<bool> senderInContacts = GeneratedColumn<bool>(
    'sender_in_contacts',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sender_in_contacts" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _timestampMeta = const VerificationMeta(
    'timestamp',
  );
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
    'timestamp',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dismissedMeta = const VerificationMeta(
    'dismissed',
  );
  @override
  late final GeneratedColumn<bool> dismissed = GeneratedColumn<bool>(
    'dismissed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dismissed" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sourcePackage,
    senderDisplayName,
    detectedFilename,
    severity,
    senderInContacts,
    timestamp,
    dismissed,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'apk_warnings';
  @override
  VerificationContext validateIntegrity(
    Insertable<ApkWarningData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('source_package')) {
      context.handle(
        _sourcePackageMeta,
        sourcePackage.isAcceptableOrUnknown(
          data['source_package']!,
          _sourcePackageMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sourcePackageMeta);
    }
    if (data.containsKey('sender_display_name')) {
      context.handle(
        _senderDisplayNameMeta,
        senderDisplayName.isAcceptableOrUnknown(
          data['sender_display_name']!,
          _senderDisplayNameMeta,
        ),
      );
    }
    if (data.containsKey('detected_filename')) {
      context.handle(
        _detectedFilenameMeta,
        detectedFilename.isAcceptableOrUnknown(
          data['detected_filename']!,
          _detectedFilenameMeta,
        ),
      );
    }
    if (data.containsKey('severity')) {
      context.handle(
        _severityMeta,
        severity.isAcceptableOrUnknown(data['severity']!, _severityMeta),
      );
    } else if (isInserting) {
      context.missing(_severityMeta);
    }
    if (data.containsKey('sender_in_contacts')) {
      context.handle(
        _senderInContactsMeta,
        senderInContacts.isAcceptableOrUnknown(
          data['sender_in_contacts']!,
          _senderInContactsMeta,
        ),
      );
    }
    if (data.containsKey('timestamp')) {
      context.handle(
        _timestampMeta,
        timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta),
      );
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('dismissed')) {
      context.handle(
        _dismissedMeta,
        dismissed.isAcceptableOrUnknown(data['dismissed']!, _dismissedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ApkWarningData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ApkWarningData(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      sourcePackage: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source_package'],
      )!,
      senderDisplayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sender_display_name'],
      ),
      detectedFilename: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}detected_filename'],
      ),
      severity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}severity'],
      )!,
      senderInContacts: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sender_in_contacts'],
      )!,
      timestamp: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp'],
      )!,
      dismissed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dismissed'],
      )!,
    );
  }

  @override
  $ApkWarningsTable createAlias(String alias) {
    return $ApkWarningsTable(attachedDatabase, alias);
  }
}

class ApkWarningData extends DataClass implements Insertable<ApkWarningData> {
  final int id;
  final String sourcePackage;
  final String? senderDisplayName;
  final String? detectedFilename;
  final String severity;
  final bool senderInContacts;
  final DateTime timestamp;
  final bool dismissed;
  const ApkWarningData({
    required this.id,
    required this.sourcePackage,
    this.senderDisplayName,
    this.detectedFilename,
    required this.severity,
    required this.senderInContacts,
    required this.timestamp,
    required this.dismissed,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['source_package'] = Variable<String>(sourcePackage);
    if (!nullToAbsent || senderDisplayName != null) {
      map['sender_display_name'] = Variable<String>(senderDisplayName);
    }
    if (!nullToAbsent || detectedFilename != null) {
      map['detected_filename'] = Variable<String>(detectedFilename);
    }
    map['severity'] = Variable<String>(severity);
    map['sender_in_contacts'] = Variable<bool>(senderInContacts);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['dismissed'] = Variable<bool>(dismissed);
    return map;
  }

  ApkWarningsCompanion toCompanion(bool nullToAbsent) {
    return ApkWarningsCompanion(
      id: Value(id),
      sourcePackage: Value(sourcePackage),
      senderDisplayName: senderDisplayName == null && nullToAbsent
          ? const Value.absent()
          : Value(senderDisplayName),
      detectedFilename: detectedFilename == null && nullToAbsent
          ? const Value.absent()
          : Value(detectedFilename),
      severity: Value(severity),
      senderInContacts: Value(senderInContacts),
      timestamp: Value(timestamp),
      dismissed: Value(dismissed),
    );
  }

  factory ApkWarningData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ApkWarningData(
      id: serializer.fromJson<int>(json['id']),
      sourcePackage: serializer.fromJson<String>(json['sourcePackage']),
      senderDisplayName: serializer.fromJson<String?>(
        json['senderDisplayName'],
      ),
      detectedFilename: serializer.fromJson<String?>(json['detectedFilename']),
      severity: serializer.fromJson<String>(json['severity']),
      senderInContacts: serializer.fromJson<bool>(json['senderInContacts']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      dismissed: serializer.fromJson<bool>(json['dismissed']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'sourcePackage': serializer.toJson<String>(sourcePackage),
      'senderDisplayName': serializer.toJson<String?>(senderDisplayName),
      'detectedFilename': serializer.toJson<String?>(detectedFilename),
      'severity': serializer.toJson<String>(severity),
      'senderInContacts': serializer.toJson<bool>(senderInContacts),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'dismissed': serializer.toJson<bool>(dismissed),
    };
  }

  ApkWarningData copyWith({
    int? id,
    String? sourcePackage,
    Value<String?> senderDisplayName = const Value.absent(),
    Value<String?> detectedFilename = const Value.absent(),
    String? severity,
    bool? senderInContacts,
    DateTime? timestamp,
    bool? dismissed,
  }) => ApkWarningData(
    id: id ?? this.id,
    sourcePackage: sourcePackage ?? this.sourcePackage,
    senderDisplayName: senderDisplayName.present
        ? senderDisplayName.value
        : this.senderDisplayName,
    detectedFilename: detectedFilename.present
        ? detectedFilename.value
        : this.detectedFilename,
    severity: severity ?? this.severity,
    senderInContacts: senderInContacts ?? this.senderInContacts,
    timestamp: timestamp ?? this.timestamp,
    dismissed: dismissed ?? this.dismissed,
  );
  ApkWarningData copyWithCompanion(ApkWarningsCompanion data) {
    return ApkWarningData(
      id: data.id.present ? data.id.value : this.id,
      sourcePackage: data.sourcePackage.present
          ? data.sourcePackage.value
          : this.sourcePackage,
      senderDisplayName: data.senderDisplayName.present
          ? data.senderDisplayName.value
          : this.senderDisplayName,
      detectedFilename: data.detectedFilename.present
          ? data.detectedFilename.value
          : this.detectedFilename,
      severity: data.severity.present ? data.severity.value : this.severity,
      senderInContacts: data.senderInContacts.present
          ? data.senderInContacts.value
          : this.senderInContacts,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      dismissed: data.dismissed.present ? data.dismissed.value : this.dismissed,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ApkWarningData(')
          ..write('id: $id, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('senderDisplayName: $senderDisplayName, ')
          ..write('detectedFilename: $detectedFilename, ')
          ..write('severity: $severity, ')
          ..write('senderInContacts: $senderInContacts, ')
          ..write('timestamp: $timestamp, ')
          ..write('dismissed: $dismissed')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sourcePackage,
    senderDisplayName,
    detectedFilename,
    severity,
    senderInContacts,
    timestamp,
    dismissed,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ApkWarningData &&
          other.id == this.id &&
          other.sourcePackage == this.sourcePackage &&
          other.senderDisplayName == this.senderDisplayName &&
          other.detectedFilename == this.detectedFilename &&
          other.severity == this.severity &&
          other.senderInContacts == this.senderInContacts &&
          other.timestamp == this.timestamp &&
          other.dismissed == this.dismissed);
}

class ApkWarningsCompanion extends UpdateCompanion<ApkWarningData> {
  final Value<int> id;
  final Value<String> sourcePackage;
  final Value<String?> senderDisplayName;
  final Value<String?> detectedFilename;
  final Value<String> severity;
  final Value<bool> senderInContacts;
  final Value<DateTime> timestamp;
  final Value<bool> dismissed;
  const ApkWarningsCompanion({
    this.id = const Value.absent(),
    this.sourcePackage = const Value.absent(),
    this.senderDisplayName = const Value.absent(),
    this.detectedFilename = const Value.absent(),
    this.severity = const Value.absent(),
    this.senderInContacts = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.dismissed = const Value.absent(),
  });
  ApkWarningsCompanion.insert({
    this.id = const Value.absent(),
    required String sourcePackage,
    this.senderDisplayName = const Value.absent(),
    this.detectedFilename = const Value.absent(),
    required String severity,
    this.senderInContacts = const Value.absent(),
    required DateTime timestamp,
    this.dismissed = const Value.absent(),
  }) : sourcePackage = Value(sourcePackage),
       severity = Value(severity),
       timestamp = Value(timestamp);
  static Insertable<ApkWarningData> custom({
    Expression<int>? id,
    Expression<String>? sourcePackage,
    Expression<String>? senderDisplayName,
    Expression<String>? detectedFilename,
    Expression<String>? severity,
    Expression<bool>? senderInContacts,
    Expression<DateTime>? timestamp,
    Expression<bool>? dismissed,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sourcePackage != null) 'source_package': sourcePackage,
      if (senderDisplayName != null) 'sender_display_name': senderDisplayName,
      if (detectedFilename != null) 'detected_filename': detectedFilename,
      if (severity != null) 'severity': severity,
      if (senderInContacts != null) 'sender_in_contacts': senderInContacts,
      if (timestamp != null) 'timestamp': timestamp,
      if (dismissed != null) 'dismissed': dismissed,
    });
  }

  ApkWarningsCompanion copyWith({
    Value<int>? id,
    Value<String>? sourcePackage,
    Value<String?>? senderDisplayName,
    Value<String?>? detectedFilename,
    Value<String>? severity,
    Value<bool>? senderInContacts,
    Value<DateTime>? timestamp,
    Value<bool>? dismissed,
  }) {
    return ApkWarningsCompanion(
      id: id ?? this.id,
      sourcePackage: sourcePackage ?? this.sourcePackage,
      senderDisplayName: senderDisplayName ?? this.senderDisplayName,
      detectedFilename: detectedFilename ?? this.detectedFilename,
      severity: severity ?? this.severity,
      senderInContacts: senderInContacts ?? this.senderInContacts,
      timestamp: timestamp ?? this.timestamp,
      dismissed: dismissed ?? this.dismissed,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (sourcePackage.present) {
      map['source_package'] = Variable<String>(sourcePackage.value);
    }
    if (senderDisplayName.present) {
      map['sender_display_name'] = Variable<String>(senderDisplayName.value);
    }
    if (detectedFilename.present) {
      map['detected_filename'] = Variable<String>(detectedFilename.value);
    }
    if (severity.present) {
      map['severity'] = Variable<String>(severity.value);
    }
    if (senderInContacts.present) {
      map['sender_in_contacts'] = Variable<bool>(senderInContacts.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
    }
    if (dismissed.present) {
      map['dismissed'] = Variable<bool>(dismissed.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ApkWarningsCompanion(')
          ..write('id: $id, ')
          ..write('sourcePackage: $sourcePackage, ')
          ..write('senderDisplayName: $senderDisplayName, ')
          ..write('detectedFilename: $detectedFilename, ')
          ..write('severity: $severity, ')
          ..write('senderInContacts: $senderInContacts, ')
          ..write('timestamp: $timestamp, ')
          ..write('dismissed: $dismissed')
          ..write(')'))
        .toString();
  }
}

abstract class _$ApkProtectionDatabase extends GeneratedDatabase {
  _$ApkProtectionDatabase(QueryExecutor e) : super(e);
  $ApkProtectionDatabaseManager get managers =>
      $ApkProtectionDatabaseManager(this);
  late final $LegitimacyCacheTable legitimacyCache = $LegitimacyCacheTable(
    this,
  );
  late final $ApkWarningsTable apkWarnings = $ApkWarningsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    legitimacyCache,
    apkWarnings,
  ];
}

typedef $$LegitimacyCacheTableCreateCompanionBuilder =
    LegitimacyCacheCompanion Function({
      required String packageId,
      required String verdict,
      Value<String?> publisher,
      Value<String?> playUrl,
      Value<String?> installCountBand,
      Value<String?> signalsJson,
      required DateTime lastCheckedAt,
      required DateTime ttlUntil,
      Value<int> rowid,
    });
typedef $$LegitimacyCacheTableUpdateCompanionBuilder =
    LegitimacyCacheCompanion Function({
      Value<String> packageId,
      Value<String> verdict,
      Value<String?> publisher,
      Value<String?> playUrl,
      Value<String?> installCountBand,
      Value<String?> signalsJson,
      Value<DateTime> lastCheckedAt,
      Value<DateTime> ttlUntil,
      Value<int> rowid,
    });

class $$LegitimacyCacheTableFilterComposer
    extends Composer<_$ApkProtectionDatabase, $LegitimacyCacheTable> {
  $$LegitimacyCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get playUrl => $composableBuilder(
    column: $table.playUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get installCountBand => $composableBuilder(
    column: $table.installCountBand,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get signalsJson => $composableBuilder(
    column: $table.signalsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastCheckedAt => $composableBuilder(
    column: $table.lastCheckedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get ttlUntil => $composableBuilder(
    column: $table.ttlUntil,
    builder: (column) => ColumnFilters(column),
  );
}

class $$LegitimacyCacheTableOrderingComposer
    extends Composer<_$ApkProtectionDatabase, $LegitimacyCacheTable> {
  $$LegitimacyCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packageId => $composableBuilder(
    column: $table.packageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get verdict => $composableBuilder(
    column: $table.verdict,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publisher => $composableBuilder(
    column: $table.publisher,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get playUrl => $composableBuilder(
    column: $table.playUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get installCountBand => $composableBuilder(
    column: $table.installCountBand,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get signalsJson => $composableBuilder(
    column: $table.signalsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastCheckedAt => $composableBuilder(
    column: $table.lastCheckedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get ttlUntil => $composableBuilder(
    column: $table.ttlUntil,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$LegitimacyCacheTableAnnotationComposer
    extends Composer<_$ApkProtectionDatabase, $LegitimacyCacheTable> {
  $$LegitimacyCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packageId =>
      $composableBuilder(column: $table.packageId, builder: (column) => column);

  GeneratedColumn<String> get verdict =>
      $composableBuilder(column: $table.verdict, builder: (column) => column);

  GeneratedColumn<String> get publisher =>
      $composableBuilder(column: $table.publisher, builder: (column) => column);

  GeneratedColumn<String> get playUrl =>
      $composableBuilder(column: $table.playUrl, builder: (column) => column);

  GeneratedColumn<String> get installCountBand => $composableBuilder(
    column: $table.installCountBand,
    builder: (column) => column,
  );

  GeneratedColumn<String> get signalsJson => $composableBuilder(
    column: $table.signalsJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastCheckedAt => $composableBuilder(
    column: $table.lastCheckedAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get ttlUntil =>
      $composableBuilder(column: $table.ttlUntil, builder: (column) => column);
}

class $$LegitimacyCacheTableTableManager
    extends
        RootTableManager<
          _$ApkProtectionDatabase,
          $LegitimacyCacheTable,
          LegitimacyCacheData,
          $$LegitimacyCacheTableFilterComposer,
          $$LegitimacyCacheTableOrderingComposer,
          $$LegitimacyCacheTableAnnotationComposer,
          $$LegitimacyCacheTableCreateCompanionBuilder,
          $$LegitimacyCacheTableUpdateCompanionBuilder,
          (
            LegitimacyCacheData,
            BaseReferences<
              _$ApkProtectionDatabase,
              $LegitimacyCacheTable,
              LegitimacyCacheData
            >,
          ),
          LegitimacyCacheData,
          PrefetchHooks Function()
        > {
  $$LegitimacyCacheTableTableManager(
    _$ApkProtectionDatabase db,
    $LegitimacyCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LegitimacyCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LegitimacyCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LegitimacyCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> packageId = const Value.absent(),
                Value<String> verdict = const Value.absent(),
                Value<String?> publisher = const Value.absent(),
                Value<String?> playUrl = const Value.absent(),
                Value<String?> installCountBand = const Value.absent(),
                Value<String?> signalsJson = const Value.absent(),
                Value<DateTime> lastCheckedAt = const Value.absent(),
                Value<DateTime> ttlUntil = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => LegitimacyCacheCompanion(
                packageId: packageId,
                verdict: verdict,
                publisher: publisher,
                playUrl: playUrl,
                installCountBand: installCountBand,
                signalsJson: signalsJson,
                lastCheckedAt: lastCheckedAt,
                ttlUntil: ttlUntil,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String packageId,
                required String verdict,
                Value<String?> publisher = const Value.absent(),
                Value<String?> playUrl = const Value.absent(),
                Value<String?> installCountBand = const Value.absent(),
                Value<String?> signalsJson = const Value.absent(),
                required DateTime lastCheckedAt,
                required DateTime ttlUntil,
                Value<int> rowid = const Value.absent(),
              }) => LegitimacyCacheCompanion.insert(
                packageId: packageId,
                verdict: verdict,
                publisher: publisher,
                playUrl: playUrl,
                installCountBand: installCountBand,
                signalsJson: signalsJson,
                lastCheckedAt: lastCheckedAt,
                ttlUntil: ttlUntil,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$LegitimacyCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$ApkProtectionDatabase,
      $LegitimacyCacheTable,
      LegitimacyCacheData,
      $$LegitimacyCacheTableFilterComposer,
      $$LegitimacyCacheTableOrderingComposer,
      $$LegitimacyCacheTableAnnotationComposer,
      $$LegitimacyCacheTableCreateCompanionBuilder,
      $$LegitimacyCacheTableUpdateCompanionBuilder,
      (
        LegitimacyCacheData,
        BaseReferences<
          _$ApkProtectionDatabase,
          $LegitimacyCacheTable,
          LegitimacyCacheData
        >,
      ),
      LegitimacyCacheData,
      PrefetchHooks Function()
    >;
typedef $$ApkWarningsTableCreateCompanionBuilder =
    ApkWarningsCompanion Function({
      Value<int> id,
      required String sourcePackage,
      Value<String?> senderDisplayName,
      Value<String?> detectedFilename,
      required String severity,
      Value<bool> senderInContacts,
      required DateTime timestamp,
      Value<bool> dismissed,
    });
typedef $$ApkWarningsTableUpdateCompanionBuilder =
    ApkWarningsCompanion Function({
      Value<int> id,
      Value<String> sourcePackage,
      Value<String?> senderDisplayName,
      Value<String?> detectedFilename,
      Value<String> severity,
      Value<bool> senderInContacts,
      Value<DateTime> timestamp,
      Value<bool> dismissed,
    });

class $$ApkWarningsTableFilterComposer
    extends Composer<_$ApkProtectionDatabase, $ApkWarningsTable> {
  $$ApkWarningsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get senderDisplayName => $composableBuilder(
    column: $table.senderDisplayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get detectedFilename => $composableBuilder(
    column: $table.detectedFilename,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get senderInContacts => $composableBuilder(
    column: $table.senderInContacts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dismissed => $composableBuilder(
    column: $table.dismissed,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ApkWarningsTableOrderingComposer
    extends Composer<_$ApkProtectionDatabase, $ApkWarningsTable> {
  $$ApkWarningsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get senderDisplayName => $composableBuilder(
    column: $table.senderDisplayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get detectedFilename => $composableBuilder(
    column: $table.detectedFilename,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get severity => $composableBuilder(
    column: $table.severity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get senderInContacts => $composableBuilder(
    column: $table.senderInContacts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
    column: $table.timestamp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dismissed => $composableBuilder(
    column: $table.dismissed,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ApkWarningsTableAnnotationComposer
    extends Composer<_$ApkProtectionDatabase, $ApkWarningsTable> {
  $$ApkWarningsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sourcePackage => $composableBuilder(
    column: $table.sourcePackage,
    builder: (column) => column,
  );

  GeneratedColumn<String> get senderDisplayName => $composableBuilder(
    column: $table.senderDisplayName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get detectedFilename => $composableBuilder(
    column: $table.detectedFilename,
    builder: (column) => column,
  );

  GeneratedColumn<String> get severity =>
      $composableBuilder(column: $table.severity, builder: (column) => column);

  GeneratedColumn<bool> get senderInContacts => $composableBuilder(
    column: $table.senderInContacts,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<bool> get dismissed =>
      $composableBuilder(column: $table.dismissed, builder: (column) => column);
}

class $$ApkWarningsTableTableManager
    extends
        RootTableManager<
          _$ApkProtectionDatabase,
          $ApkWarningsTable,
          ApkWarningData,
          $$ApkWarningsTableFilterComposer,
          $$ApkWarningsTableOrderingComposer,
          $$ApkWarningsTableAnnotationComposer,
          $$ApkWarningsTableCreateCompanionBuilder,
          $$ApkWarningsTableUpdateCompanionBuilder,
          (
            ApkWarningData,
            BaseReferences<
              _$ApkProtectionDatabase,
              $ApkWarningsTable,
              ApkWarningData
            >,
          ),
          ApkWarningData,
          PrefetchHooks Function()
        > {
  $$ApkWarningsTableTableManager(
    _$ApkProtectionDatabase db,
    $ApkWarningsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ApkWarningsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ApkWarningsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ApkWarningsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> sourcePackage = const Value.absent(),
                Value<String?> senderDisplayName = const Value.absent(),
                Value<String?> detectedFilename = const Value.absent(),
                Value<String> severity = const Value.absent(),
                Value<bool> senderInContacts = const Value.absent(),
                Value<DateTime> timestamp = const Value.absent(),
                Value<bool> dismissed = const Value.absent(),
              }) => ApkWarningsCompanion(
                id: id,
                sourcePackage: sourcePackage,
                senderDisplayName: senderDisplayName,
                detectedFilename: detectedFilename,
                severity: severity,
                senderInContacts: senderInContacts,
                timestamp: timestamp,
                dismissed: dismissed,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String sourcePackage,
                Value<String?> senderDisplayName = const Value.absent(),
                Value<String?> detectedFilename = const Value.absent(),
                required String severity,
                Value<bool> senderInContacts = const Value.absent(),
                required DateTime timestamp,
                Value<bool> dismissed = const Value.absent(),
              }) => ApkWarningsCompanion.insert(
                id: id,
                sourcePackage: sourcePackage,
                senderDisplayName: senderDisplayName,
                detectedFilename: detectedFilename,
                severity: severity,
                senderInContacts: senderInContacts,
                timestamp: timestamp,
                dismissed: dismissed,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ApkWarningsTableProcessedTableManager =
    ProcessedTableManager<
      _$ApkProtectionDatabase,
      $ApkWarningsTable,
      ApkWarningData,
      $$ApkWarningsTableFilterComposer,
      $$ApkWarningsTableOrderingComposer,
      $$ApkWarningsTableAnnotationComposer,
      $$ApkWarningsTableCreateCompanionBuilder,
      $$ApkWarningsTableUpdateCompanionBuilder,
      (
        ApkWarningData,
        BaseReferences<
          _$ApkProtectionDatabase,
          $ApkWarningsTable,
          ApkWarningData
        >,
      ),
      ApkWarningData,
      PrefetchHooks Function()
    >;

class $ApkProtectionDatabaseManager {
  final _$ApkProtectionDatabase _db;
  $ApkProtectionDatabaseManager(this._db);
  $$LegitimacyCacheTableTableManager get legitimacyCache =>
      $$LegitimacyCacheTableTableManager(_db, _db.legitimacyCache);
  $$ApkWarningsTableTableManager get apkWarnings =>
      $$ApkWarningsTableTableManager(_db, _db.apkWarnings);
}
