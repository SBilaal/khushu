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

/// The encrypted local source of truth. Open it with
/// `openEncryptedDatabase` so it is never created unencrypted.
@DriftDatabase(tables: [PrayerTimesProfiles])
class KhushuDatabase extends _$KhushuDatabase {
  KhushuDatabase(super.executor);

  static const activeProfileId = 1;

  @override
  int get schemaVersion => 1;
}
