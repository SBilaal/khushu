import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

/// Thrown when the database cannot be opened with encryption, for example
/// when a build ships plain SQLite instead of SQLite3MultipleCiphers.
final class DatabaseEncryptionUnavailable implements Exception {
  const DatabaseEncryptionUnavailable(this.message);

  final String message;

  @override
  String toString() => 'DatabaseEncryptionUnavailable: $message';
}

final _hexKey = RegExp(r'^[0-9a-f]{64}$');

/// A random 256-bit key as 64 lowercase hex characters.
String generateDatabaseKey([Random? random]) {
  final source = random ?? Random.secure();
  return List.generate(
    32,
    (_) => source.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

/// Opens [file] encrypted with [hexKey].
///
/// Fails closed: if the encrypting SQLite build is missing, or the key does
/// not match the file, opening throws instead of continuing unencrypted.
QueryExecutor openEncryptedDatabase(
  File file,
  String hexKey, {
  bool background = true,
}) {
  if (!_hexKey.hasMatch(hexKey)) {
    throw ArgumentError.value('<redacted>', 'hexKey', 'must be 64 hex digits');
  }
  void setup(Database db) => applyDatabaseKey(db, hexKey);
  return background
      ? NativeDatabase.createInBackground(file, setup: setup)
      : NativeDatabase(file, setup: setup);
}

/// Keys an open connection and proves the key unlocks it.
void applyDatabaseKey(Database db, String hexKey) {
  final cipher = db.select('PRAGMA cipher');
  if (cipher.isEmpty) {
    throw const DatabaseEncryptionUnavailable(
      'SQLite was built without encryption support.',
    );
  }
  db.execute("PRAGMA hexkey = '$hexKey'");
  db.execute('PRAGMA busy_timeout = 5000');
  // Reading the schema fails here, not later, when the key is wrong.
  db.select('SELECT count(*) FROM sqlite_master');
}
