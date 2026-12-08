import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/khushu_database.dart';
import '../domain/ports.dart';
import '../domain/prayer_times_profile.dart';

/// Stores the active profile in the encrypted local database.
final class DriftProfileRepository implements PrayerTimesProfileRepository {
  DriftProfileRepository(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final KhushuDatabase _db;
  final DateTime Function() _clock;

  @override
  Future<PrayerTimesProfile?> load() async {
    final row =
        await (_db.select(_db.prayerTimesProfiles)
              ..where((p) => p.id.equals(KhushuDatabase.activeProfileId)))
            .getSingleOrNull();
    if (row == null) return null;
    return PrayerTimesProfile.fromJson(
      (jsonDecode(row.payload) as Map).cast<String, Object?>(),
    );
  }

  @override
  Future<void> save(PrayerTimesProfile profile) => _db
      .into(_db.prayerTimesProfiles)
      .insertOnConflictUpdate(
        PrayerTimesProfilesCompanion.insert(
          id: const Value(KhushuDatabase.activeProfileId),
          payload: jsonEncode(profile.toJson()),
          savedAt: _clock().toUtc(),
        ),
      );
}
