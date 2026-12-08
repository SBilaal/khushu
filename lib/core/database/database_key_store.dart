import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'encrypted_database.dart';

/// Holds the local database key in platform secure storage (Android
/// Keystore, iOS Keychain), never in the database or app files.
final class DatabaseKeyStore {
  const DatabaseKeyStore([this._storage = const FlutterSecureStorage()]);

  static const storageKey = 'khushu.database.key.v1';

  final FlutterSecureStorage _storage;

  /// The existing key, or a newly generated one saved for next launch.
  Future<String> obtainKey() async {
    final existing = await _storage.read(key: storageKey);
    if (existing != null) return existing;
    final created = generateDatabaseKey();
    await _storage.write(key: storageKey, value: created);
    return created;
  }
}
