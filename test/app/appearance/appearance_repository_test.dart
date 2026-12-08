import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/appearance/appearance_repository.dart';
import 'package:khushu/core/database/encrypted_database.dart';
import 'package:khushu/core/database/khushu_database.dart';
import 'package:khushu/features/plan/data/drift_plan_store.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';

void main() {
  late Directory dir;
  late File file;
  final key = generateDatabaseKey(Random(4));

  KhushuDatabase open() =>
      KhushuDatabase(openEncryptedDatabase(file, key, background: false));

  setUp(() {
    dir = Directory.systemTemp.createTempSync('khushu-appearance-db');
    file = File('${dir.path}/khushu.sqlite');
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('nothing is saved until a choice is made', () async {
    final db = open();
    addTearDown(db.close);
    expect(await DriftAppearanceRepository(db).load(), isNull);
  });

  test('the latest choice survives reopening the database', () async {
    final first = open();
    final repository = DriftAppearanceRepository(first);
    await repository.save(ThemeMode.dark);
    expect(await repository.load(), ThemeMode.dark);
    await first.close();

    final reopened = open();
    addTearDown(reopened.close);
    final again = DriftAppearanceRepository(reopened);
    expect(await again.load(), ThemeMode.dark);
    await again.save(ThemeMode.light);
    expect(await again.load(), ThemeMode.light);
  });

  test('a version 3 database keeps its data and gains preferences', () async {
    final plan = PrayerActionPlan(
      rules: {Prayer.isha: const OffsetRule(-10)},
      arming: ArmingPeriod.recurring,
      armedAt: DateTime.utc(2026, 12, 8, 9),
      completionDelayMinutes: 20,
      revision: 1,
    );
    final v3 = open();
    await DriftPlanStore(v3).savePlan(plan);
    await v3.customStatement('DROP TABLE app_preferences');
    await v3.customStatement('PRAGMA user_version = 3');
    await v3.close();

    final upgraded = open();
    addTearDown(upgraded.close);
    expect(await DriftPlanStore(upgraded).loadPlan(), plan);
    final repository = DriftAppearanceRepository(upgraded);
    expect(await repository.load(), isNull);
    await repository.save(ThemeMode.dark);
    expect(await repository.load(), ThemeMode.dark);
  });
}
