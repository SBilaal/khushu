import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/core/database/encrypted_database.dart';
import 'package:khushu/core/database/khushu_database.dart';
import 'package:khushu/features/plan/data/drift_plan_store.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/data/drift_profile_repository.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

void main() {
  late Directory dir;
  late File file;
  final key = generateDatabaseKey(Random(2));

  KhushuDatabase open() =>
      KhushuDatabase(openEncryptedDatabase(file, key, background: false));

  const calculator = AdhanPrayerTimesCalculator();
  final settings = CalculationSettings.defaultsFor(51.5);
  final profile = PrayerTimesProfile(
    location: const ScheduleLocation(
      label: 'London, England, United Kingdom',
      latitude: 51.50853,
      longitude: -0.12574,
    ),
    timeZone: 'Europe/London',
    settings: settings,
    resolved: calculator.resolve(settings),
    engine: calculator.engine,
  );

  final plan = PrayerActionPlan(
    rules: {
      Prayer.fajr: const FixedTimeRule(5, 45),
      Prayer.isha: const OffsetRule(-10),
    },
    arming: ArmingPeriod.recurring,
    armedAt: DateTime.utc(2026, 11, 15, 9, 0, 0, 123),
    completionDelayMinutes: 20,
    revision: 3,
  );

  final snapshot = OccurrenceSnapshot(
    id: 'f1c3e0aa-0000-4000-8000-000000000001',
    occurrence: PlannedOccurrence(
      prayer: Prayer.isha,
      localDate: const LocalDate(2026, 11, 15),
      timeZone: 'Europe/London',
      calculatedStart: DateTime.utc(2026, 11, 15, 18, 2, 7, 500),
      windowEnd: DateTime.utc(2026, 11, 16, 5, 22),
      actionAt: DateTime.utc(2026, 11, 15, 17, 52, 7, 500),
      rule: const OffsetRule(-10),
    ),
    profile: profile,
    createdAt: DateTime.utc(2026, 11, 15, 9),
  );

  setUp(() {
    dir = Directory.systemTemp.createTempSync('khushu-plan-db');
    file = File('${dir.path}/khushu.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('the plan, snapshots and deliveries survive reopening', () async {
    final delivery = ScheduledDelivery(
      id: 42,
      occurrenceId: snapshot.id,
      trigger: DeliveryTrigger.arrival,
      at: snapshot.actionAt,
    );
    final first = open();
    final store = DriftPlanStore(first);
    await store.savePlan(plan);
    await store.apply(addSnapshots: [snapshot], addDeliveries: [delivery]);
    await first.close();

    final second = open();
    addTearDown(second.close);
    final reopened = DriftPlanStore(second);
    expect(await reopened.loadPlan(), plan);
    final [stored] = await reopened.snapshots();
    expect(stored.id, snapshot.id);
    expect(stored.matches(snapshot.occurrence, profile), isTrue);
    expect(await reopened.deliveries(), [delivery]);
    expect(file.readAsStringSync(encoding: latin1), isNot(contains('Isha')));
  });

  test('removing a plan and its work', () async {
    final db = open();
    addTearDown(db.close);
    final store = DriftPlanStore(db);
    await store.savePlan(plan);
    await store.apply(
      addSnapshots: [snapshot],
      addDeliveries: [
        ScheduledDelivery(
          id: 7,
          occurrenceId: snapshot.id,
          trigger: DeliveryTrigger.arrival,
          at: snapshot.actionAt,
        ),
      ],
    );

    await store.clearPlan();
    await store.apply(removeSnapshotIds: [snapshot.id], removeDeliveryIds: [7]);

    expect(await store.loadPlan(), isNull);
    expect(await store.snapshots(), isEmpty);
    expect(await store.deliveries(), isEmpty);
  });

  test(
    'a version 1 database keeps its profile and gains plan tables',
    () async {
      final v1 = open();
      await DriftProfileRepository(v1).save(profile);
      for (final table in [
        'action_plans',
        'occurrence_snapshots',
        'scheduled_deliveries',
      ]) {
        await v1.customStatement('DROP TABLE $table');
      }
      await v1.customStatement('PRAGMA user_version = 1');
      await v1.close();

      final upgraded = open();
      addTearDown(upgraded.close);
      expect(await DriftProfileRepository(upgraded).load(), profile);
      await DriftPlanStore(upgraded).savePlan(plan);
      expect(await DriftPlanStore(upgraded).loadPlan(), plan);
    },
  );
}
