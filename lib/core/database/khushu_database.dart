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

/// Immutable voluntary check-in events recorded for occurrences.
@DataClassName('StoredCheckInEvent')
class CheckInEvents extends Table {
  TextColumn get id => text()();
  TextColumn get occurrenceId => text()();
  TextColumn get type => text()();
  TextColumn get idempotencyKey => text().unique()();

  /// ISO-8601 UTC.
  TextColumn get recordedAt => text()();
  TextColumn get payload => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column<Object>>> get uniqueKeys => [
    {occurrenceId, type},
  ];
}

/// Occurrence IDs that have already used their single 5-minute follow-up.
@DataClassName('StoredOccurrenceFollowUp')
class OccurrenceFollowUps extends Table {
  TextColumn get occurrenceId => text()();

  /// ISO-8601 UTC.
  TextColumn get scheduledAt => text()();

  @override
  Set<Column<Object>> get primaryKey => {occurrenceId};
}

/// Strict Arrival locks asked of the phone, kept past their time as
/// history, with what the phone reported about each attempt.
@DataClassName('StoredStrictLock')
class StrictLocks extends Table {
  /// The arrival delivery's id.
  IntColumn get id => integer()();
  TextColumn get occurrenceId => text()();

  /// ISO-8601 UTC.
  TextColumn get at => text()();

  /// ISO-8601 UTC; null until the phone reports an attempt.
  TextColumn get attemptedAt => text().nullable()();
  TextColumn get outcome => text().nullable()();
  TextColumn get reason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Silence windows planned with the phone, kept past their time as
/// history, with what the phone reported at each start and end. Local only.
@DataClassName('StoredSilenceWindow')
class SilenceWindows extends Table {
  IntColumn get id => integer()();
  TextColumn get occurrenceId => text()();

  /// The whole record as JSON.
  TextColumn get payload => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Small device-local app preferences, one row per key (for example the
/// chosen appearance). Values are plain strings owned by their repository.
@DataClassName('StoredAppPreference')
class AppPreferences extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// The encrypted local source of truth. Open it with
/// `openEncryptedDatabase` so it is never created unencrypted.
@DriftDatabase(
  tables: [
    PrayerTimesProfiles,
    ActionPlans,
    OccurrenceSnapshots,
    ScheduledDeliveries,
    CheckInEvents,
    OccurrenceFollowUps,
    AppPreferences,
    StrictLocks,
    SilenceWindows,
  ],
)
class KhushuDatabase extends _$KhushuDatabase {
  KhushuDatabase(super.executor);

  static const activeProfileId = 1;
  static const activePlanId = 1;

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.createTable(actionPlans);
        await m.createTable(occurrenceSnapshots);
        await m.createTable(scheduledDeliveries);
      }
      if (from < 3) {
        await m.createTable(checkInEvents);
        await m.createTable(occurrenceFollowUps);
      }
      if (from < 4) {
        await m.createTable(appPreferences);
      }
      if (from < 5) {
        await m.createTable(strictLocks);
      }
      if (from < 6) {
        await m.createTable(silenceWindows);
      }
    },
  );
}
