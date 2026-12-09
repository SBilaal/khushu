import '../../../core/database/khushu_database.dart';
import '../domain/notification_wording.dart';
import '../domain/plan_ports.dart';

/// Stores the lock-screen wording in the encrypted local database.
final class DriftNotificationWordingRepository
    implements NotificationWordingRepository {
  DriftNotificationWordingRepository(this._db);

  static const _key = 'notification_wording';

  final KhushuDatabase _db;

  @override
  Future<NotificationWording> load() async {
    final row = await (_db.select(
      _db.appPreferences,
    )..where((p) => p.key.equals(_key))).getSingleOrNull();
    return NotificationWording.values
            .where((w) => w.name == row?.value)
            .firstOrNull ??
        NotificationWording.detailed;
  }

  @override
  Future<void> save(NotificationWording wording) => _db
      .into(_db.appPreferences)
      .insertOnConflictUpdate(
        AppPreferencesCompanion.insert(key: _key, value: wording.name),
      );
}
