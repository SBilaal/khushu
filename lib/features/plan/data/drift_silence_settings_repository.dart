import 'dart:convert';

import '../../../core/database/khushu_database.dart';
import '../domain/plan_ports.dart';
import '../domain/silence.dart';

/// Stores silence settings in the encrypted local database. They are
/// device state, so nothing here is ever synced.
final class DriftSilenceSettingsRepository
    implements SilenceSettingsRepository {
  DriftSilenceSettingsRepository(this._db);

  static const _key = 'silence_settings';

  final KhushuDatabase _db;

  @override
  Future<SilenceSettings> load() async {
    final row = await (_db.select(
      _db.appPreferences,
    )..where((p) => p.key.equals(_key))).getSingleOrNull();
    if (row == null) return SilenceSettings();
    return SilenceSettings.fromJson(
      jsonDecode(row.value) as Map<String, Object?>,
    );
  }

  @override
  Future<void> save(SilenceSettings settings) => _db
      .into(_db.appPreferences)
      .insertOnConflictUpdate(
        AppPreferencesCompanion.insert(
          key: _key,
          value: jsonEncode(settings.toJson()),
        ),
      );
}
