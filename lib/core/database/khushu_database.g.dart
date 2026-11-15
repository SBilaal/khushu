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

abstract class _$KhushuDatabase extends GeneratedDatabase {
  _$KhushuDatabase(QueryExecutor e) : super(e);
  $KhushuDatabaseManager get managers => $KhushuDatabaseManager(this);
  late final $PrayerTimesProfilesTable prayerTimesProfiles =
      $PrayerTimesProfilesTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [prayerTimesProfiles];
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

class $KhushuDatabaseManager {
  final _$KhushuDatabase _db;
  $KhushuDatabaseManager(this._db);
  $$PrayerTimesProfilesTableTableManager get prayerTimesProfiles =>
      $$PrayerTimesProfilesTableTableManager(_db, _db.prayerTimesProfiles);
}
