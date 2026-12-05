import 'package:drift/drift.dart';

part 'khushu_database.g.dart';

/// The single active `PrayerTimesProfile`, stored as versioned JSON.
@DataClassName('StoredProfile')
class PrayerTimesProfiles extends Table {
  /// Always [KhushuDatabase.activeProfileId]; v1 has one profile per device.
  IntColumn get id => integer()();
  TextColumn get payload => text()();
  DateTimeColumn get savedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The single active `PrayerActionPlan`, stored as versioned JSON.
@DataClassName('StoredActionPlan')
class ActionPlans extends Table {
  /// Always [KhushuDatabase.activePlanId].
  IntColumn get id => integer()();
  TextColumn get payload => text()();
  DateTimeColumn get savedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Occurrence snapshots, kept once work is scheduled for an occurrence.
@DataClassName('StoredOccurrenceSnapshot')
class OccurrenceSnapshots extends Table {
  TextColumn get id => text()();
  TextColumn get prayer => text()();
  TextColumn get localDate => text()();
  TextColumn get payload => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Bookkeeping for scheduled OS notifications.
@DataClassName('StoredDelivery')
class ScheduledDeliveries extends Table {
  IntColumn get id => integer()();
  TextColumn get occurrenceId => text()();
  TextColumn get trigger => text()();

  /// ISO-8601 UTC, to keep sub-second precision.
  TextColumn get at => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The encrypted local source of truth. Open it with
/// `openEncryptedDatabase` so it is never created unencrypted.
@DriftDatabase(
  tables: [
    PrayerTimesProfiles,
    ActionPlans,
    OccurrenceSnapshots,
    ScheduledDeliveries,
  ],
)
class KhushuDatabase extends _$KhushuDatabase {
  KhushuDatabase(super.executor);

  static const activeProfileId = 1;
  static const activePlanId = 1;

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(actionPlans);
        await m.createTable(occurrenceSnapshots);
        await m.createTable(scheduledDeliveries);
      }
    },
  );
}
