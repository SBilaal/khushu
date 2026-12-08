import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database/database_key_store.dart';
import 'database/encrypted_database.dart';
import 'database/khushu_database.dart';

/// Opens the encrypted local database with its key from secure storage.
Future<KhushuDatabase> openLocalDatabase({bool background = true}) async {
  final directory = await getApplicationSupportDirectory();
  await directory.create(recursive: true);
  final key = await const DatabaseKeyStore().obtainKey();
  return KhushuDatabase(
    openEncryptedDatabase(
      File(p.join(directory.path, 'khushu.sqlite')),
      key,
      background: background,
    ),
  );
}
