// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'khushu_database.dart';

// ignore_for_file: type=lint
class $PrayerTimesProfilesTable extends PrayerTimesProfiles
    with TableInfo<$PrayerTimesProfilesTable, StoredProfile> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PrayerTimesProfilesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<DateTime> savedAt = GeneratedColumn<DateTime>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload, savedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'prayer_times_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredProfile> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredProfile map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredProfile(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}saved_at'],
      )!,
    );
  }

  @override
  $PrayerTimesProfilesTable createAlias(String alias) {
    return $PrayerTimesProfilesTable(attachedDatabase, alias);
  }
}

class StoredProfile extends DataClass implements Insertable<StoredProfile> {
  /// Always [KhushuDatabase.activeProfileId]; v1 has one profile per device.
  final int id;
  final String payload;
  final DateTime savedAt;
  const StoredProfile({
    required this.id,
    required this.payload,
    required this.savedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['payload'] = Variable<String>(payload);
    map['saved_at'] = Variable<DateTime>(savedAt);
    return map;
  }

  PrayerTimesProfilesCompanion toCompanion(bool nullToAbsent) {
    return PrayerTimesProfilesCompanion(
      id: Value(id),
      payload: Value(payload),
      savedAt: Value(savedAt),
    );
  }

  factory StoredProfile.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredProfile(
      id: serializer.fromJson<int>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'payload': serializer.toJson<String>(payload),
      'savedAt': serializer.toJson<DateTime>(savedAt),
    };
  }

  StoredProfile copyWith({int? id, String? payload, DateTime? savedAt}) =>
      StoredProfile(
        id: id ?? this.id,
        payload: payload ?? this.payload,
        savedAt: savedAt ?? this.savedAt,
      );
  StoredProfile copyWithCompanion(PrayerTimesProfilesCompanion data) {
    return StoredProfile(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredProfile(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload, savedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredProfile &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.savedAt == this.savedAt);
}

class PrayerTimesProfilesCompanion extends UpdateCompanion<StoredProfile> {
  final Value<int> id;
  final Value<String> payload;
  final Value<DateTime> savedAt;
  const PrayerTimesProfilesCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.savedAt = const Value.absent(),
  });
  PrayerTimesProfilesCompanion.insert({
    this.id = const Value.absent(),
    required String payload,
    required DateTime savedAt,
  }) : payload = Value(payload),
       savedAt = Value(savedAt);
  static Insertable<StoredProfile> custom({
    Expression<int>? id,
    Expression<String>? payload,
    Expression<DateTime>? savedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (savedAt != null) 'saved_at': savedAt,
    });
  }

  PrayerTimesProfilesCompanion copyWith({
    Value<int>? id,
    Value<String>? payload,
    Value<DateTime>? savedAt,
  }) {
    return PrayerTimesProfilesCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      savedAt: savedAt ?? this.savedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<DateTime>(savedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PrayerTimesProfilesCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }
}

class $ActionPlansTable extends ActionPlans
    with TableInfo<$ActionPlansTable, StoredActionPlan> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ActionPlansTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _savedAtMeta = const VerificationMeta(
    'savedAt',
  );
  @override
  late final GeneratedColumn<DateTime> savedAt = GeneratedColumn<DateTime>(
    'saved_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, payload, savedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'action_plans';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredActionPlan> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('saved_at')) {
      context.handle(
        _savedAtMeta,
        savedAt.isAcceptableOrUnknown(data['saved_at']!, _savedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_savedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredActionPlan map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredActionPlan(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
      savedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}saved_at'],
      )!,
    );
  }

  @override
  $ActionPlansTable createAlias(String alias) {
    return $ActionPlansTable(attachedDatabase, alias);
  }
}

