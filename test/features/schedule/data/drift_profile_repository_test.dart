import 'dart:io';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/core/database/database_key_store.dart';
import 'package:khushu/core/database/encrypted_database.dart';
import 'package:khushu/core/database/khushu_database.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/data/drift_profile_repository.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

void main() {
  late Directory dir;
  late File file;
  final key = generateDatabaseKey(Random(1));

  KhushuDatabase open(String hexKey) =>
      KhushuDatabase(openEncryptedDatabase(file, hexKey, background: false));

  PrayerTimesProfile sampleProfile() {
    const calculator = AdhanPrayerTimesCalculator();
    final settings = CalculationSettings.defaultsFor(
      51.5,
    ).copyWith(madhhab: AsrMadhhab.hanafi).withOffset(DailyTime.isha, -4);
    return PrayerTimesProfile(
      location: const ScheduleLocation(
        sourceCityId: 2643743,
        label: 'London, England, United Kingdom',
        latitude: 51.50853,
        longitude: -0.12574,
      ),
      timeZone: 'Europe/London',
      settings: settings,
      resolved: calculator.resolve(settings),
      engine: calculator.engine,
    );
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('khushu-db');
    file = File('${dir.path}/khushu.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('nothing is saved on first launch', () async {
    final db = open(key);
    addTearDown(db.close);
    expect(await DriftProfileRepository(db).load(), isNull);
  });

  test('a saved profile, including resolved inputs and engine version, '
      'survives closing and reopening the database', () async {
    final profile = sampleProfile();
    final first = open(key);
    await DriftProfileRepository(first).save(profile);
    await first.close();

    final reopened = open(key);
    addTearDown(reopened.close);
    final loaded = await DriftProfileRepository(reopened).load();

    expect(loaded, profile);
    expect(loaded!.engine.version, AdhanPrayerTimesCalculator.engineVersion);
    expect(loaded.resolved.fajrAngle, 18);
  });

  test('saving again replaces the single active profile', () async {
    final db = open(key);
    addTearDown(db.close);
    final repository = DriftProfileRepository(db);
    final profile = sampleProfile();
    await repository.save(profile);
    final changed = PrayerTimesProfile(
      location: profile.location,
      timeZone: profile.timeZone,
      settings: profile.settings.copyWith(madhhab: AsrMadhhab.standard),
      resolved: profile.resolved,
      engine: profile.engine,
    );
    await repository.save(changed);

    expect(await repository.load(), changed);
    expect(await db.select(db.prayerTimesProfiles).get(), hasLength(1));
  });

  test('the file on disk is encrypted and needs the right key', () async {
    final db = open(key);
    await DriftProfileRepository(db).save(sampleProfile());
    await db.close();

    final raw = String.fromCharCodes(file.readAsBytesSync());
    expect(raw, isNot(startsWith('SQLite format 3')));
    expect(raw, isNot(contains('London')));
    expect(raw, isNot(contains('Europe/London')));

    final wrong = open(generateDatabaseKey(Random(2)));
    await expectLater(
      DriftProfileRepository(wrong).load(),
      throwsA(isA<Exception>()),
    );
    await wrong.close();
  });

  test('rejects keys that are not 64 hex digits', () {
    expect(() => openEncryptedDatabase(file, 'secret'), throwsArgumentError);
  });

  test('the key store creates a key once and reuses it', () async {
    FlutterSecureStorage.setMockInitialValues({});
    const store = DatabaseKeyStore();

    final first = await store.obtainKey();
    final second = await store.obtainKey();

    expect(first, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(second, first);
  });
}
