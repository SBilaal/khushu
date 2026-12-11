import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/core/database/encrypted_database.dart';
import 'package:khushu/core/database/khushu_database.dart';
import 'package:khushu/features/plan/data/drift_plan_store.dart';
import 'package:khushu/features/plan/data/drift_silence_settings_repository.dart';
import 'package:khushu/features/plan/domain/silence.dart';
import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/domain/strict_lock.dart';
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

  test('a disarmed Strict plan survives reopening, and so does what was '
      'missing or the lock failure', () async {
    final strict =
        PrayerActionPlan(
          rules: plan.rules,
          arming: plan.arming,
          armedAt: plan.armedAt,
          tier: InterventionTier.strict,
        ).disarmStrict(
          StrictDisarm(
            at: DateTime.utc(2026, 11, 15, 9, 30),
            missing: {
              StrictRequirement.exactAlarms,
              StrictRequirement.deviceAdmin,
            },
          ),
        );
    final first = open();
    await DriftPlanStore(first).savePlan(strict);
    await first.close();

    final second = open();
    expect(await DriftPlanStore(second).loadPlan(), strict);

    // Disarmed by a lock that failed, with nothing missing.
    final failed = strict.disarmStrict(
      StrictDisarm(at: DateTime.utc(2026, 11, 16, 12), lockFailure: 'late'),
    );
    await DriftPlanStore(second).savePlan(failed);
    await second.close();
    final third = open();
    addTearDown(third.close);
    expect(await DriftPlanStore(third).loadPlan(), failed);
  });

  test('Strict lock records survive reopening, requested or attempted, '
      'and can be removed', () async {
    final requested = StrictLockRecord(
      id: 7,
      occurrenceId: snapshot.id,
      at: snapshot.actionAt,
    );
    final attempted = StrictLockRecord(
      id: 8,
      occurrenceId: snapshot.id,
      at: snapshot.actionAt.add(const Duration(days: 1)),
      attempt: StrictLockAttempt(
        attemptedAt: DateTime.utc(2026, 11, 16, 17, 52, 8),
        outcome: StrictLockOutcome.failed,
        reason: 'deviceAdminOff',
      ),
    );
    final first = open();
    await DriftPlanStore(first).apply(addStrictLocks: [requested, attempted]);
    await first.close();

    final second = open();
    addTearDown(second.close);
    final reopened = DriftPlanStore(second);
    expect(
      await reopened.strictLocks(),
      unorderedEquals([requested, attempted]),
    );
    await reopened.apply(removeStrictLockIds: [7]);
    expect(await reopened.strictLocks(), [attempted]);
  });

  test('a version 4 database keeps its plan and gains Strict lock '
      'records', () async {
    final v4 = open();
    await DriftPlanStore(v4).savePlan(plan);
    await v4.customStatement('DROP TABLE strict_locks');
    await v4.customStatement('PRAGMA user_version = 4');
    await v4.close();

    final upgraded = open();
    addTearDown(upgraded.close);
    final store = DriftPlanStore(upgraded);
    expect(await store.loadPlan(), plan);
    expect(await store.strictLocks(), isEmpty);
    final lock = StrictLockRecord(
      id: 1,
      occurrenceId: snapshot.id,
      at: snapshot.actionAt,
    );
    await store.apply(addStrictLocks: [lock]);
    expect(await store.strictLocks(), [lock]);
  });

  test('silence windows survive reopening with what the phone saw, and '
      'can be removed', () async {
    final requested = SilenceWindowRecord(
      id: 11,
      occurrenceId: snapshot.id,
      startAt: snapshot.actionAt,
      endAt: snapshot.actionAt.add(const Duration(minutes: 20)),
      level: SilenceLevel.priority,
    );
    final restored = SilenceWindowRecord(
      id: 12,
      occurrenceId: snapshot.id,
      startAt: snapshot.actionAt.add(const Duration(days: 1)),
      endAt: snapshot.actionAt.add(const Duration(days: 1, minutes: 30)),
      level: SilenceLevel.alarms,
      start: SilenceStep(
        at: DateTime.utc(2026, 11, 16, 12, 0, 1),
        outcome: SilenceOutcome.applied,
      ),
      end: SilenceStep(
        at: DateTime.utc(2026, 11, 16, 12, 30),
        outcome: SilenceOutcome.leftAlone,
        reason: 'changedByUser',
      ),
    );
    final first = open();
    await DriftPlanStore(first).apply(addSilenceWindows: [requested, restored]);
    await first.close();

    final second = open();
    addTearDown(second.close);
    final reopened = DriftPlanStore(second);
    expect(
      await reopened.silenceWindows(),
      unorderedEquals([requested, restored]),
    );
    await reopened.apply(removeSilenceWindowIds: [11]);
    expect(await reopened.silenceWindows(), [restored]);
  });

  test('silence settings stay on this phone and survive reopening', () async {
    final first = open();
    expect(
      await DriftSilenceSettingsRepository(first).load(),
      SilenceSettings(),
    );
    final settings = SilenceSettings(
      minutes: {Prayer.dhuhr: 20, Prayer.isha: 45},
      level: SilenceLevel.alarms,
    );
    await DriftSilenceSettingsRepository(first).save(settings);
    await first.close();

    final second = open();
    addTearDown(second.close);
    expect(await DriftSilenceSettingsRepository(second).load(), settings);
  });

  test('a version 5 database keeps its plan and gains silence '
      'windows', () async {
    final v5 = open();
    await DriftPlanStore(v5).savePlan(plan);
    await v5.customStatement('DROP TABLE silence_windows');
    await v5.customStatement('PRAGMA user_version = 5');
    await v5.close();

    final upgraded = open();
    addTearDown(upgraded.close);
    final store = DriftPlanStore(upgraded);
    expect(await store.loadPlan(), plan);
    expect(await store.silenceWindows(), isEmpty);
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

  test(
    'check-in events and follow-ups survive reopening and remain encrypted',
    () async {
      final prep = CheckInEvent(
        id: 'evt-prep-1',
        occurrenceId: snapshot.id,
        prayer: Prayer.isha,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.preparing,
        recordedAt: DateTime.utc(2026, 11, 15, 17, 52, 10),
        idempotencyKey: 'key-prep-1',
        timing: null,
        planAdherence: PlanAdherence.atPlannedTime,
      );
      final prayed = CheckInEvent(
        id: 'evt-prayed-1',
        occurrenceId: snapshot.id,
        prayer: Prayer.isha,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.prayed,
        recordedAt: DateTime.utc(2026, 11, 15, 18, 12),
        idempotencyKey: 'key-prayed-1',
        timing: PrayerTiming.withinWindow,
        planAdherence: PlanAdherence.afterPlannedTime,
      );

      final first = open();
      final store = DriftPlanStore(first);
      await store.apply(
        addSnapshots: [snapshot],
        addEvents: [prep, prayed],
        markFollowUpOccurrenceIds: [snapshot.id],
      );
      await first.close();

      final second = open();
      addTearDown(second.close);
      final reopened = DriftPlanStore(second);
      expect(await reopened.events(), unorderedEquals([prep, prayed]));
      expect(await reopened.followUpOccurrenceIds(), {snapshot.id});
      final raw = file.readAsStringSync(encoding: latin1);
      expect(raw, isNot(contains('withinWindow')));
      expect(raw, isNot(contains('key-prayed-1')));
    },
  );

  test(
    'duplicate idempotencyKey or occurrence+type check-ins are ignored',
    () async {
      final db = open();
      addTearDown(db.close);
      final store = DriftPlanStore(db);

      final first = CheckInEvent(
        id: 'evt-1',
        occurrenceId: snapshot.id,
        prayer: Prayer.isha,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.prayed,
        recordedAt: DateTime.utc(2026, 11, 15, 18, 12),
        idempotencyKey: 'notification:42:prayed',
        timing: PrayerTiming.withinWindow,
        planAdherence: PlanAdherence.afterPlannedTime,
      );
      final dupKey = CheckInEvent(
        id: 'evt-2',
        occurrenceId: snapshot.id,
        prayer: Prayer.isha,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.preparing,
        recordedAt: DateTime.utc(2026, 11, 15, 18, 13),
        idempotencyKey: 'notification:42:prayed',
        timing: null,
        planAdherence: PlanAdherence.afterPlannedTime,
      );
      final dupType = CheckInEvent(
        id: 'evt-3',
        occurrenceId: snapshot.id,
        prayer: Prayer.isha,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.prayed,
        recordedAt: DateTime.utc(2026, 11, 15, 18, 14),
        idempotencyKey: 'other-key',
        timing: PrayerTiming.withinWindow,
        planAdherence: PlanAdherence.afterPlannedTime,
      );

      await store.apply(addSnapshots: [snapshot], addEvents: [first]);
      await store.apply(addEvents: [dupKey, dupType]);
      await store.apply(markFollowUpOccurrenceIds: [snapshot.id]);
      await store.apply(markFollowUpOccurrenceIds: [snapshot.id]);

      expect(await store.events(), [first]);
      expect(await store.followUpOccurrenceIds(), {snapshot.id});
    },
  );

  test('a preparation is not added once "I prayed" is stored', () async {
    final db = open();
    addTearDown(db.close);
    final store = DriftPlanStore(db);
    final prayed = CheckInEvent(
      id: 'evt-prayed',
      occurrenceId: snapshot.id,
      prayer: Prayer.isha,
      localDate: const LocalDate(2026, 11, 15),
      timeZone: 'Europe/London',
      type: CheckInEventType.prayed,
      recordedAt: DateTime.utc(2026, 11, 15, 18, 12),
      idempotencyKey: 'notification:42:prayed',
      timing: PrayerTiming.withinWindow,
      planAdherence: PlanAdherence.afterPlannedTime,
    );
    final lateStart = CheckInEvent(
      id: 'evt-prep',
      occurrenceId: snapshot.id,
      prayer: Prayer.isha,
      localDate: const LocalDate(2026, 11, 15),
      timeZone: 'Europe/London',
      type: CheckInEventType.preparing,
      recordedAt: DateTime.utc(2026, 11, 15, 18, 13),
      idempotencyKey: '${snapshot.id}:preparing',
      timing: null,
      planAdherence: PlanAdherence.afterPlannedTime,
    );

    await store.apply(addSnapshots: [snapshot], addEvents: [prayed]);
    await store.apply(addEvents: [lateStart]);

    expect(await store.events(), [prayed]);
  });

  test(
    'a version 2 database keeps its data and gains check-in tables',
    () async {
      final v2 = open();
      final oldStore = DriftPlanStore(v2);
      await DriftProfileRepository(v2).save(profile);
      await oldStore.savePlan(plan);
      await oldStore.apply(addSnapshots: [snapshot]);
      for (final table in ['check_in_events', 'occurrence_follow_ups']) {
        await v2.customStatement('DROP TABLE $table');
      }
      await v2.customStatement('PRAGMA user_version = 2');
      await v2.close();

      final upgraded = open();
      addTearDown(upgraded.close);
      final store = DriftPlanStore(upgraded);
      expect(await DriftProfileRepository(upgraded).load(), profile);
      expect(await store.loadPlan(), plan);
      expect((await store.snapshots()).single.id, snapshot.id);

      final event = CheckInEvent(
        id: 'evt-v3',
        occurrenceId: snapshot.id,
        prayer: Prayer.isha,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.preparing,
        recordedAt: DateTime.utc(2026, 11, 15, 17, 52),
        idempotencyKey: 'v3-key',
        timing: null,
        planAdherence: PlanAdherence.atPlannedTime,
      );
      await store.apply(
        addEvents: [event],
        markFollowUpOccurrenceIds: [snapshot.id],
      );
      expect(await store.events(), [event]);
      expect(await store.followUpOccurrenceIds(), {snapshot.id});
    },
  );
}
