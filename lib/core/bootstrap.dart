import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../features/schedule/data/drift_profile_repository.dart';
import '../features/schedule/domain/ports.dart';
import 'database/database_key_store.dart';
import 'database/encrypted_database.dart';
import 'database/khushu_database.dart';

/// Opens the encrypted local database with its key from secure storage.
Future<PrayerTimesProfileRepository> openLocalProfileRepository() async {
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  final key = await const DatabaseKeyStore().obtainKey();
  final database = KhushuDatabase(
    openEncryptedDatabase(File(p.join(directory.path, 'khushu.sqlite')), key),
  );
  return DriftProfileRepository(database);
}
