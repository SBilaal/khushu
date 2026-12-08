import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/core/database/khushu_database.dart';

/// Remembers the person's chosen appearance on this device.
abstract interface class AppearanceRepository {
  /// The saved choice, or null if none has been made.
  Future<ThemeMode?> load();

  Future<void> save(ThemeMode mode);
}

/// Stores the appearance in the encrypted local database.
final class DriftAppearanceRepository implements AppearanceRepository {
  DriftAppearanceRepository(this._db);

  static const _key = 'appearance';

  // Stored as stable words, not enum indexes or ThemeMode names, so the
  // values stay meaningful if the enum changes.
  static const _earthbound = 'earthbound';
  static const _night = 'night';

  final KhushuDatabase _db;

  @override
  Future<ThemeMode?> load() async {
    final row = await (_db.select(
      _db.appPreferences,
    )..where((p) => p.key.equals(_key))).getSingleOrNull();
    return switch (row?.value) {
      _earthbound => ThemeMode.light,
      _night => ThemeMode.dark,
      _ => null,
    };
  }

  @override
  Future<void> save(ThemeMode mode) => _db
      .into(_db.appPreferences)
      .insertOnConflictUpdate(
        AppPreferencesCompanion.insert(
          key: _key,
          value: mode == ThemeMode.dark ? _night : _earthbound,
        ),
      );
}

final appearanceRepositoryProvider = Provider<AppearanceRepository>(
  (ref) => throw StateError('appearanceRepositoryProvider must be overridden.'),
);