class StoredActionPlan extends DataClass
    implements Insertable<StoredActionPlan> {
  /// Always [KhushuDatabase.activePlanId].
  final int id;
  final String payload;
  final DateTime savedAt;
  const StoredActionPlan({
    required this.id,
    required this.payload,
    required this.savedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['payload'] = Variable<String>(payload);
    map['saved_at'] = Variable<DateTime>(savedAt);
    return map;
  }

  ActionPlansCompanion toCompanion(bool nullToAbsent) {
    return ActionPlansCompanion(
      id: Value(id),
      payload: Value(payload),
      savedAt: Value(savedAt),
    );
  }

  factory StoredActionPlan.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredActionPlan(
      id: serializer.fromJson<int>(json['id']),
      payload: serializer.fromJson<String>(json['payload']),
      savedAt: serializer.fromJson<DateTime>(json['savedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'payload': serializer.toJson<String>(payload),
      'savedAt': serializer.toJson<DateTime>(savedAt),
    };
  }

  StoredActionPlan copyWith({int? id, String? payload, DateTime? savedAt}) =>
      StoredActionPlan(
        id: id ?? this.id,
        payload: payload ?? this.payload,
        savedAt: savedAt ?? this.savedAt,
      );
  StoredActionPlan copyWithCompanion(ActionPlansCompanion data) {
    return StoredActionPlan(
      id: data.id.present ? data.id.value : this.id,
      payload: data.payload.present ? data.payload.value : this.payload,
      savedAt: data.savedAt.present ? data.savedAt.value : this.savedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredActionPlan(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, payload, savedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredActionPlan &&
          other.id == this.id &&
          other.payload == this.payload &&
          other.savedAt == this.savedAt);
}

class ActionPlansCompanion extends UpdateCompanion<StoredActionPlan> {
  final Value<int> id;
  final Value<String> payload;
  final Value<DateTime> savedAt;
  const ActionPlansCompanion({
    this.id = const Value.absent(),
    this.payload = const Value.absent(),
    this.savedAt = const Value.absent(),
  });
  ActionPlansCompanion.insert({
    this.id = const Value.absent(),
    required String payload,
    required DateTime savedAt,
  }) : payload = Value(payload),
       savedAt = Value(savedAt);
  static Insertable<StoredActionPlan> custom({
    Expression<int>? id,
    Expression<String>? payload,
    Expression<DateTime>? savedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (payload != null) 'payload': payload,
      if (savedAt != null) 'saved_at': savedAt,
    });
  }

  ActionPlansCompanion copyWith({
    Value<int>? id,
    Value<String>? payload,
    Value<DateTime>? savedAt,
  }) {
    return ActionPlansCompanion(
      id: id ?? this.id,
      payload: payload ?? this.payload,
      savedAt: savedAt ?? this.savedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (savedAt.present) {
      map['saved_at'] = Variable<DateTime>(savedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ActionPlansCompanion(')
          ..write('id: $id, ')
          ..write('payload: $payload, ')
          ..write('savedAt: $savedAt')
          ..write(')'))
        .toString();
  }
}

class $OccurrenceSnapshotsTable extends OccurrenceSnapshots
    with TableInfo<$OccurrenceSnapshotsTable, StoredOccurrenceSnapshot> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OccurrenceSnapshotsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prayerMeta = const VerificationMeta('prayer');
  @override
  late final GeneratedColumn<String> prayer = GeneratedColumn<String>(
    'prayer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localDateMeta = const VerificationMeta(
    'localDate',
  );
  @override
  late final GeneratedColumn<String> localDate = GeneratedColumn<String>(
    'local_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, prayer, localDate, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'occurrence_snapshots';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredOccurrenceSnapshot> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('prayer')) {
      context.handle(
        _prayerMeta,
        prayer.isAcceptableOrUnknown(data['prayer']!, _prayerMeta),
      );
    } else if (isInserting) {
      context.missing(_prayerMeta);
    }
    if (data.containsKey('local_date')) {
      context.handle(
        _localDateMeta,
        localDate.isAcceptableOrUnknown(data['local_date']!, _localDateMeta),
      );
    } else if (isInserting) {
      context.missing(_localDateMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredOccurrenceSnapshot map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredOccurrenceSnapshot(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      prayer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prayer'],
      )!,
      localDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_date'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $OccurrenceSnapshotsTable createAlias(String alias) {
    return $OccurrenceSnapshotsTable(attachedDatabase, alias);
  }
}

class StoredOccurrenceSnapshot extends DataClass
    implements Insertable<StoredOccurrenceSnapshot> {
  final String id;
  final String prayer;
  final String localDate;
  final String payload;
  const StoredOccurrenceSnapshot({
    required this.id,
    required this.prayer,
    required this.localDate,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['prayer'] = Variable<String>(prayer);
    map['local_date'] = Variable<String>(localDate);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  OccurrenceSnapshotsCompanion toCompanion(bool nullToAbsent) {
    return OccurrenceSnapshotsCompanion(
      id: Value(id),
      prayer: Value(prayer),
      localDate: Value(localDate),
      payload: Value(payload),
    );
  }

  factory StoredOccurrenceSnapshot.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredOccurrenceSnapshot(
      id: serializer.fromJson<String>(json['id']),
      prayer: serializer.fromJson<String>(json['prayer']),
      localDate: serializer.fromJson<String>(json['localDate']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'prayer': serializer.toJson<String>(prayer),
      'localDate': serializer.toJson<String>(localDate),
      'payload': serializer.toJson<String>(payload),
    };
  }

  StoredOccurrenceSnapshot copyWith({
    String? id,
    String? prayer,
    String? localDate,
    String? payload,
  }) => StoredOccurrenceSnapshot(
    id: id ?? this.id,
    prayer: prayer ?? this.prayer,
    localDate: localDate ?? this.localDate,
    payload: payload ?? this.payload,
  );
  StoredOccurrenceSnapshot copyWithCompanion(
    OccurrenceSnapshotsCompanion data,
  ) {
    return StoredOccurrenceSnapshot(
      id: data.id.present ? data.id.value : this.id,
      prayer: data.prayer.present ? data.prayer.value : this.prayer,
      localDate: data.localDate.present ? data.localDate.value : this.localDate,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredOccurrenceSnapshot(')
          ..write('id: $id, ')
          ..write('prayer: $prayer, ')
          ..write('localDate: $localDate, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, prayer, localDate, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredOccurrenceSnapshot &&
          other.id == this.id &&
          other.prayer == this.prayer &&
          other.localDate == this.localDate &&
          other.payload == this.payload);
}

class OccurrenceSnapshotsCompanion
    extends UpdateCompanion<StoredOccurrenceSnapshot> {
  final Value<String> id;
  final Value<String> prayer;
  final Value<String> localDate;
  final Value<String> payload;
  final Value<int> rowid;
  const OccurrenceSnapshotsCompanion({
    this.id = const Value.absent(),
    this.prayer = const Value.absent(),
    this.localDate = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OccurrenceSnapshotsCompanion.insert({
    required String id,
    required String prayer,
    required String localDate,
    required String payload,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       prayer = Value(prayer),
       localDate = Value(localDate),
       payload = Value(payload);
  static Insertable<StoredOccurrenceSnapshot> custom({
    Expression<String>? id,
    Expression<String>? prayer,
    Expression<String>? localDate,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (prayer != null) 'prayer': prayer,
      if (localDate != null) 'local_date': localDate,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OccurrenceSnapshotsCompanion copyWith({
    Value<String>? id,
    Value<String>? prayer,
    Value<String>? localDate,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return OccurrenceSnapshotsCompanion(
      id: id ?? this.id,
      prayer: prayer ?? this.prayer,
      localDate: localDate ?? this.localDate,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (prayer.present) {
      map['prayer'] = Variable<String>(prayer.value);
    }
    if (localDate.present) {
      map['local_date'] = Variable<String>(localDate.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OccurrenceSnapshotsCompanion(')
          ..write('id: $id, ')
          ..write('prayer: $prayer, ')
          ..write('localDate: $localDate, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ScheduledDeliveriesTable extends ScheduledDeliveries
    with TableInfo<$ScheduledDeliveriesTable, StoredDelivery> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledDeliveriesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _triggerMeta = const VerificationMeta(
    'trigger',
  );
  @override
  late final GeneratedColumn<String> trigger = GeneratedColumn<String>(
    'trigger',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<String> at = GeneratedColumn<String>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, occurrenceId, trigger, at];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_deliveries';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredDelivery> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('trigger')) {
      context.handle(
        _triggerMeta,
        trigger.isAcceptableOrUnknown(data['trigger']!, _triggerMeta),
      );
    } else if (isInserting) {
      context.missing(_triggerMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredDelivery map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredDelivery(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      trigger: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trigger'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}at'],
      )!,
    );
  }

  @override
  $ScheduledDeliveriesTable createAlias(String alias) {
    return $ScheduledDeliveriesTable(attachedDatabase, alias);
  }
}

class StoredDelivery extends DataClass implements Insertable<StoredDelivery> {
  final int id;
  final String occurrenceId;
  final String trigger;

  /// ISO-8601 UTC, to keep sub-second precision.
  final String at;
  const StoredDelivery({
    required this.id,
    required this.occurrenceId,
    required this.trigger,
    required this.at,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['trigger'] = Variable<String>(trigger);
    map['at'] = Variable<String>(at);
    return map;
  }

  ScheduledDeliveriesCompanion toCompanion(bool nullToAbsent) {
    return ScheduledDeliveriesCompanion(
      id: Value(id),
      occurrenceId: Value(occurrenceId),
      trigger: Value(trigger),
      at: Value(at),
    );
  }

  factory StoredDelivery.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredDelivery(
      id: serializer.fromJson<int>(json['id']),
      occurrenceId: serializer.fromJson<String>(json['occurrenceId']),
      trigger: serializer.fromJson<String>(json['trigger']),
      at: serializer.fromJson<String>(json['at']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'occurrenceId': serializer.toJson<String>(occurrenceId),
      'trigger': serializer.toJson<String>(trigger),
      'at': serializer.toJson<String>(at),
    };
  }

  StoredDelivery copyWith({
    int? id,
    String? occurrenceId,
    String? trigger,
    String? at,
  }) => StoredDelivery(
    id: id ?? this.id,
    occurrenceId: occurrenceId ?? this.occurrenceId,
    trigger: trigger ?? this.trigger,
    at: at ?? this.at,
  );
  StoredDelivery copyWithCompanion(ScheduledDeliveriesCompanion data) {
    return StoredDelivery(
      id: data.id.present ? data.id.value : this.id,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      trigger: data.trigger.present ? data.trigger.value : this.trigger,
      at: data.at.present ? data.at.value : this.at,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredDelivery(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('trigger: $trigger, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, occurrenceId, trigger, at);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredDelivery &&
          other.id == this.id &&
          other.occurrenceId == this.occurrenceId &&
          other.trigger == this.trigger &&
          other.at == this.at);
}

class ScheduledDeliveriesCompanion extends UpdateCompanion<StoredDelivery> {
  final Value<int> id;
  final Value<String> occurrenceId;
  final Value<String> trigger;
  final Value<String> at;
  const ScheduledDeliveriesCompanion({
    this.id = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.trigger = const Value.absent(),
    this.at = const Value.absent(),
  });
  ScheduledDeliveriesCompanion.insert({
    this.id = const Value.absent(),
    required String occurrenceId,
    required String trigger,
    required String at,
  }) : occurrenceId = Value(occurrenceId),
       trigger = Value(trigger),
       at = Value(at);
  static Insertable<StoredDelivery> custom({
    Expression<int>? id,
    Expression<String>? occurrenceId,
    Expression<String>? trigger,
    Expression<String>? at,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (trigger != null) 'trigger': trigger,
      if (at != null) 'at': at,
    });
  }

  ScheduledDeliveriesCompanion copyWith({
    Value<int>? id,
    Value<String>? occurrenceId,
    Value<String>? trigger,
    Value<String>? at,
  }) {
    return ScheduledDeliveriesCompanion(
      id: id ?? this.id,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      trigger: trigger ?? this.trigger,
      at: at ?? this.at,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (trigger.present) {
      map['trigger'] = Variable<String>(trigger.value);
    }
    if (at.present) {
      map['at'] = Variable<String>(at.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledDeliveriesCompanion(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('trigger: $trigger, ')
          ..write('at: $at')
          ..write(')'))
        .toString();
  }
}

class $CheckInEventsTable extends CheckInEvents
    with TableInfo<$CheckInEventsTable, StoredCheckInEvent> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CheckInEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
    'type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta(
    'idempotencyKey',
  );
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('UNIQUE'),
  );
  static const VerificationMeta _recordedAtMeta = const VerificationMeta(
    'recordedAt',
  );
  @override
  late final GeneratedColumn<String> recordedAt = GeneratedColumn<String>(
    'recorded_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    occurrenceId,
    type,
    idempotencyKey,
    recordedAt,
    payload,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'check_in_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredCheckInEvent> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('type')) {
      context.handle(
        _typeMeta,
        type.isAcceptableOrUnknown(data['type']!, _typeMeta),
      );
    } else if (isInserting) {
      context.missing(_typeMeta);
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(
          data['idempotency_key']!,
          _idempotencyKeyMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_idempotencyKeyMeta);
    }
    if (data.containsKey('recorded_at')) {
      context.handle(
        _recordedAtMeta,
        recordedAt.isAcceptableOrUnknown(data['recorded_at']!, _recordedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_recordedAtMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {occurrenceId, type},
  ];
  @override
  StoredCheckInEvent map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredCheckInEvent(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      type: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}type'],
      )!,
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      )!,
      recordedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}recorded_at'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $CheckInEventsTable createAlias(String alias) {
    return $CheckInEventsTable(attachedDatabase, alias);
  }
}

class StoredCheckInEvent extends DataClass
    implements Insertable<StoredCheckInEvent> {
  final String id;
  final String occurrenceId;
  final String type;
  final String idempotencyKey;

  /// ISO-8601 UTC.
  final String recordedAt;
  final String payload;
  const StoredCheckInEvent({
    required this.id,
    required this.occurrenceId,
    required this.type,
    required this.idempotencyKey,
    required this.recordedAt,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['type'] = Variable<String>(type);
    map['idempotency_key'] = Variable<String>(idempotencyKey);
    map['recorded_at'] = Variable<String>(recordedAt);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  CheckInEventsCompanion toCompanion(bool nullToAbsent) {
    return CheckInEventsCompanion(
      id: Value(id),
      occurrenceId: Value(occurrenceId),
      type: Value(type),
      idempotencyKey: Value(idempotencyKey),
      recordedAt: Value(recordedAt),
      payload: Value(payload),
    );
  }

  factory StoredCheckInEvent.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredCheckInEvent(
      id: serializer.fromJson<String>(json['id']),
      occurrenceId: serializer.fromJson<String>(json['occurrenceId']),
      type: serializer.fromJson<String>(json['type']),
      idempotencyKey: serializer.fromJson<String>(json['idempotencyKey']),
      recordedAt: serializer.fromJson<String>(json['recordedAt']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'occurrenceId': serializer.toJson<String>(occurrenceId),
      'type': serializer.toJson<String>(type),
      'idempotencyKey': serializer.toJson<String>(idempotencyKey),
      'recordedAt': serializer.toJson<String>(recordedAt),
      'payload': serializer.toJson<String>(payload),
    };
  }

  StoredCheckInEvent copyWith({
    String? id,
    String? occurrenceId,
    String? type,
    String? idempotencyKey,
    String? recordedAt,
    String? payload,
  }) => StoredCheckInEvent(
    id: id ?? this.id,
    occurrenceId: occurrenceId ?? this.occurrenceId,
    type: type ?? this.type,
    idempotencyKey: idempotencyKey ?? this.idempotencyKey,
    recordedAt: recordedAt ?? this.recordedAt,
    payload: payload ?? this.payload,
  );
  StoredCheckInEvent copyWithCompanion(CheckInEventsCompanion data) {
    return StoredCheckInEvent(
      id: data.id.present ? data.id.value : this.id,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      type: data.type.present ? data.type.value : this.type,
      idempotencyKey: data.idempotencyKey.present
          ? data.idempotencyKey.value
          : this.idempotencyKey,
      recordedAt: data.recordedAt.present
          ? data.recordedAt.value
          : this.recordedAt,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredCheckInEvent(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('type: $type, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, occurrenceId, type, idempotencyKey, recordedAt, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredCheckInEvent &&
          other.id == this.id &&
          other.occurrenceId == this.occurrenceId &&
          other.type == this.type &&
          other.idempotencyKey == this.idempotencyKey &&
          other.recordedAt == this.recordedAt &&
          other.payload == this.payload);
}

class CheckInEventsCompanion extends UpdateCompanion<StoredCheckInEvent> {
  final Value<String> id;
  final Value<String> occurrenceId;
  final Value<String> type;
  final Value<String> idempotencyKey;
  final Value<String> recordedAt;
  final Value<String> payload;
  final Value<int> rowid;
  const CheckInEventsCompanion({
    this.id = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.type = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.recordedAt = const Value.absent(),
    this.payload = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CheckInEventsCompanion.insert({
    required String id,
    required String occurrenceId,
    required String type,
    required String idempotencyKey,
    required String recordedAt,
    required String payload,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       occurrenceId = Value(occurrenceId),
       type = Value(type),
       idempotencyKey = Value(idempotencyKey),
       recordedAt = Value(recordedAt),
       payload = Value(payload);
  static Insertable<StoredCheckInEvent> custom({
    Expression<String>? id,
    Expression<String>? occurrenceId,
    Expression<String>? type,
    Expression<String>? idempotencyKey,
    Expression<String>? recordedAt,
    Expression<String>? payload,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (type != null) 'type': type,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (payload != null) 'payload': payload,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CheckInEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? occurrenceId,
    Value<String>? type,
    Value<String>? idempotencyKey,
    Value<String>? recordedAt,
    Value<String>? payload,
    Value<int>? rowid,
  }) {
    return CheckInEventsCompanion(
      id: id ?? this.id,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      type: type ?? this.type,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      recordedAt: recordedAt ?? this.recordedAt,
      payload: payload ?? this.payload,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (recordedAt.present) {
      map['recorded_at'] = Variable<String>(recordedAt.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CheckInEventsCompanion(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('type: $type, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('recordedAt: $recordedAt, ')
          ..write('payload: $payload, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $OccurrenceFollowUpsTable extends OccurrenceFollowUps
    with TableInfo<$OccurrenceFollowUpsTable, StoredOccurrenceFollowUp> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $OccurrenceFollowUpsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduledAtMeta = const VerificationMeta(
    'scheduledAt',
  );
  @override
  late final GeneratedColumn<String> scheduledAt = GeneratedColumn<String>(
    'scheduled_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [occurrenceId, scheduledAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'occurrence_follow_ups';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredOccurrenceFollowUp> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('scheduled_at')) {
      context.handle(
        _scheduledAtMeta,
        scheduledAt.isAcceptableOrUnknown(
          data['scheduled_at']!,
          _scheduledAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {occurrenceId};
  @override
  StoredOccurrenceFollowUp map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredOccurrenceFollowUp(
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      scheduledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_at'],
      )!,
    );
  }

  @override
  $OccurrenceFollowUpsTable createAlias(String alias) {
    return $OccurrenceFollowUpsTable(attachedDatabase, alias);
  }
}

class StoredOccurrenceFollowUp extends DataClass
    implements Insertable<StoredOccurrenceFollowUp> {
  final String occurrenceId;

  /// ISO-8601 UTC.
  final String scheduledAt;
  const StoredOccurrenceFollowUp({
    required this.occurrenceId,
    required this.scheduledAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['scheduled_at'] = Variable<String>(scheduledAt);
    return map;
  }

  OccurrenceFollowUpsCompanion toCompanion(bool nullToAbsent) {
    return OccurrenceFollowUpsCompanion(
      occurrenceId: Value(occurrenceId),
      scheduledAt: Value(scheduledAt),
    );
  }

  factory StoredOccurrenceFollowUp.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredOccurrenceFollowUp(
      occurrenceId: serializer.fromJson<String>(json['occurrenceId']),
      scheduledAt: serializer.fromJson<String>(json['scheduledAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'occurrenceId': serializer.toJson<String>(occurrenceId),
      'scheduledAt': serializer.toJson<String>(scheduledAt),
    };
  }

  StoredOccurrenceFollowUp copyWith({
    String? occurrenceId,
    String? scheduledAt,
  }) => StoredOccurrenceFollowUp(
    occurrenceId: occurrenceId ?? this.occurrenceId,
    scheduledAt: scheduledAt ?? this.scheduledAt,
  );
  StoredOccurrenceFollowUp copyWithCompanion(
    OccurrenceFollowUpsCompanion data,
  ) {
    return StoredOccurrenceFollowUp(
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      scheduledAt: data.scheduledAt.present
          ? data.scheduledAt.value
          : this.scheduledAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredOccurrenceFollowUp(')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('scheduledAt: $scheduledAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(occurrenceId, scheduledAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredOccurrenceFollowUp &&
          other.occurrenceId == this.occurrenceId &&
          other.scheduledAt == this.scheduledAt);
}

class OccurrenceFollowUpsCompanion
    extends UpdateCompanion<StoredOccurrenceFollowUp> {
  final Value<String> occurrenceId;
  final Value<String> scheduledAt;
  final Value<int> rowid;
  const OccurrenceFollowUpsCompanion({
    this.occurrenceId = const Value.absent(),
    this.scheduledAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  OccurrenceFollowUpsCompanion.insert({
    required String occurrenceId,
    required String scheduledAt,
    this.rowid = const Value.absent(),
  }) : occurrenceId = Value(occurrenceId),
       scheduledAt = Value(scheduledAt);
  static Insertable<StoredOccurrenceFollowUp> custom({
    Expression<String>? occurrenceId,
    Expression<String>? scheduledAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (scheduledAt != null) 'scheduled_at': scheduledAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  OccurrenceFollowUpsCompanion copyWith({
    Value<String>? occurrenceId,
    Value<String>? scheduledAt,
    Value<int>? rowid,
  }) {
    return OccurrenceFollowUpsCompanion(
      occurrenceId: occurrenceId ?? this.occurrenceId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (scheduledAt.present) {
      map['scheduled_at'] = Variable<String>(scheduledAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('OccurrenceFollowUpsCompanion(')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('scheduledAt: $scheduledAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppPreferencesTable extends AppPreferences
    with TableInfo<$AppPreferencesTable, StoredAppPreference> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppPreferencesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_preferences';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredAppPreference> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
        _keyMeta,
        key.isAcceptableOrUnknown(data['key']!, _keyMeta),
      );
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  StoredAppPreference map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredAppPreference(
      key: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $AppPreferencesTable createAlias(String alias) {
    return $AppPreferencesTable(attachedDatabase, alias);
  }
}

class StoredAppPreference extends DataClass
    implements Insertable<StoredAppPreference> {
  final String key;
  final String value;
  const StoredAppPreference({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  AppPreferencesCompanion toCompanion(bool nullToAbsent) {
    return AppPreferencesCompanion(key: Value(key), value: Value(value));
  }

  factory StoredAppPreference.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredAppPreference(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  StoredAppPreference copyWith({String? key, String? value}) =>
      StoredAppPreference(key: key ?? this.key, value: value ?? this.value);
  StoredAppPreference copyWithCompanion(AppPreferencesCompanion data) {
    return StoredAppPreference(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredAppPreference(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredAppPreference &&
          other.key == this.key &&
          other.value == this.value);
}

class AppPreferencesCompanion extends UpdateCompanion<StoredAppPreference> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const AppPreferencesCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AppPreferencesCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<StoredAppPreference> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AppPreferencesCompanion copyWith({
    Value<String>? key,
    Value<String>? value,
    Value<int>? rowid,
  }) {
    return AppPreferencesCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppPreferencesCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StrictLocksTable extends StrictLocks
    with TableInfo<$StrictLocksTable, StoredStrictLock> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StrictLocksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<String> at = GeneratedColumn<String>(
    'at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _attemptedAtMeta = const VerificationMeta(
    'attemptedAt',
  );
  @override
  late final GeneratedColumn<String> attemptedAt = GeneratedColumn<String>(
    'attempted_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _outcomeMeta = const VerificationMeta(
    'outcome',
  );
  @override
  late final GeneratedColumn<String> outcome = GeneratedColumn<String>(
    'outcome',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
    'reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    occurrenceId,
    at,
    attemptedAt,
    outcome,
    reason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'strict_locks';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredStrictLock> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('attempted_at')) {
      context.handle(
        _attemptedAtMeta,
        attemptedAt.isAcceptableOrUnknown(
          data['attempted_at']!,
          _attemptedAtMeta,
        ),
      );
    }
    if (data.containsKey('outcome')) {
      context.handle(
        _outcomeMeta,
        outcome.isAcceptableOrUnknown(data['outcome']!, _outcomeMeta),
      );
    }
    if (data.containsKey('reason')) {
      context.handle(
        _reasonMeta,
        reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredStrictLock map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredStrictLock(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      at: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}at'],
      )!,
      attemptedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempted_at'],
      ),
      outcome: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome'],
      ),
      reason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reason'],
      ),
    );
  }

  @override
  $StrictLocksTable createAlias(String alias) {
    return $StrictLocksTable(attachedDatabase, alias);
  }
}

class StoredStrictLock extends DataClass
    implements Insertable<StoredStrictLock> {
  /// The arrival delivery's id.
  final int id;
  final String occurrenceId;

  /// ISO-8601 UTC.
  final String at;

  /// ISO-8601 UTC; null until the phone reports an attempt.
  final String? attemptedAt;
  final String? outcome;
  final String? reason;
  const StoredStrictLock({
    required this.id,
    required this.occurrenceId,
    required this.at,
    this.attemptedAt,
    this.outcome,
    this.reason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['at'] = Variable<String>(at);
    if (!nullToAbsent || attemptedAt != null) {
      map['attempted_at'] = Variable<String>(attemptedAt);
    }
    if (!nullToAbsent || outcome != null) {
      map['outcome'] = Variable<String>(outcome);
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(reason);
    }
    return map;
  }

  StrictLocksCompanion toCompanion(bool nullToAbsent) {
    return StrictLocksCompanion(
      id: Value(id),
      occurrenceId: Value(occurrenceId),
      at: Value(at),
      attemptedAt: attemptedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(attemptedAt),
      outcome: outcome == null && nullToAbsent
          ? const Value.absent()
          : Value(outcome),
      reason: reason == null && nullToAbsent
          ? const Value.absent()
          : Value(reason),
    );
  }

  factory StoredStrictLock.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredStrictLock(
      id: serializer.fromJson<int>(json['id']),
      occurrenceId: serializer.fromJson<String>(json['occurrenceId']),
      at: serializer.fromJson<String>(json['at']),
      attemptedAt: serializer.fromJson<String?>(json['attemptedAt']),
      outcome: serializer.fromJson<String?>(json['outcome']),
      reason: serializer.fromJson<String?>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'occurrenceId': serializer.toJson<String>(occurrenceId),
      'at': serializer.toJson<String>(at),
      'attemptedAt': serializer.toJson<String?>(attemptedAt),
      'outcome': serializer.toJson<String?>(outcome),
      'reason': serializer.toJson<String?>(reason),
    };
  }

  StoredStrictLock copyWith({
    int? id,
    String? occurrenceId,
    String? at,
    Value<String?> attemptedAt = const Value.absent(),
    Value<String?> outcome = const Value.absent(),
    Value<String?> reason = const Value.absent(),
  }) => StoredStrictLock(
    id: id ?? this.id,
    occurrenceId: occurrenceId ?? this.occurrenceId,
    at: at ?? this.at,
    attemptedAt: attemptedAt.present ? attemptedAt.value : this.attemptedAt,
    outcome: outcome.present ? outcome.value : this.outcome,
    reason: reason.present ? reason.value : this.reason,
  );
  StoredStrictLock copyWithCompanion(StrictLocksCompanion data) {
    return StoredStrictLock(
      id: data.id.present ? data.id.value : this.id,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      at: data.at.present ? data.at.value : this.at,
      attemptedAt: data.attemptedAt.present
          ? data.attemptedAt.value
          : this.attemptedAt,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredStrictLock(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('at: $at, ')
          ..write('attemptedAt: $attemptedAt, ')
          ..write('outcome: $outcome, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, occurrenceId, at, attemptedAt, outcome, reason);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredStrictLock &&
          other.id == this.id &&
          other.occurrenceId == this.occurrenceId &&
          other.at == this.at &&
          other.attemptedAt == this.attemptedAt &&
          other.outcome == this.outcome &&
          other.reason == this.reason);
}

class StrictLocksCompanion extends UpdateCompanion<StoredStrictLock> {
  final Value<int> id;
  final Value<String> occurrenceId;
  final Value<String> at;
  final Value<String?> attemptedAt;
  final Value<String?> outcome;
  final Value<String?> reason;
  const StrictLocksCompanion({
    this.id = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.at = const Value.absent(),
    this.attemptedAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.reason = const Value.absent(),
  });
  StrictLocksCompanion.insert({
    this.id = const Value.absent(),
    required String occurrenceId,
    required String at,
    this.attemptedAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.reason = const Value.absent(),
  }) : occurrenceId = Value(occurrenceId),
       at = Value(at);
  static Insertable<StoredStrictLock> custom({
    Expression<int>? id,
    Expression<String>? occurrenceId,
    Expression<String>? at,
    Expression<String>? attemptedAt,
    Expression<String>? outcome,
    Expression<String>? reason,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (at != null) 'at': at,
      if (attemptedAt != null) 'attempted_at': attemptedAt,
      if (outcome != null) 'outcome': outcome,
      if (reason != null) 'reason': reason,
    });
  }

  StrictLocksCompanion copyWith({
    Value<int>? id,
    Value<String>? occurrenceId,
    Value<String>? at,
    Value<String?>? attemptedAt,
    Value<String?>? outcome,
    Value<String?>? reason,
  }) {
    return StrictLocksCompanion(
      id: id ?? this.id,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      at: at ?? this.at,
      attemptedAt: attemptedAt ?? this.attemptedAt,
      outcome: outcome ?? this.outcome,
      reason: reason ?? this.reason,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (at.present) {
      map['at'] = Variable<String>(at.value);
    }
    if (attemptedAt.present) {
      map['attempted_at'] = Variable<String>(attemptedAt.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(outcome.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StrictLocksCompanion(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('at: $at, ')
          ..write('attemptedAt: $attemptedAt, ')
          ..write('outcome: $outcome, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }
}

class $SilenceWindowsTable extends SilenceWindows
    with TableInfo<$SilenceWindowsTable, StoredSilenceWindow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SilenceWindowsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _occurrenceIdMeta = const VerificationMeta(
    'occurrenceId',
  );
  @override
  late final GeneratedColumn<String> occurrenceId = GeneratedColumn<String>(
    'occurrence_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _payloadMeta = const VerificationMeta(
    'payload',
  );
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
    'payload',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, occurrenceId, payload];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'silence_windows';
  @override
  VerificationContext validateIntegrity(
    Insertable<StoredSilenceWindow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('occurrence_id')) {
      context.handle(
        _occurrenceIdMeta,
        occurrenceId.isAcceptableOrUnknown(
          data['occurrence_id']!,
          _occurrenceIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_occurrenceIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(
        _payloadMeta,
        payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta),
      );
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredSilenceWindow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredSilenceWindow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      occurrenceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}occurrence_id'],
      )!,
      payload: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}payload'],
      )!,
    );
  }

  @override
  $SilenceWindowsTable createAlias(String alias) {
    return $SilenceWindowsTable(attachedDatabase, alias);
  }
}

class StoredSilenceWindow extends DataClass
    implements Insertable<StoredSilenceWindow> {
  final int id;
  final String occurrenceId;

  /// The whole record as JSON.
  final String payload;
  const StoredSilenceWindow({
    required this.id,
    required this.occurrenceId,
    required this.payload,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['occurrence_id'] = Variable<String>(occurrenceId);
    map['payload'] = Variable<String>(payload);
    return map;
  }

  SilenceWindowsCompanion toCompanion(bool nullToAbsent) {
    return SilenceWindowsCompanion(
      id: Value(id),
      occurrenceId: Value(occurrenceId),
      payload: Value(payload),
    );
  }

  factory StoredSilenceWindow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredSilenceWindow(
      id: serializer.fromJson<int>(json['id']),
      occurrenceId: serializer.fromJson<String>(json['occurrenceId']),
      payload: serializer.fromJson<String>(json['payload']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'occurrenceId': serializer.toJson<String>(occurrenceId),
      'payload': serializer.toJson<String>(payload),
    };
  }

  StoredSilenceWindow copyWith({
    int? id,
    String? occurrenceId,
    String? payload,
  }) => StoredSilenceWindow(
    id: id ?? this.id,
    occurrenceId: occurrenceId ?? this.occurrenceId,
    payload: payload ?? this.payload,
  );
  StoredSilenceWindow copyWithCompanion(SilenceWindowsCompanion data) {
    return StoredSilenceWindow(
      id: data.id.present ? data.id.value : this.id,
      occurrenceId: data.occurrenceId.present
          ? data.occurrenceId.value
          : this.occurrenceId,
      payload: data.payload.present ? data.payload.value : this.payload,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredSilenceWindow(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, occurrenceId, payload);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredSilenceWindow &&
          other.id == this.id &&
          other.occurrenceId == this.occurrenceId &&
          other.payload == this.payload);
}

class SilenceWindowsCompanion extends UpdateCompanion<StoredSilenceWindow> {
  final Value<int> id;
  final Value<String> occurrenceId;
  final Value<String> payload;
  const SilenceWindowsCompanion({
    this.id = const Value.absent(),
    this.occurrenceId = const Value.absent(),
    this.payload = const Value.absent(),
  });
  SilenceWindowsCompanion.insert({
    this.id = const Value.absent(),
    required String occurrenceId,
    required String payload,
  }) : occurrenceId = Value(occurrenceId),
       payload = Value(payload);
  static Insertable<StoredSilenceWindow> custom({
    Expression<int>? id,
    Expression<String>? occurrenceId,
    Expression<String>? payload,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (occurrenceId != null) 'occurrence_id': occurrenceId,
      if (payload != null) 'payload': payload,
    });
  }

  SilenceWindowsCompanion copyWith({
    Value<int>? id,
    Value<String>? occurrenceId,
    Value<String>? payload,
  }) {
    return SilenceWindowsCompanion(
      id: id ?? this.id,
      occurrenceId: occurrenceId ?? this.occurrenceId,
      payload: payload ?? this.payload,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (occurrenceId.present) {
      map['occurrence_id'] = Variable<String>(occurrenceId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SilenceWindowsCompanion(')
          ..write('id: $id, ')
          ..write('occurrenceId: $occurrenceId, ')
          ..write('payload: $payload')
          ..write(')'))
        .toString();
  }
}

abstract class _$KhushuDatabase extends GeneratedDatabase {
  _$KhushuDatabase(QueryExecutor e) : super(e);
  $KhushuDatabaseManager get managers => $KhushuDatabaseManager(this);
  late final $PrayerTimesProfilesTable prayerTimesProfiles =
      $PrayerTimesProfilesTable(this);
  late final $ActionPlansTable actionPlans = $ActionPlansTable(this);
  late final $OccurrenceSnapshotsTable occurrenceSnapshots =
      $OccurrenceSnapshotsTable(this);
  late final $ScheduledDeliveriesTable scheduledDeliveries =
      $ScheduledDeliveriesTable(this);
  late final $CheckInEventsTable checkInEvents = $CheckInEventsTable(this);
  late final $OccurrenceFollowUpsTable occurrenceFollowUps =
      $OccurrenceFollowUpsTable(this);
  late final $AppPreferencesTable appPreferences = $AppPreferencesTable(this);
  late final $StrictLocksTable strictLocks = $StrictLocksTable(this);
  late final $SilenceWindowsTable silenceWindows = $SilenceWindowsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    prayerTimesProfiles,
    actionPlans,
    occurrenceSnapshots,
    scheduledDeliveries,
    checkInEvents,
    occurrenceFollowUps,
    appPreferences,
    strictLocks,
    silenceWindows,
  ];
}

typedef $$PrayerTimesProfilesTableCreateCompanionBuilder =
    PrayerTimesProfilesCompanion Function({
      Value<int> id,
      required String payload,
      required DateTime savedAt,
    });
typedef $$PrayerTimesProfilesTableUpdateCompanionBuilder =
    PrayerTimesProfilesCompanion Function({
      Value<int> id,
      Value<String> payload,
      Value<DateTime> savedAt,
    });

class $$PrayerTimesProfilesTableFilterComposer
    extends Composer<_$KhushuDatabase, $PrayerTimesProfilesTable> {
  $$PrayerTimesProfilesTableFilterComposer({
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

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PrayerTimesProfilesTableOrderingComposer
    extends Composer<_$KhushuDatabase, $PrayerTimesProfilesTable> {
  $$PrayerTimesProfilesTableOrderingComposer({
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

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PrayerTimesProfilesTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $PrayerTimesProfilesTable> {
  $$PrayerTimesProfilesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);
}

class $$PrayerTimesProfilesTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $PrayerTimesProfilesTable,
          StoredProfile,
          $$PrayerTimesProfilesTableFilterComposer,
          $$PrayerTimesProfilesTableOrderingComposer,
          $$PrayerTimesProfilesTableAnnotationComposer,
          $$PrayerTimesProfilesTableCreateCompanionBuilder,
          $$PrayerTimesProfilesTableUpdateCompanionBuilder,
          (
            StoredProfile,
            BaseReferences<
              _$KhushuDatabase,
              $PrayerTimesProfilesTable,
              StoredProfile
            >,
          ),
          StoredProfile,
          PrefetchHooks Function()
        > {
  $$PrayerTimesProfilesTableTableManager(
    _$KhushuDatabase db,
    $PrayerTimesProfilesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PrayerTimesProfilesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PrayerTimesProfilesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$PrayerTimesProfilesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
              }) => PrayerTimesProfilesCompanion(
                id: id,
                payload: payload,
                savedAt: savedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String payload,
                required DateTime savedAt,
              }) => PrayerTimesProfilesCompanion.insert(
                id: id,
                payload: payload,
                savedAt: savedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PrayerTimesProfilesTable, StoredProfile>(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $PrayerTimesProfilesTable,
                    StoredProfile
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PrayerTimesProfilesTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $PrayerTimesProfilesTable,
      StoredProfile,
      $$PrayerTimesProfilesTableFilterComposer,
      $$PrayerTimesProfilesTableOrderingComposer,
      $$PrayerTimesProfilesTableAnnotationComposer,
      $$PrayerTimesProfilesTableCreateCompanionBuilder,
      $$PrayerTimesProfilesTableUpdateCompanionBuilder,
      (
        StoredProfile,
        BaseReferences<
          _$KhushuDatabase,
          $PrayerTimesProfilesTable,
          StoredProfile
        >,
      ),
      StoredProfile,
      PrefetchHooks Function()
    >;
typedef $$ActionPlansTableCreateCompanionBuilder =
    ActionPlansCompanion Function({
      Value<int> id,
      required String payload,
      required DateTime savedAt,
    });
typedef $$ActionPlansTableUpdateCompanionBuilder =
    ActionPlansCompanion Function({
      Value<int> id,
      Value<String> payload,
      Value<DateTime> savedAt,
    });

class $$ActionPlansTableFilterComposer
    extends Composer<_$KhushuDatabase, $ActionPlansTable> {
  $$ActionPlansTableFilterComposer({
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

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ActionPlansTableOrderingComposer
    extends Composer<_$KhushuDatabase, $ActionPlansTable> {
  $$ActionPlansTableOrderingComposer({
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

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get savedAt => $composableBuilder(
    column: $table.savedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ActionPlansTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $ActionPlansTable> {
  $$ActionPlansTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<DateTime> get savedAt =>
      $composableBuilder(column: $table.savedAt, builder: (column) => column);
}

class $$ActionPlansTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $ActionPlansTable,
          StoredActionPlan,
          $$ActionPlansTableFilterComposer,
          $$ActionPlansTableOrderingComposer,
          $$ActionPlansTableAnnotationComposer,
          $$ActionPlansTableCreateCompanionBuilder,
          $$ActionPlansTableUpdateCompanionBuilder,
          (
            StoredActionPlan,
            BaseReferences<
              _$KhushuDatabase,
              $ActionPlansTable,
              StoredActionPlan
            >,
          ),
          StoredActionPlan,
          PrefetchHooks Function()
        > {
  $$ActionPlansTableTableManager(_$KhushuDatabase db, $ActionPlansTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ActionPlansTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ActionPlansTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ActionPlansTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<DateTime> savedAt = const Value.absent(),
              }) => ActionPlansCompanion(
                id: id,
                payload: payload,
                savedAt: savedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String payload,
                required DateTime savedAt,
              }) => ActionPlansCompanion.insert(
                id: id,
                payload: payload,
                savedAt: savedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ActionPlansTable, StoredActionPlan>(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $ActionPlansTable,
                    StoredActionPlan
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ActionPlansTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $ActionPlansTable,
      StoredActionPlan,
      $$ActionPlansTableFilterComposer,
      $$ActionPlansTableOrderingComposer,
      $$ActionPlansTableAnnotationComposer,
      $$ActionPlansTableCreateCompanionBuilder,
      $$ActionPlansTableUpdateCompanionBuilder,
      (
        StoredActionPlan,
        BaseReferences<_$KhushuDatabase, $ActionPlansTable, StoredActionPlan>,
      ),
      StoredActionPlan,
      PrefetchHooks Function()
    >;
typedef $$OccurrenceSnapshotsTableCreateCompanionBuilder =
    OccurrenceSnapshotsCompanion Function({
      required String id,
      required String prayer,
      required String localDate,
      required String payload,
      Value<int> rowid,
    });
typedef $$OccurrenceSnapshotsTableUpdateCompanionBuilder =
    OccurrenceSnapshotsCompanion Function({
      Value<String> id,
      Value<String> prayer,
      Value<String> localDate,
      Value<String> payload,
      Value<int> rowid,
    });

class $$OccurrenceSnapshotsTableFilterComposer
    extends Composer<_$KhushuDatabase, $OccurrenceSnapshotsTable> {
  $$OccurrenceSnapshotsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prayer => $composableBuilder(
    column: $table.prayer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OccurrenceSnapshotsTableOrderingComposer
    extends Composer<_$KhushuDatabase, $OccurrenceSnapshotsTable> {
  $$OccurrenceSnapshotsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prayer => $composableBuilder(
    column: $table.prayer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get localDate => $composableBuilder(
    column: $table.localDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OccurrenceSnapshotsTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $OccurrenceSnapshotsTable> {
  $$OccurrenceSnapshotsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get prayer =>
      $composableBuilder(column: $table.prayer, builder: (column) => column);

  GeneratedColumn<String> get localDate =>
      $composableBuilder(column: $table.localDate, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$OccurrenceSnapshotsTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $OccurrenceSnapshotsTable,
          StoredOccurrenceSnapshot,
          $$OccurrenceSnapshotsTableFilterComposer,
          $$OccurrenceSnapshotsTableOrderingComposer,
          $$OccurrenceSnapshotsTableAnnotationComposer,
          $$OccurrenceSnapshotsTableCreateCompanionBuilder,
          $$OccurrenceSnapshotsTableUpdateCompanionBuilder,
          (
            StoredOccurrenceSnapshot,
            BaseReferences<
              _$KhushuDatabase,
              $OccurrenceSnapshotsTable,
              StoredOccurrenceSnapshot
            >,
          ),
          StoredOccurrenceSnapshot,
          PrefetchHooks Function()
        > {
  $$OccurrenceSnapshotsTableTableManager(
    _$KhushuDatabase db,
    $OccurrenceSnapshotsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OccurrenceSnapshotsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OccurrenceSnapshotsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OccurrenceSnapshotsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> prayer = const Value.absent(),
                Value<String> localDate = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OccurrenceSnapshotsCompanion(
                id: id,
                prayer: prayer,
                localDate: localDate,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String prayer,
                required String localDate,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => OccurrenceSnapshotsCompanion.insert(
                id: id,
                prayer: prayer,
                localDate: localDate,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $OccurrenceSnapshotsTable,
                    StoredOccurrenceSnapshot
                  >(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $OccurrenceSnapshotsTable,
                    StoredOccurrenceSnapshot
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OccurrenceSnapshotsTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $OccurrenceSnapshotsTable,
      StoredOccurrenceSnapshot,
      $$OccurrenceSnapshotsTableFilterComposer,
      $$OccurrenceSnapshotsTableOrderingComposer,
      $$OccurrenceSnapshotsTableAnnotationComposer,
      $$OccurrenceSnapshotsTableCreateCompanionBuilder,
      $$OccurrenceSnapshotsTableUpdateCompanionBuilder,
      (
        StoredOccurrenceSnapshot,
        BaseReferences<
          _$KhushuDatabase,
          $OccurrenceSnapshotsTable,
          StoredOccurrenceSnapshot
        >,
      ),
      StoredOccurrenceSnapshot,
      PrefetchHooks Function()
    >;
typedef $$ScheduledDeliveriesTableCreateCompanionBuilder =
    ScheduledDeliveriesCompanion Function({
      Value<int> id,
      required String occurrenceId,
      required String trigger,
      required String at,
    });
typedef $$ScheduledDeliveriesTableUpdateCompanionBuilder =
    ScheduledDeliveriesCompanion Function({
      Value<int> id,
      Value<String> occurrenceId,
      Value<String> trigger,
      Value<String> at,
    });

class $$ScheduledDeliveriesTableFilterComposer
    extends Composer<_$KhushuDatabase, $ScheduledDeliveriesTable> {
  $$ScheduledDeliveriesTableFilterComposer({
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

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trigger => $composableBuilder(
    column: $table.trigger,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );
}

class $$ScheduledDeliveriesTableOrderingComposer
    extends Composer<_$KhushuDatabase, $ScheduledDeliveriesTable> {
  $$ScheduledDeliveriesTableOrderingComposer({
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

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trigger => $composableBuilder(
    column: $table.trigger,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ScheduledDeliveriesTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $ScheduledDeliveriesTable> {
  $$ScheduledDeliveriesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trigger =>
      $composableBuilder(column: $table.trigger, builder: (column) => column);

  GeneratedColumn<String> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);
}

class $$ScheduledDeliveriesTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $ScheduledDeliveriesTable,
          StoredDelivery,
          $$ScheduledDeliveriesTableFilterComposer,
          $$ScheduledDeliveriesTableOrderingComposer,
          $$ScheduledDeliveriesTableAnnotationComposer,
          $$ScheduledDeliveriesTableCreateCompanionBuilder,
          $$ScheduledDeliveriesTableUpdateCompanionBuilder,
          (
            StoredDelivery,
            BaseReferences<
              _$KhushuDatabase,
              $ScheduledDeliveriesTable,
              StoredDelivery
            >,
          ),
          StoredDelivery,
          PrefetchHooks Function()
        > {
  $$ScheduledDeliveriesTableTableManager(
    _$KhushuDatabase db,
    $ScheduledDeliveriesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ScheduledDeliveriesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ScheduledDeliveriesTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$ScheduledDeliveriesTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> occurrenceId = const Value.absent(),
                Value<String> trigger = const Value.absent(),
                Value<String> at = const Value.absent(),
              }) => ScheduledDeliveriesCompanion(
                id: id,
                occurrenceId: occurrenceId,
                trigger: trigger,
                at: at,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String occurrenceId,
                required String trigger,
                required String at,
              }) => ScheduledDeliveriesCompanion.insert(
                id: id,
                occurrenceId: occurrenceId,
                trigger: trigger,
                at: at,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduledDeliveriesTable, StoredDelivery>(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $ScheduledDeliveriesTable,
                    StoredDelivery
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ScheduledDeliveriesTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $ScheduledDeliveriesTable,
      StoredDelivery,
      $$ScheduledDeliveriesTableFilterComposer,
      $$ScheduledDeliveriesTableOrderingComposer,
      $$ScheduledDeliveriesTableAnnotationComposer,
      $$ScheduledDeliveriesTableCreateCompanionBuilder,
      $$ScheduledDeliveriesTableUpdateCompanionBuilder,
      (
        StoredDelivery,
        BaseReferences<
          _$KhushuDatabase,
          $ScheduledDeliveriesTable,
          StoredDelivery
        >,
      ),
      StoredDelivery,
      PrefetchHooks Function()
    >;
typedef $$CheckInEventsTableCreateCompanionBuilder =
    CheckInEventsCompanion Function({
      required String id,
      required String occurrenceId,
      required String type,
      required String idempotencyKey,
      required String recordedAt,
      required String payload,
      Value<int> rowid,
    });
typedef $$CheckInEventsTableUpdateCompanionBuilder =
    CheckInEventsCompanion Function({
      Value<String> id,
      Value<String> occurrenceId,
      Value<String> type,
      Value<String> idempotencyKey,
      Value<String> recordedAt,
      Value<String> payload,
      Value<int> rowid,
    });

class $$CheckInEventsTableFilterComposer
    extends Composer<_$KhushuDatabase, $CheckInEventsTable> {
  $$CheckInEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CheckInEventsTableOrderingComposer
    extends Composer<_$KhushuDatabase, $CheckInEventsTable> {
  $$CheckInEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get type => $composableBuilder(
    column: $table.type,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CheckInEventsTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $CheckInEventsTable> {
  $$CheckInEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get recordedAt => $composableBuilder(
    column: $table.recordedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$CheckInEventsTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $CheckInEventsTable,
          StoredCheckInEvent,
          $$CheckInEventsTableFilterComposer,
          $$CheckInEventsTableOrderingComposer,
          $$CheckInEventsTableAnnotationComposer,
          $$CheckInEventsTableCreateCompanionBuilder,
          $$CheckInEventsTableUpdateCompanionBuilder,
          (
            StoredCheckInEvent,
            BaseReferences<
              _$KhushuDatabase,
              $CheckInEventsTable,
              StoredCheckInEvent
            >,
          ),
          StoredCheckInEvent,
          PrefetchHooks Function()
        > {
  $$CheckInEventsTableTableManager(
    _$KhushuDatabase db,
    $CheckInEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CheckInEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CheckInEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CheckInEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> occurrenceId = const Value.absent(),
                Value<String> type = const Value.absent(),
                Value<String> idempotencyKey = const Value.absent(),
                Value<String> recordedAt = const Value.absent(),
                Value<String> payload = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CheckInEventsCompanion(
                id: id,
                occurrenceId: occurrenceId,
                type: type,
                idempotencyKey: idempotencyKey,
                recordedAt: recordedAt,
                payload: payload,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String occurrenceId,
                required String type,
                required String idempotencyKey,
                required String recordedAt,
                required String payload,
                Value<int> rowid = const Value.absent(),
              }) => CheckInEventsCompanion.insert(
                id: id,
                occurrenceId: occurrenceId,
                type: type,
                idempotencyKey: idempotencyKey,
                recordedAt: recordedAt,
                payload: payload,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CheckInEventsTable, StoredCheckInEvent>(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $CheckInEventsTable,
                    StoredCheckInEvent
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CheckInEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $CheckInEventsTable,
      StoredCheckInEvent,
      $$CheckInEventsTableFilterComposer,
      $$CheckInEventsTableOrderingComposer,
      $$CheckInEventsTableAnnotationComposer,
      $$CheckInEventsTableCreateCompanionBuilder,
      $$CheckInEventsTableUpdateCompanionBuilder,
      (
        StoredCheckInEvent,
        BaseReferences<
          _$KhushuDatabase,
          $CheckInEventsTable,
          StoredCheckInEvent
        >,
      ),
      StoredCheckInEvent,
      PrefetchHooks Function()
    >;
typedef $$OccurrenceFollowUpsTableCreateCompanionBuilder =
    OccurrenceFollowUpsCompanion Function({
      required String occurrenceId,
      required String scheduledAt,
      Value<int> rowid,
    });
typedef $$OccurrenceFollowUpsTableUpdateCompanionBuilder =
    OccurrenceFollowUpsCompanion Function({
      Value<String> occurrenceId,
      Value<String> scheduledAt,
      Value<int> rowid,
    });

class $$OccurrenceFollowUpsTableFilterComposer
    extends Composer<_$KhushuDatabase, $OccurrenceFollowUpsTable> {
  $$OccurrenceFollowUpsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$OccurrenceFollowUpsTableOrderingComposer
    extends Composer<_$KhushuDatabase, $OccurrenceFollowUpsTable> {
  $$OccurrenceFollowUpsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$OccurrenceFollowUpsTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $OccurrenceFollowUpsTable> {
  $$OccurrenceFollowUpsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduledAt => $composableBuilder(
    column: $table.scheduledAt,
    builder: (column) => column,
  );
}

class $$OccurrenceFollowUpsTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $OccurrenceFollowUpsTable,
          StoredOccurrenceFollowUp,
          $$OccurrenceFollowUpsTableFilterComposer,
          $$OccurrenceFollowUpsTableOrderingComposer,
          $$OccurrenceFollowUpsTableAnnotationComposer,
          $$OccurrenceFollowUpsTableCreateCompanionBuilder,
          $$OccurrenceFollowUpsTableUpdateCompanionBuilder,
          (
            StoredOccurrenceFollowUp,
            BaseReferences<
              _$KhushuDatabase,
              $OccurrenceFollowUpsTable,
              StoredOccurrenceFollowUp
            >,
          ),
          StoredOccurrenceFollowUp,
          PrefetchHooks Function()
        > {
  $$OccurrenceFollowUpsTableTableManager(
    _$KhushuDatabase db,
    $OccurrenceFollowUpsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$OccurrenceFollowUpsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$OccurrenceFollowUpsTableOrderingComposer(
                $db: db,
                $table: table,
              ),
          createComputedFieldComposer: () =>
              $$OccurrenceFollowUpsTableAnnotationComposer(
                $db: db,
                $table: table,
              ),
          updateCompanionCallback:
              ({
                Value<String> occurrenceId = const Value.absent(),
                Value<String> scheduledAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => OccurrenceFollowUpsCompanion(
                occurrenceId: occurrenceId,
                scheduledAt: scheduledAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String occurrenceId,
                required String scheduledAt,
                Value<int> rowid = const Value.absent(),
              }) => OccurrenceFollowUpsCompanion.insert(
                occurrenceId: occurrenceId,
                scheduledAt: scheduledAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<
                    $OccurrenceFollowUpsTable,
                    StoredOccurrenceFollowUp
                  >(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $OccurrenceFollowUpsTable,
                    StoredOccurrenceFollowUp
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$OccurrenceFollowUpsTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $OccurrenceFollowUpsTable,
      StoredOccurrenceFollowUp,
      $$OccurrenceFollowUpsTableFilterComposer,
      $$OccurrenceFollowUpsTableOrderingComposer,
      $$OccurrenceFollowUpsTableAnnotationComposer,
      $$OccurrenceFollowUpsTableCreateCompanionBuilder,
      $$OccurrenceFollowUpsTableUpdateCompanionBuilder,
      (
        StoredOccurrenceFollowUp,
        BaseReferences<
          _$KhushuDatabase,
          $OccurrenceFollowUpsTable,
          StoredOccurrenceFollowUp
        >,
      ),
      StoredOccurrenceFollowUp,
      PrefetchHooks Function()
    >;
typedef $$AppPreferencesTableCreateCompanionBuilder =
    AppPreferencesCompanion Function({
      required String key,
      required String value,
      Value<int> rowid,
    });
typedef $$AppPreferencesTableUpdateCompanionBuilder =
    AppPreferencesCompanion Function({
      Value<String> key,
      Value<String> value,
      Value<int> rowid,
    });

class $$AppPreferencesTableFilterComposer
    extends Composer<_$KhushuDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppPreferencesTableOrderingComposer
    extends Composer<_$KhushuDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
    column: $table.key,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppPreferencesTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $AppPreferencesTable> {
  $$AppPreferencesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$AppPreferencesTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $AppPreferencesTable,
          StoredAppPreference,
          $$AppPreferencesTableFilterComposer,
          $$AppPreferencesTableOrderingComposer,
          $$AppPreferencesTableAnnotationComposer,
          $$AppPreferencesTableCreateCompanionBuilder,
          $$AppPreferencesTableUpdateCompanionBuilder,
          (
            StoredAppPreference,
            BaseReferences<
              _$KhushuDatabase,
              $AppPreferencesTable,
              StoredAppPreference
            >,
          ),
          StoredAppPreference,
          PrefetchHooks Function()
        > {
  $$AppPreferencesTableTableManager(
    _$KhushuDatabase db,
    $AppPreferencesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppPreferencesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppPreferencesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppPreferencesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> key = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) =>
                  AppPreferencesCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback:
              ({
                required String key,
                required String value,
                Value<int> rowid = const Value.absent(),
              }) => AppPreferencesCompanion.insert(
                key: key,
                value: value,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AppPreferencesTable, StoredAppPreference>(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $AppPreferencesTable,
                    StoredAppPreference
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppPreferencesTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $AppPreferencesTable,
      StoredAppPreference,
      $$AppPreferencesTableFilterComposer,
      $$AppPreferencesTableOrderingComposer,
      $$AppPreferencesTableAnnotationComposer,
      $$AppPreferencesTableCreateCompanionBuilder,
      $$AppPreferencesTableUpdateCompanionBuilder,
      (
        StoredAppPreference,
        BaseReferences<
          _$KhushuDatabase,
          $AppPreferencesTable,
          StoredAppPreference
        >,
      ),
      StoredAppPreference,
      PrefetchHooks Function()
    >;
typedef $$StrictLocksTableCreateCompanionBuilder =
    StrictLocksCompanion Function({
      Value<int> id,
      required String occurrenceId,
      required String at,
      Value<String?> attemptedAt,
      Value<String?> outcome,
      Value<String?> reason,
    });
typedef $$StrictLocksTableUpdateCompanionBuilder =
    StrictLocksCompanion Function({
      Value<int> id,
      Value<String> occurrenceId,
      Value<String> at,
      Value<String?> attemptedAt,
      Value<String?> outcome,
      Value<String?> reason,
    });

class $$StrictLocksTableFilterComposer
    extends Composer<_$KhushuDatabase, $StrictLocksTable> {
  $$StrictLocksTableFilterComposer({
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

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnFilters(column),
  );
}

class $$StrictLocksTableOrderingComposer
    extends Composer<_$KhushuDatabase, $StrictLocksTable> {
  $$StrictLocksTableOrderingComposer({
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

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get at => $composableBuilder(
    column: $table.at,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$StrictLocksTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $StrictLocksTable> {
  $$StrictLocksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get attemptedAt => $composableBuilder(
    column: $table.attemptedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);
}

class $$StrictLocksTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $StrictLocksTable,
          StoredStrictLock,
          $$StrictLocksTableFilterComposer,
          $$StrictLocksTableOrderingComposer,
          $$StrictLocksTableAnnotationComposer,
          $$StrictLocksTableCreateCompanionBuilder,
          $$StrictLocksTableUpdateCompanionBuilder,
          (
            StoredStrictLock,
            BaseReferences<
              _$KhushuDatabase,
              $StrictLocksTable,
              StoredStrictLock
            >,
          ),
          StoredStrictLock,
          PrefetchHooks Function()
        > {
  $$StrictLocksTableTableManager(_$KhushuDatabase db, $StrictLocksTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StrictLocksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StrictLocksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StrictLocksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> occurrenceId = const Value.absent(),
                Value<String> at = const Value.absent(),
                Value<String?> attemptedAt = const Value.absent(),
                Value<String?> outcome = const Value.absent(),
                Value<String?> reason = const Value.absent(),
              }) => StrictLocksCompanion(
                id: id,
                occurrenceId: occurrenceId,
                at: at,
                attemptedAt: attemptedAt,
                outcome: outcome,
                reason: reason,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String occurrenceId,
                required String at,
                Value<String?> attemptedAt = const Value.absent(),
                Value<String?> outcome = const Value.absent(),
                Value<String?> reason = const Value.absent(),
              }) => StrictLocksCompanion.insert(
                id: id,
                occurrenceId: occurrenceId,
                at: at,
                attemptedAt: attemptedAt,
                outcome: outcome,
                reason: reason,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$StrictLocksTable, StoredStrictLock>(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $StrictLocksTable,
                    StoredStrictLock
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$StrictLocksTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $StrictLocksTable,
      StoredStrictLock,
      $$StrictLocksTableFilterComposer,
      $$StrictLocksTableOrderingComposer,
      $$StrictLocksTableAnnotationComposer,
      $$StrictLocksTableCreateCompanionBuilder,
      $$StrictLocksTableUpdateCompanionBuilder,
      (
        StoredStrictLock,
        BaseReferences<_$KhushuDatabase, $StrictLocksTable, StoredStrictLock>,
      ),
      StoredStrictLock,
      PrefetchHooks Function()
    >;
typedef $$SilenceWindowsTableCreateCompanionBuilder =
    SilenceWindowsCompanion Function({
      Value<int> id,
      required String occurrenceId,
      required String payload,
    });
typedef $$SilenceWindowsTableUpdateCompanionBuilder =
    SilenceWindowsCompanion Function({
      Value<int> id,
      Value<String> occurrenceId,
      Value<String> payload,
    });

class $$SilenceWindowsTableFilterComposer
    extends Composer<_$KhushuDatabase, $SilenceWindowsTable> {
  $$SilenceWindowsTableFilterComposer({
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

  ColumnFilters<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SilenceWindowsTableOrderingComposer
    extends Composer<_$KhushuDatabase, $SilenceWindowsTable> {
  $$SilenceWindowsTableOrderingComposer({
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

  ColumnOrderings<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get payload => $composableBuilder(
    column: $table.payload,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SilenceWindowsTableAnnotationComposer
    extends Composer<_$KhushuDatabase, $SilenceWindowsTable> {
  $$SilenceWindowsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get occurrenceId => $composableBuilder(
    column: $table.occurrenceId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);
}

class $$SilenceWindowsTableTableManager
    extends
        RootTableManager<
          _$KhushuDatabase,
          $SilenceWindowsTable,
          StoredSilenceWindow,
          $$SilenceWindowsTableFilterComposer,
          $$SilenceWindowsTableOrderingComposer,
          $$SilenceWindowsTableAnnotationComposer,
          $$SilenceWindowsTableCreateCompanionBuilder,
          $$SilenceWindowsTableUpdateCompanionBuilder,
          (
            StoredSilenceWindow,
            BaseReferences<
              _$KhushuDatabase,
              $SilenceWindowsTable,
              StoredSilenceWindow
            >,
          ),
          StoredSilenceWindow,
          PrefetchHooks Function()
        > {
  $$SilenceWindowsTableTableManager(
    _$KhushuDatabase db,
    $SilenceWindowsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SilenceWindowsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SilenceWindowsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SilenceWindowsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> occurrenceId = const Value.absent(),
                Value<String> payload = const Value.absent(),
              }) => SilenceWindowsCompanion(
                id: id,
                occurrenceId: occurrenceId,
                payload: payload,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String occurrenceId,
                required String payload,
              }) => SilenceWindowsCompanion.insert(
                id: id,
                occurrenceId: occurrenceId,
                payload: payload,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SilenceWindowsTable, StoredSilenceWindow>(table),
                  BaseReferences<
                    _$KhushuDatabase,
                    $SilenceWindowsTable,
                    StoredSilenceWindow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SilenceWindowsTableProcessedTableManager =
    ProcessedTableManager<
      _$KhushuDatabase,
      $SilenceWindowsTable,
      StoredSilenceWindow,
      $$SilenceWindowsTableFilterComposer,
      $$SilenceWindowsTableOrderingComposer,
      $$SilenceWindowsTableAnnotationComposer,
      $$SilenceWindowsTableCreateCompanionBuilder,
      $$SilenceWindowsTableUpdateCompanionBuilder,
      (
        StoredSilenceWindow,
        BaseReferences<
          _$KhushuDatabase,
          $SilenceWindowsTable,
          StoredSilenceWindow
        >,
      ),
      StoredSilenceWindow,
      PrefetchHooks Function()
    >;

class $KhushuDatabaseManager {
  final _$KhushuDatabase _db;
  $KhushuDatabaseManager(this._db);
  $$PrayerTimesProfilesTableTableManager get prayerTimesProfiles =>
      $$PrayerTimesProfilesTableTableManager(_db, _db.prayerTimesProfiles);
  $$ActionPlansTableTableManager get actionPlans =>
      $$ActionPlansTableTableManager(_db, _db.actionPlans);
  $$OccurrenceSnapshotsTableTableManager get occurrenceSnapshots =>
      $$OccurrenceSnapshotsTableTableManager(_db, _db.occurrenceSnapshots);
  $$ScheduledDeliveriesTableTableManager get scheduledDeliveries =>
      $$ScheduledDeliveriesTableTableManager(_db, _db.scheduledDeliveries);
  $$CheckInEventsTableTableManager get checkInEvents =>
      $$CheckInEventsTableTableManager(_db, _db.checkInEvents);
  $$OccurrenceFollowUpsTableTableManager get occurrenceFollowUps =>
      $$OccurrenceFollowUpsTableTableManager(_db, _db.occurrenceFollowUps);
  $$AppPreferencesTableTableManager get appPreferences =>
      $$AppPreferencesTableTableManager(_db, _db.appPreferences);
  $$StrictLocksTableTableManager get strictLocks =>
      $$StrictLocksTableTableManager(_db, _db.strictLocks);
  $$SilenceWindowsTableTableManager get silenceWindows =>
      $$SilenceWindowsTableTableManager(_db, _db.silenceWindows);
}
