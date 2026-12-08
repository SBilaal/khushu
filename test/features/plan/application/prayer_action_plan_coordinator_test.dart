import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/application/prayer_action_plan_coordinator.dart';
import 'package:khushu/features/plan/domain/arrival.dart';
import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/occurrence_planner.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/data/iana_zone_converter.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';
import '../fakes.dart';

void main() {
  const calculator = AdhanPrayerTimesCalculator();
  final zones = IanaZoneConverter();
  final london = testCities.first;

  PrayerTimesProfile londonProfile([CalculationSettings? settings]) {
    final s = settings ?? CalculationSettings.defaultsFor(london.latitude);
    return PrayerTimesProfile(
      location: ScheduleLocation.fromCity(london),
      timeZone: london.timeZone,
      settings: s,
      resolved: calculator.resolve(s),
      engine: calculator.engine,
    );
  }

  late InMemoryProfileRepository profiles;
  late InMemoryPlanStore store;
  late FakeReminderScheduler reminders;
  late DateTime now;
  late PrayerActionPlanCoordinator coordinator;
  var ids = 0;

  setUp(() {
    profiles = InMemoryProfileRepository(londonProfile());
    store = InMemoryPlanStore();
    reminders = FakeReminderScheduler();
    now = testNow; // 09:00 London time, Sunday 15 November 2026.
    ids = 0;
    coordinator = PrayerActionPlanCoordinator(
      profiles: profiles,
      plans: store,
      occurrences: store,
      reminders: reminders,
      planner: OccurrencePlanner(calculator: calculator, zones: zones),
      zones: zones,
      clock: () => now,
      newId: () => 'occurrence-${++ids}',
    );
  });

  DateTime calculated(LocalDate date, DailyTime time) =>
      calculator.calculate(profiles.saved!, date)[time];

  const sunday = LocalDate(2026, 11, 15);
  List<DateTime> pendingTimes() =>
      reminders.pending.values.map((r) => r.at).toList()..sort();

  test('a recurring plan reminds at each rule\'s time, traceable to a '
      'snapshot, without changing the calculated schedule', () async {
    final status = await coordinator.arm(
      rules: {
        Prayer.dhuhr: const OffsetRule(10),
        Prayer.asr: const FixedTimeRule(14, 30),
      },
      arming: ArmingPeriod.recurring,
      completionDelayMinutes: 15,
    );

    final expected = [
      for (var day = 0; day < 3; day++) ...[
        calculated(
          sunday.addDays(day),
          DailyTime.dhuhr,
        ).add(const Duration(minutes: 10)),
        zones.instantAt('Europe/London', sunday.addDays(day), 14, 30),
      ],
    ];
    expect(pendingTimes(), expected);
    expect(status.upcoming.map((u) => u.delivery.at), expected);

    final first = status.upcoming.first;
    expect(first.occurrence.prayer, Prayer.dhuhr);
    expect(
      first.occurrence.occurrence.calculatedStart,
      calculated(sunday, DailyTime.dhuhr),
    );
    expect(first.occurrence.profile, profiles.saved);
    for (final delivery in store.deliveriesById.values) {
      expect(reminders.pending, contains(delivery.id));
      expect(store.snapshotsById, contains(delivery.occurrenceId));
    }
    expect(profiles.saved, londonProfile());
  });

  test('"next prayer" covers only the first selected prayer after arming, '
      'then finishes', () async {
    var status = await coordinator.arm(
      rules: {
        for (final p in [Prayer.fajr, Prayer.dhuhr, Prayer.isha])
          p: const OffsetRule(0),
      },
      arming: ArmingPeriod.nextPrayer,
      completionDelayMinutes: 15,
    );
    expect(pendingTimes(), [calculated(sunday, DailyTime.dhuhr)]);

    now = calculated(sunday, DailyTime.dhuhr).add(const Duration(minutes: 1));
    status = await coordinator.rebuild();

    expect(status.finished, isTrue);
    expect(reminders.pending, isEmpty);
  });

  test('"today" skips prayers already passed and ends with the day', () async {
    await coordinator.arm(
      rules: {
        Prayer.fajr: const OffsetRule(0),
        Prayer.isha: const OffsetRule(0),
      },
      arming: ArmingPeriod.today,
      completionDelayMinutes: 15,
    );
    expect(pendingTimes(), [calculated(sunday, DailyTime.isha)]);

    now = DateTime.utc(2026, 11, 16, 1);
    final status = await coordinator.rebuild();
    expect(status.finished, isTrue);
  });

  test('rebuilding again changes nothing', () async {
    await coordinator.arm(
      rules: {Prayer.maghrib: const OffsetRule(5)},
      arming: ArmingPeriod.recurring,
      completionDelayMinutes: 15,
    );
    final pendingBefore = Map.of(reminders.pending);
    final snapshotsBefore = store.snapshotsById.keys.toSet();

    await coordinator.rebuild();

    expect(reminders.pending.keys, pendingBefore.keys);
    expect(store.snapshotsById.keys.toSet(), snapshotsBefore);
  });

  test(
    'changing a rule replaces its reminders and superseded snapshots',
    () async {
      await coordinator.arm(
        rules: {Prayer.asr: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      final oldIds = reminders.pending.keys.toSet();

      await coordinator.arm(
        rules: {Prayer.asr: const OffsetRule(20)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );

      expect(reminders.pending.keys.toSet().intersection(oldIds), isEmpty);
      expect(
        pendingTimes().first,
        calculated(sunday, DailyTime.asr).add(const Duration(minutes: 20)),
      );
      expect(store.snapshotsById, hasLength(3));
      expect(store.deliveriesById, hasLength(3));
    },
  );

  test(
    'a profile change moves reminders that follow the calculated start',
    () async {
      await coordinator.arm(
        rules: {Prayer.asr: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      final standardAsr = pendingTimes().first;

      profiles.saved = londonProfile(
        CalculationSettings.defaultsFor(
          london.latitude,
        ).copyWith(madhhab: AsrMadhhab.hanafi),
      );
      final status = await coordinator.rebuild();

      expect(pendingTimes().first, isNot(standardAsr));
      expect(pendingTimes().first, calculated(sunday, DailyTime.asr));
      expect(status.upcoming.first.occurrence.profile, profiles.saved);
      expect(reminders.pending, hasLength(3));
    },
  );

  test('turning the plan off cancels every reminder', () async {
    await coordinator.arm(
      rules: {Prayer.isha: const OffsetRule(0)},
      arming: ArmingPeriod.recurring,
      completionDelayMinutes: 15,
    );

    final status = await coordinator.disarm();

    expect(status.plan, isNull);
    expect(reminders.pending, isEmpty);
    expect(store.deliveriesById, isEmpty);
  });

  test(
    'arming asks for notification permission and reports a refusal',
    () async {
      reminders
        ..allowed = false
        ..grantOnRequest = false;

      final status = await coordinator.arm(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );

      expect(reminders.permissionRequests, 1);
      expect(status.notificationsAllowed, isFalse);
      expect(status.plan, isNotNull);
    },
  );

  test('delivery ids depend on occurrence, plan revision and trigger only', () {
    int id(String occurrence, int revision) => ScheduledDelivery.idFor(
      occurrenceId: occurrence,
      planRevision: revision,
      trigger: DeliveryTrigger.arrival,
    );
    expect(id('a', 1), id('a', 1));
    expect(id('a', 1), isNot(id('a', 2)));
    expect(id('a', 1), isNot(id('b', 1)));
    expect(id('a', 1), inInclusiveRange(0, 0x7fffffff));
  });

  group('arrival flow and factual habit history', () {
    test('first arrival request exposes all three approved actions', () async {
      await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.today,
        completionDelayMinutes: 15,
      );

      final request = reminders.pending.values.single;
      expect(request.trigger, DeliveryTrigger.arrival);
      expect(request.actions, [
        ArrivalAction.beginPreparation,
        ArrivalAction.prayed,
        ArrivalAction.remindInFiveMinutes,
      ]);
      expect(request.payload.occurrenceId, 'occurrence-1');
    });

    test(
      '5-minute reminder schedules one follow-up without Remind me in 5 minutes and cannot repeat',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          completionDelayMinutes: 15,
        );
        final arrivalDelivery = store.deliveriesById.values.single;
        final dhuhrStart = calculated(sunday, DailyTime.dhuhr);

        now = dhuhrStart;
        final first = await coordinator.remindInFiveMinutes(
          arrivalDelivery.occurrenceId,
        );

        expect(first.outcome, ArrivalActionOutcome.followUpScheduled);
        expect(first.scheduledDelivery!.trigger, DeliveryTrigger.followUp);
        expect(
          first.scheduledDelivery!.at,
          dhuhrStart.add(const Duration(minutes: 5)),
        );
        expect(first.cancelledDeliveryIds, [arrivalDelivery.id]);
        expect(reminders.pending.keys, [first.scheduledDelivery!.id]);

        final followUpReq = reminders.pending.values.single;
        expect(followUpReq.trigger, DeliveryTrigger.followUp);
        expect(followUpReq.actions, [
          ArrivalAction.beginPreparation,
          ArrivalAction.prayed,
        ]);

        // Status remains unresolved after requesting the 5-minute reminder.
        final history = await coordinator.habitHistory();
        expect(history.entries.single.status, PrayerStatus.unresolved);
        expect(history.entries.single.timing, isNull);
        expect(
          history.entries.single.currentArrivalStage,
          DeliveryTrigger.followUp,
        );

        // Second request for a 5-minute reminder is refused while pending.
        final second = await coordinator.remindInFiveMinutes(
          arrivalDelivery.occurrenceId,
        );
        expect(second.outcome, ArrivalActionOutcome.followUpAlreadyUsed);
        expect(reminders.pending.keys, [first.scheduledDelivery!.id]);

        // Also refused after follow-up time passes and rebuild() runs.
        now = dhuhrStart.add(const Duration(minutes: 6));
        await coordinator.rebuild();
        final third = await coordinator.remindInFiveMinutes(
          arrivalDelivery.occurrenceId,
        );
        expect(third.outcome, ArrivalActionOutcome.followUpAlreadyUsed);
        expect(reminders.pending, isEmpty);
      },
    );

    test(
      'Begin preparation records a preparing event, schedules one completion prompt, and is idempotent',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          completionDelayMinutes: 20,
        );
        final arrivalId = store.deliveriesById.values.single.id;
        final dhuhrStart = calculated(sunday, DailyTime.dhuhr);

        now = dhuhrStart;
        final res1 = await coordinator.beginPreparation('occurrence-1');
        expect(res1.outcome, ArrivalActionOutcome.recorded);
        expect(res1.event!.type, CheckInEventType.preparing);
        expect(res1.event!.timing, isNull);
        expect(res1.cancelledDeliveryIds, [arrivalId]);
        expect(
          res1.scheduledDelivery!.trigger,
          DeliveryTrigger.completionPrompt,
        );
        expect(
          res1.scheduledDelivery!.at,
          dhuhrStart.add(const Duration(minutes: 20)),
        );
        expect(reminders.pending.keys, [res1.scheduledDelivery!.id]);
        expect(reminders.pending.values.single.actions, [ArrivalAction.prayed]);

        // Duplicate tap / second callback creates no extra event or delivery.
        now = dhuhrStart.add(const Duration(minutes: 2));
        final res2 = await coordinator.beginPreparation('occurrence-1');
        expect(res2.outcome, ArrivalActionOutcome.alreadyRecorded);
        expect(res2.event, res1.event);
        expect(store.eventsById, hasLength(1));
        expect(reminders.pending.keys, [res1.scheduledDelivery!.id]);

        // Prompt reflects completionPrompt stage; history shows preparing with no timing.
        final prompt = await coordinator.arrivalPrompt('occurrence-1');
        expect(prompt!.stage, DeliveryTrigger.completionPrompt);
        expect(prompt.availableActions, [ArrivalAction.prayed]);

        final history = await coordinator.habitHistory();
        expect(history.entries.single.status, PrayerStatus.preparing);
        expect(history.entries.single.timing, isNull);
        expect(history.summary.preparing, 1);
        expect(history.summary.preparationStartedCount, 1);
      },
    );

    test(
      'I prayed cancels all remaining deliveries, records factual timing, and is idempotent',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          completionDelayMinutes: 15,
        );
        final dhuhrStart = calculated(sunday, DailyTime.dhuhr);

        now = dhuhrStart;
        final prep = await coordinator.beginPreparation('occurrence-1');
        final completionId = prep.scheduledDelivery!.id;

        now = dhuhrStart.add(const Duration(minutes: 12));
        final prayed1 = await coordinator.recordPrayed(
          'occurrence-1',
          idempotencyKey: 'tap-1',
        );
        expect(prayed1.outcome, ArrivalActionOutcome.recorded);
        expect(prayed1.event!.type, CheckInEventType.prayed);
        expect(prayed1.event!.timing, PrayerTiming.withinWindow);
        expect(prayed1.cancelledDeliveryIds, [completionId]);
        expect(reminders.pending, isEmpty);
        expect(store.deliveriesById, isEmpty);

        // Duplicate callback (even with a different idempotencyKey) is idempotent.
        now = dhuhrStart.add(const Duration(minutes: 13));
        final prayed2 = await coordinator.recordPrayed(
          'occurrence-1',
          idempotencyKey: 'tap-2',
        );
        expect(prayed2.outcome, ArrivalActionOutcome.alreadyRecorded);
        expect(prayed2.event, prayed1.event);
        expect(store.eventsById, hasLength(2)); // 1 preparing + 1 prayed

        // Cannot start preparation or follow-up after prayed.
        final prepAfter = await coordinator.beginPreparation('occurrence-1');
        expect(prepAfter.outcome, ArrivalActionOutcome.alreadyTerminal);
        final followUpAfter = await coordinator.remindInFiveMinutes(
          'occurrence-1',
        );
        expect(followUpAfter.outcome, ArrivalActionOutcome.alreadyTerminal);
      },
    );

    test(
      'rebuild preserves pending followUp and completionPrompt across plan/profile refreshes and disarm cancels all',
      () async {
        await coordinator.arm(
          rules: {
            Prayer.dhuhr: const OffsetRule(0),
            Prayer.asr: const OffsetRule(0),
          },
          arming: ArmingPeriod.today,
          completionDelayMinutes: 30,
        );
        final dhuhrStart = calculated(sunday, DailyTime.dhuhr);

        now = dhuhrStart.add(const Duration(minutes: 1));
        final prep = await coordinator.beginPreparation('occurrence-1');
        final completionId = prep.scheduledDelivery!.id;

        // Rebuilding after actionAt passed preserves the pending completion prompt
        // and does not re-schedule arrival for Dhuhr.
        await coordinator.rebuild();
        expect(reminders.pending, contains(completionId));
        expect(
          reminders.pending.values
              .where((r) => r.occurrenceId == 'occurrence-1')
              .map((r) => r.trigger),
          [DeliveryTrigger.completionPrompt],
        );

        // Disarming cancels every delivery including completion prompts.
        await coordinator.disarm();
        expect(reminders.pending, isEmpty);
        expect(store.deliveriesById, isEmpty);
      },
    );

    test(
      'changing profile after an occurrence snapshot does not rewrite past status or timing classification',
      () async {
        await coordinator.arm(
          rules: {Prayer.asr: const OffsetRule(0)},
          arming: ArmingPeriod.recurring,
          completionDelayMinutes: 15,
        );
        final standardAsr = calculated(sunday, DailyTime.asr);
        final standardMaghrib = calculated(sunday, DailyTime.maghrib);
        final asrId = store.deliveriesById.values
            .firstWhere((d) => d.at == standardAsr)
            .occurrenceId;

        // Move clock into Standard Asr window (before Hanafi Asr!) and change
        // profile to Hanafi Asr before recording check-in.
        now = standardAsr.add(const Duration(minutes: 5));
        profiles.saved = londonProfile(
          CalculationSettings.defaultsFor(
            london.latitude,
          ).copyWith(madhhab: AsrMadhhab.hanafi),
        );
        await coordinator.rebuild();

        // Check in on the original snapshot after profile changed.
        final res = await coordinator.recordPrayed(asrId);
        expect(res.event!.timing, PrayerTiming.withinWindow);

        final history = await coordinator.habitHistory();
        final entry = history.entries.singleWhere(
          (e) => e.snapshot.id == asrId,
        );
        expect(entry.snapshot.occurrence.calculatedStart, standardAsr);
        expect(entry.snapshot.occurrence.windowEnd, standardMaghrib);
        expect(entry.snapshot.profile.settings.madhhab, AsrMadhhab.standard);
        expect(entry.timing, PrayerTiming.withinWindow);
      },
    );

    test(
      'editing a rule after a 5-minute follow-up does not schedule a duplicate arrival for that prayer today',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.recurring,
          completionDelayMinutes: 15,
        );
        final dhuhrStart = calculated(sunday, DailyTime.dhuhr);
        final sundayId = store.deliveriesById.values
            .firstWhere((d) => d.at == dhuhrStart)
            .occurrenceId;

        now = dhuhrStart;
        final followUp = await coordinator.remindInFiveMinutes(sundayId);
        expect(followUp.outcome, ArrivalActionOutcome.followUpScheduled);

        // User edits today's Dhuhr rule to +30 min while the 5-minute follow-up
        // is still pending; no second Dhuhr snapshot or arrival should be added
        // for Sunday.
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(30)},
          arming: ArmingPeriod.recurring,
          completionDelayMinutes: 15,
        );

        final sundayDhuhrSnapshots = store.snapshotsById.values
            .where((s) => s.prayer == Prayer.dhuhr && s.localDate == sunday)
            .toList();
        expect(sundayDhuhrSnapshots, hasLength(1));
        expect(
          reminders.pending.values
              .where((r) => r.occurrenceId == sundayId)
              .map((r) => r.trigger),
          [DeliveryTrigger.followUp],
        );
      },
    );

    test(
      'arrivalPrompt after windowEnd or when plan is disarmed offers I prayed only',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          completionDelayMinutes: 15,
        );
        final dhuhrEnd = calculated(sunday, DailyTime.asr);

        // After tracking window ends, manual recovery exposes only I prayed.
        now = dhuhrEnd.add(const Duration(minutes: 5));
        final afterWindow = await coordinator.arrivalPrompt('occurrence-1');
        expect(afterWindow!.availableActions, [ArrivalAction.prayed]);

        // Even inside window, if plan is turned off, only I prayed is offered.
        now = calculated(sunday, DailyTime.dhuhr);
        await coordinator.disarm();
        final disarmed = await coordinator.arrivalPrompt('occurrence-1');
        expect(disarmed!.availableActions, [ArrivalAction.prayed]);
      },
    );
  });
}
