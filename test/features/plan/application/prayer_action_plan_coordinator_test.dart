import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/application/prayer_action_plan_coordinator.dart';
import 'package:khushu/features/plan/domain/arrival.dart';
import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/notification_wording.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/domain/occurrence_planner.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/domain/silence.dart';
import 'package:khushu/features/plan/domain/strict_lock.dart';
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
  late FakeStrictLock strict;
  late FakeSilenceControl silence;
  late InMemorySilenceSettingsRepository silenceSettings;
  late InMemoryNotificationWordingRepository wording;
  late DateTime now;
  late PrayerActionPlanCoordinator coordinator;
  var ids = 0;

  setUp(() {
    profiles = InMemoryProfileRepository(londonProfile());
    store = InMemoryPlanStore();
    reminders = FakeReminderScheduler();
    strict = FakeStrictLock();
    silence = FakeSilenceControl();
    silenceSettings = InMemorySilenceSettingsRepository();
    wording = InMemoryNotificationWordingRepository();
    now = testNow; // 09:00 London time, Sunday 15 November 2026.
    ids = 0;
    coordinator = PrayerActionPlanCoordinator(
      profiles: profiles,
      plans: store,
      occurrences: store,
      reminders: reminders,
      strictLock: strict,
      silence: silence,
      silenceSettings: silenceSettings,
      wording: wording,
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
      for (var day = 0; day < 7; day++) ...[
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
      expect(store.snapshotsById, hasLength(7));
      expect(store.deliveriesById, hasLength(7));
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
      expect(reminders.pending, hasLength(7));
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

  test(
    'the plan status says whether reminders can arrive to the minute',
    () async {
      reminders.exactAllowed = false;
      var status = await coordinator.arm(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      expect(status.exactTimingAllowed, isFalse);

      reminders.exactAllowed = true;
      status = await coordinator.rebuild();
      expect(status.exactTimingAllowed, isTrue);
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

  group('reliable scheduling and recovery', () {
    Iterable<(Prayer, LocalDate)> snapshotKeys() =>
        store.snapshotsById.values.map((s) => (s.prayer, s.localDate));

    test('a restart after reminders were lost restores them and moves a '
        'recurring plan forward, without duplicating occurrences', () async {
      await coordinator.arm(
        rules: {Prayer.maghrib: const OffsetRule(5)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      // A reboot or a force stop can drop every pending notification.
      reminders.pending.clear();
      now = now.add(const Duration(days: 1));

      final status = await coordinator.rebuild();

      final monday = sunday.addDays(1);
      final expected = [
        for (var day = 0; day < 7; day++)
          calculated(
            monday.addDays(day),
            DailyTime.maghrib,
          ).add(const Duration(minutes: 5)),
      ];
      expect(pendingTimes(), expected);
      expect(status.upcoming.map((u) => u.delivery.at), expected);
      // Sunday's reminder is past; it stays as history, once.
      expect(snapshotKeys().toList(), unorderedEquals(snapshotKeys().toSet()));
      expect(snapshotKeys(), contains((Prayer.maghrib, sunday)));
    });

    test('moving the prayer location to another time zone moves future '
        'reminders and keeps past occurrences as they were', () async {
      await coordinator.arm(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      // Sunday's Isha reminder in London has come and gone, unanswered.
      now = calculated(sunday, DailyTime.isha).add(const Duration(minutes: 30));
      final londonSunday = store.snapshotsById.values.singleWhere(
        (s) => s.localDate == sunday,
      );

      final toronto = testCities[1];
      final s = CalculationSettings.defaultsFor(toronto.latitude);
      profiles.saved = PrayerTimesProfile(
        location: ScheduleLocation.fromCity(toronto),
        timeZone: toronto.timeZone,
        settings: s,
        resolved: calculator.resolve(s),
        engine: calculator.engine,
      );
      await coordinator.rebuild();

      expect(
        reminders.pending.values.map((r) => r.occurrenceId).toSet(),
        everyElement(
          predicate<String>(
            (id) =>
                store.snapshotsById[id]!.occurrence.timeZone ==
                'America/Toronto',
          ),
        ),
      );
      // London's Sunday Isha arrived unanswered and stays as it was; Isha
      // has not begun in Toronto yet, so it is reminded there.
      expect(store.snapshotsById[londonSunday.id], londonSunday);
      final torontoSunday = store.snapshotsById.values.singleWhere(
        (s) =>
            s.localDate == sunday && s.occurrence.timeZone == toronto.timeZone,
      );
      expect(
        reminders.pending.values.map((r) => r.occurrenceId),
        contains(torontoSunday.id),
      );
    });

    test(
      'two "I prayed" taps at the same moment record one check-in',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          completionDelayMinutes: 15,
        );
        now = calculated(sunday, DailyTime.dhuhr);

        final results = await Future.wait([
          coordinator.handleArrivalAction(
            occurrenceId: 'occurrence-1',
            action: ArrivalAction.prayed,
            idempotencyKey: 'notification:1:prayed',
          ),
          coordinator.handleArrivalAction(
            occurrenceId: 'occurrence-1',
            action: ArrivalAction.prayed,
          ),
        ]);

        expect(results.map((r) => r.outcome), [
          ArrivalActionOutcome.recorded,
          ArrivalActionOutcome.alreadyRecorded,
        ]);
        expect(store.eventsById.values, hasLength(1));
        expect(results.last.event, store.eventsById.values.single);
      },
    );

    test(
      '"Begin preparation" and "I prayed" racing leave no reminder behind',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          completionDelayMinutes: 15,
        );
        now = calculated(sunday, DailyTime.dhuhr);

        await Future.wait([
          coordinator.beginPreparation('occurrence-1'),
          coordinator.recordPrayed('occurrence-1'),
          coordinator.rebuild(),
        ]);

        expect(reminders.pending, isEmpty);
        expect(store.deliveriesById, isEmpty);
      },
    );

    test(
      'a check-in saved by another process first is reported, not repeated',
      () async {
        await coordinator.arm(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          completionDelayMinutes: 15,
        );
        now = calculated(sunday, DailyTime.dhuhr);
        // The notification's background isolate, with its own coordinator.
        final background = PrayerActionPlanCoordinator(
          profiles: profiles,
          plans: store,
          occurrences: store,
          reminders: reminders,
          strictLock: strict,
          silence: silence,
          silenceSettings: silenceSettings,
          wording: wording,
          planner: OccurrencePlanner(calculator: calculator, zones: zones),
          zones: zones,
          clock: () => now,
          newId: () => 'background-event',
        );
        store.beforeApply = () async {
          await background.recordPrayed(
            'occurrence-1',
            idempotencyKey: 'notification:1:prayed',
          );
        };

        final result = await coordinator.recordPrayed('occurrence-1');

        expect(result.outcome, ArrivalActionOutcome.alreadyRecorded);
        expect(result.event!.id, 'background-event');
        expect(store.eventsById.keys, ['background-event']);
      },
    );

    test('"Begin preparation" after another process recorded "I prayed" '
        'leaves no preparation and no prompt', () async {
      await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.today,
        completionDelayMinutes: 15,
      );
      now = calculated(sunday, DailyTime.dhuhr);
      final background = PrayerActionPlanCoordinator(
        profiles: profiles,
        plans: store,
        occurrences: store,
        reminders: reminders,
        strictLock: strict,
        silence: silence,
        silenceSettings: silenceSettings,
        wording: wording,
        planner: OccurrencePlanner(calculator: calculator, zones: zones),
        zones: zones,
        clock: () => now,
        newId: () => 'background-event',
      );
      store.beforeApply = () async {
        await background.recordPrayed('occurrence-1');
      };

      final result = await coordinator.beginPreparation('occurrence-1');

      expect(result.outcome, ArrivalActionOutcome.alreadyTerminal);
      expect(store.eventsById.values.map((e) => e.type), [
        CheckInEventType.prayed,
      ]);
      expect(reminders.pending, isEmpty);
    });

    test('open check-ins are past occurrences of the last seven days without '
        '"I prayed", newest first; a late check-in closes one', () async {
      await coordinator.arm(
        rules: {
          Prayer.dhuhr: const OffsetRule(0),
          Prayer.isha: const OffsetRule(0),
        },
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      String idOf(Prayer prayer, LocalDate date) => store.snapshotsById.values
          .firstWhere((s) => s.prayer == prayer && s.localDate == date)
          .id;
      final monday = sunday.addDays(1);
      final tuesday = sunday.addDays(2);

      now = calculated(sunday, DailyTime.dhuhr);
      await coordinator.recordPrayed(idOf(Prayer.dhuhr, sunday));
      now = calculated(monday, DailyTime.dhuhr);
      await coordinator.beginPreparation(idOf(Prayer.dhuhr, monday));

      // Tuesday 13:00 London, inside Dhuhr's window.
      now = DateTime.utc(2026, 11, 17, 13);
      var open = await coordinator.openCheckIns();
      expect(
        [for (final e in open) (e.snapshot.prayer, e.snapshot.localDate)],
        [
          (Prayer.dhuhr, tuesday),
          (Prayer.isha, monday),
          (Prayer.dhuhr, monday), // preparing, still open
          (Prayer.isha, sunday),
        ],
      );
      expect(open[1].timingIfPrayedAt(now), PrayerTiming.afterWindow);
      expect(open.first.timingIfPrayedAt(now), PrayerTiming.withinWindow);

      final late = await coordinator.recordPrayed(idOf(Prayer.isha, sunday));
      expect(late.event!.timing, PrayerTiming.afterWindow);
      open = await coordinator.openCheckIns();
      expect(open.map((e) => e.snapshot.localDate), isNot(contains(sunday)));

      // A week on, older days are no longer offered.
      now = DateTime.utc(2026, 11, 23, 13);
      open = await coordinator.openCheckIns();
      expect(
        open.map((e) => e.snapshot.localDate),
        everyElement(
          predicate<LocalDate>(
            (d) => d.compareTo(const LocalDate(2026, 11, 17)) >= 0,
          ),
        ),
      );
    });
  });

  group('Focused Arrival and lock-screen wording', () {
    test('detailed wording names the prayer; discreet hides the prayer, '
        'its status and the actions', () async {
      await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.today,
        completionDelayMinutes: 15,
      );
      var arrival = reminders.pending.values.single;
      expect(arrival.title, 'Dhuhr · your action time');
      expect(arrival.body, 'Make room for prayer.');
      expect(arrival.actions, hasLength(3));

      wording.saved = NotificationWording.discreet;
      final status = await coordinator.rebuild();
      expect(status.wording, NotificationWording.discreet);
      arrival = reminders.pending.values.single;
      expect(arrival.title, 'A reminder is waiting.');
      expect(arrival.body, 'Open to respond.');
      expect(arrival.actions, isEmpty);

      now = calculated(sunday, DailyTime.dhuhr);
      await coordinator.beginPreparation('occurrence-1');
      final prompt = reminders.pending.values.single;
      expect(prompt.trigger, DeliveryTrigger.completionPrompt);
      expect(prompt.title, 'A reminder is waiting.');
      expect('${prompt.title} ${prompt.body}', isNot(contains('Dhuhr')));
    });

    test('only a detailed Focused arrival takes over; Discreet and later '
        'Focused reminders stay high priority', () async {
      await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.today,
        completionDelayMinutes: 15,
        tier: InterventionTier.focused,
      );
      expect(
        reminders.pending.values.single.presentation,
        ReminderPresentation.takeover,
      );
      expect(reminders.pending.values.single.payload.focused, isTrue);

      wording.saved = NotificationWording.discreet;
      await coordinator.rebuild();
      expect(
        reminders.pending.values.single.presentation,
        ReminderPresentation.priority,
      );
      expect(reminders.pending.values.single.payload.focused, isFalse);

      wording.saved = NotificationWording.detailed;
      now = calculated(sunday, DailyTime.dhuhr);
      await coordinator.beginPreparation('occurrence-1');
      final prompt = reminders.pending.values.single;
      expect(prompt.trigger, DeliveryTrigger.completionPrompt);
      expect(prompt.presentation, ReminderPresentation.priority);
    });

    test('Gentle reminders are standard notifications', () async {
      await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.today,
        completionDelayMinutes: 15,
      );
      expect(
        reminders.pending.values.single.presentation,
        ReminderPresentation.standard,
      );
    });

    test('a rebuild with nothing changed hands the OS nothing new', () async {
      await coordinator.arm(
        rules: {
          Prayer.dhuhr: const OffsetRule(0),
          Prayer.asr: const OffsetRule(0),
        },
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      expect(reminders.issued, greaterThan(0));
      final held = {...reminders.pending.keys};

      reminders.issued = 0;
      await coordinator.rebuild();
      expect(reminders.issued, 0);
      expect(reminders.pending.keys.toSet(), held);

      // A reminder the OS dropped is issued again.
      reminders.pending.remove(held.first);
      await coordinator.rebuild();
      expect(reminders.issued, 1);
      expect(reminders.pending.keys.toSet(), held);
    });

    test('the plan status reads background limits live', () async {
      reminders.limits = {BackgroundLimit.batterySaver};
      var status = await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
      );
      expect(status.backgroundLimits, {BackgroundLimit.batterySaver});
      reminders.limits = {};
      status = await coordinator.rebuild();
      expect(status.backgroundLimits, isEmpty);
    });

    test('the plan status reads full-screen access live', () async {
      reminders.fullScreen = false;
      var status = await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
        tier: InterventionTier.focused,
      );
      expect(status.fullScreenAllowed, isFalse);
      reminders.fullScreen = true;
      status = await coordinator.rebuild();
      expect(status.fullScreenAllowed, isTrue);
    });
  });

  group('Strict Arrival', () {
    Future<PlanStatus> armStrict() => coordinator.arm(
      rules: {Prayer.dhuhr: const OffsetRule(0)},
      arming: ArmingPeriod.recurring,
      completionDelayMinutes: 15,
      tier: InterventionTier.strict,
    );

    test('Strict arms only when notifications, exact alarms and Device '
        'Admin are all on, and never asks or saves on the way', () async {
      reminders
        ..allowed = false
        ..exactAllowed = false;
      strict.adminActive = false;

      await expectLater(
        armStrict(),
        throwsA(
          isA<StrictNotReady>().having((e) => e.missing, 'missing', {
            StrictRequirement.notifications,
            StrictRequirement.exactAlarms,
            StrictRequirement.deviceAdmin,
          }),
        ),
      );
      expect(store.plan, isNull);
      expect(reminders.pending, isEmpty);
      expect(reminders.permissionRequests, 0);

      reminders
        ..allowed = true
        ..exactAllowed = true;
      await expectLater(
        armStrict(),
        throwsA(
          isA<StrictNotReady>().having((e) => e.missing, 'missing', {
            StrictRequirement.deviceAdmin,
          }),
        ),
      );

      strict.adminActive = true;
      final status = await armStrict();
      expect(status.plan!.tier, InterventionTier.strict);
      expect(reminders.pending, isNotEmpty);
    });

    test('losing a requirement disarms Strict visibly: reminders carry on '
        'as Focused, and only a deliberate arm brings Strict back', () async {
      var status = await armStrict();
      expect(status.plan!.strictDisarm, isNull);
      // Armed Strict arrives like Focused (and adds the lock).
      expect(reminders.pending.values.map((r) => r.presentation).toSet(), {
        ReminderPresentation.takeover,
      });

      // Device Admin is switched off in system settings, Khushu' closed.
      now = now.add(const Duration(minutes: 30));
      strict.adminActive = false;
      status = await coordinator.rebuild();

      // Still the plan the user asked for, with when and why it disarmed.
      expect(status.plan!.tier, InterventionTier.strict);
      expect(status.plan!.strictDisarm?.at, now);
      expect(status.plan!.strictDisarm?.missing, {
        StrictRequirement.deviceAdmin,
      });
      expect(store.plan!.strictDisarm, status.plan!.strictDisarm);
      // Reminders still arrive, as Focused.
      expect(status.upcoming, isNotEmpty);
      expect(reminders.pending.values.map((r) => r.presentation).toSet(), {
        ReminderPresentation.takeover,
      });

      // Turning it back on does not re-arm Strict by itself.
      strict.adminActive = true;
      status = await coordinator.rebuild();
      expect(status.plan!.strictDisarm, isNotNull);

      // Arming again, deliberately, does.
      status = await armStrict();
      expect(status.plan!.strictDisarm, isNull);
    });

    List<DateTime> arrivalTimes() => [
      for (final r in reminders.pending.values)
        if (r.trigger == DeliveryTrigger.arrival) r.at,
    ]..sort();

    test('armed Strict asks the phone to lock at each arrival, and keeps a '
        '"requested" record of each lock', () async {
      await armStrict();

      expect(strict.scheduled.values.toList()..sort(), arrivalTimes());
      final records = await store.strictLocks();
      expect(
        {for (final r in records) r.id: r.at},
        strict.scheduled,
        reason: 'one record per lock asked for',
      );
      for (final record in records) {
        expect(store.snapshotsById[record.occurrenceId]?.actionAt, record.at);
        expect(record.attempt, isNull, reason: 'only requested so far');
      }
    });

    test('Gentle, Focused and a disarmed Strict plan ask for no lock; '
        'cancelled locks lose their record, past ones keep it', () async {
      await coordinator.arm(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        completionDelayMinutes: 15,
        tier: InterventionTier.focused,
      );
      expect(strict.scheduled, isEmpty);
      expect(await store.strictLocks(), isEmpty);

      await armStrict();
      final todaysLock = calculated(sunday, DailyTime.dhuhr);
      expect(strict.scheduled.values, contains(todaysLock));

      // Today's lock time passes; then Device Admin is turned off.
      now = todaysLock.add(const Duration(minutes: 1));
      strict.adminActive = false;
      await coordinator.rebuild();

      expect(strict.scheduled, isEmpty, reason: 'disarmed: no locks at all');
      expect(
        [for (final r in await store.strictLocks()) r.at],
        [todaysLock],
        reason:
            'the past request stays as history; future ones were '
            'cancelled before they were due, so they never happened',
      );
    });

    group('what the phone saw', () {
      late int todaysId;
      late DateTime todaysLock;

      setUp(() async {
        await armStrict();
        todaysLock = calculated(sunday, DailyTime.dhuhr);
        todaysId = strict.scheduled.entries
            .firstWhere((e) => e.value == todaysLock)
            .key;
      });

      Future<StrictLockRecord> todaysRecord() async =>
          (await store.strictLocks()).firstWhere((r) => r.id == todaysId);

      test('an attempt is saved onto its request, then the phone forgets '
          'it; a lock seen keeps Strict armed', () async {
        final attemptedAt = todaysLock.add(const Duration(seconds: 2));
        strict.attempt(todaysId, attemptedAt, StrictLockOutcome.locked);
        now = todaysLock.add(const Duration(minutes: 5));

        final status = await coordinator.rebuild();

        expect(
          (await todaysRecord()).attempt,
          StrictLockAttempt(
            attemptedAt: attemptedAt,
            outcome: StrictLockOutcome.locked,
          ),
        );
        expect(strict.log, isEmpty, reason: 'acknowledged once saved');
        expect(status.plan!.strictDisarm, isNull);
      });

      test('an attempt that was saved but never acknowledged is read again '
          'and saved once, not twice', () async {
        strict
          ..acknowledges = false
          ..attempt(todaysId, todaysLock, StrictLockOutcome.alreadyLocked);
        now = todaysLock.add(const Duration(minutes: 5));
        await coordinator.rebuild();
        final first = await store.strictLocks();

        strict.acknowledges = true;
        await coordinator.rebuild();

        expect(await store.strictLocks(), first);
        expect(strict.log, isEmpty);
      });

      test('a failed lock disarms Strict visibly, with the phone\'s reason, '
          'and leaves no claim that it locked', () async {
        strict.attempt(
          todaysId,
          todaysLock.add(const Duration(minutes: 4)),
          StrictLockOutcome.failed,
          'late',
        );
        now = todaysLock.add(const Duration(minutes: 10));

        final status = await coordinator.rebuild();

        expect(status.plan!.strictDisarm?.lockFailure, 'late');
        expect(status.plan!.strictDisarm?.missing, isEmpty);
        expect(strict.scheduled, isEmpty, reason: 'no further locks');
        expect(status.upcoming, isNotEmpty, reason: 'reminders carry on');
        expect(
          (await todaysRecord()).attempt?.outcome,
          StrictLockOutcome.failed,
        );
      });

      test('a failure from before the user armed again does not disarm the '
          'new arming', () async {
        strict
          ..acknowledges = false
          ..attempt(todaysId, todaysLock, StrictLockOutcome.failed, 'late');
        now = todaysLock.add(const Duration(minutes: 10));
        expect((await coordinator.rebuild()).plan!.strictDisarm, isNotNull);

        now = now.add(const Duration(minutes: 1));
        final status = await armStrict();

        expect(strict.log, isNotEmpty, reason: 'still unacknowledged');
        expect(status.plan!.strictDisarm, isNull);
        expect(strict.scheduled, isNotEmpty);
      });

      test(
        '"lock not confirmed" is recorded as such and does not disarm',
        () async {
          strict.attempt(todaysId, todaysLock, StrictLockOutcome.unconfirmed);
          now = todaysLock.add(const Duration(minutes: 5));

          final status = await coordinator.rebuild();

          expect(
            (await todaysRecord()).attempt?.outcome,
            StrictLockOutcome.unconfirmed,
          );
          expect(status.plan!.strictDisarm, isNull);
        },
      );
    });
  });

  group('Silence at salah', () {
    late DateTime dhuhr;

    Future<PlanStatus> armDhuhrAndAsr({
      InterventionTier tier = InterventionTier.gentle,
    }) => coordinator.arm(
      rules: {
        Prayer.dhuhr: const OffsetRule(0),
        Prayer.asr: const OffsetRule(0),
      },
      arming: ArmingPeriod.recurring,
      completionDelayMinutes: 15,
      tier: tier,
    );

    setUp(() => dhuhr = calculated(sunday, DailyTime.dhuhr));

    int todaysDhuhrWindow() =>
        silence.pending.entries.firstWhere((e) => e.value.startAt == dhuhr).key;

    test('only prayers with silence on get a window, from the action time '
        'for the chosen minutes, at the chosen level', () async {
      await armDhuhrAndAsr();
      expect(silence.pending, isEmpty, reason: 'silence is off by default');

      await coordinator.setSilence(Prayer.dhuhr, 30);
      await coordinator.setSilenceLevel(SilenceLevel.alarms);

      final windows = silence.pending.values.toList();
      expect(windows, isNotEmpty);
      final arrivals = {
        for (final r in reminders.pending.values)
          if (r.trigger == DeliveryTrigger.arrival) r.at,
      };
      for (final w in windows) {
        expect(arrivals, contains(w.startAt), reason: 'at the action time');
        expect(w.endAt.difference(w.startAt), const Duration(minutes: 30));
        expect(w.level, SilenceLevel.alarms);
        final record = store.silenceWindowsById[w.id]!;
        expect(store.snapshotsById[record.occurrenceId]!.prayer, Prayer.dhuhr);
        expect(record.outcome, SilenceOutcome.requested);
      }
      expect(store.eventsById, isEmpty, reason: 'silence is never a check-in');
    });

    test('without Do Not Disturb access or exact alarms, nothing is planned '
        'to happen late: silence shows as inactive and reminders still '
        'arrive', () async {
      silence.access = false;
      await armDhuhrAndAsr();
      var status = await coordinator.setSilence(Prayer.dhuhr, 20);
      expect(silence.pending, isEmpty);
      expect(status.silenceInactive, isTrue);
      expect(reminders.pending, isNotEmpty);

      silence.access = true;
      reminders.exactAllowed = false;
      status = await coordinator.rebuild();
      expect(silence.pending, isEmpty);
      expect(status.silenceInactive, isTrue);

      reminders.exactAllowed = true;
      status = await coordinator.rebuild();
      expect(silence.pending, isNotEmpty);
      expect(status.silenceInactive, isFalse);
    });

    test('what the phone saw at the start and end is saved onto the window, '
        'then the phone forgets it', () async {
      await armDhuhrAndAsr();
      await coordinator.setSilence(Prayer.dhuhr, 20);
      final id = todaysDhuhrWindow();

      now = dhuhr.add(const Duration(minutes: 1));
      silence.start(id, dhuhr);
      var status = await coordinator.rebuild();
      expect(store.silenceWindowsById[id]!.outcome, SilenceOutcome.applied);
      expect(status.activeSilence?.prayer, Prayer.dhuhr);
      expect(
        status.activeSilence?.endAt,
        dhuhr.add(const Duration(minutes: 20)),
      );
      expect(silence.log, isEmpty);

      now = dhuhr.add(const Duration(minutes: 21));
      silence.end(id, dhuhr.add(const Duration(minutes: 20)));
      status = await coordinator.rebuild();
      final record = store.silenceWindowsById[id]!;
      expect(record.start?.outcome, SilenceOutcome.applied);
      expect(record.outcome, SilenceOutcome.restored);
      expect(status.activeSilence, isNull);
    });

    test('a started window is never cancelled by a rebuild, and changing '
        'its duration affects only later windows', () async {
      await armDhuhrAndAsr();
      await coordinator.setSilence(Prayer.dhuhr, 20);
      final id = todaysDhuhrWindow();
      now = dhuhr.add(const Duration(minutes: 1));
      silence.start(id, dhuhr);

      await coordinator.setSilence(Prayer.dhuhr, 45);

      expect(silence.endedEarly, isEmpty);
      expect(silence.active[id]?.endAt, dhuhr.add(const Duration(minutes: 20)));
      expect(silence.pending, isNot(contains(id)));
      for (final w in silence.pending.values) {
        expect(w.endAt.difference(w.startAt), const Duration(minutes: 45));
      }
    });

    test('a window that already ran is never planned again, even if the '
        'clock is set back before its start', () async {
      await armDhuhrAndAsr();
      await coordinator.setSilence(Prayer.dhuhr, 20);
      final id = todaysDhuhrWindow();
      silence.start(id, dhuhr);
      silence.end(id, dhuhr.add(const Duration(minutes: 20)));
      now = dhuhr.add(const Duration(minutes: 21));
      await coordinator.rebuild();

      now = dhuhr.subtract(const Duration(minutes: 5));
      await coordinator.rebuild();

      expect(silence.pending, isNot(contains(id)));
      expect(store.silenceWindowsById[id]!.outcome, SilenceOutcome.restored);
    });

    group('an active window ends at once when', () {
      late int id;
      setUp(() async {
        await armDhuhrAndAsr();
        await coordinator.setSilence(Prayer.dhuhr, 20);
        id = todaysDhuhrWindow();
        now = dhuhr.add(const Duration(minutes: 1));
        silence.start(id, dhuhr);
        await coordinator.rebuild();
      });

      test('silence is turned off for the prayer', () async {
        await coordinator.setSilence(Prayer.dhuhr, null);
        expect(silence.endedEarly, [id]);
      });

      test('the plan is turned off', () async {
        await coordinator.disarm();
        expect(silence.endedEarly, [id]);
        expect(silence.pending, isEmpty);
      });

      test('the prayer is deselected', () async {
        await coordinator.arm(
          rules: {Prayer.asr: const OffsetRule(0)},
          arming: ArmingPeriod.recurring,
          completionDelayMinutes: 15,
        );
        expect(silence.endedEarly, [id]);
      });
    });

    test('"End silence now" ends the active window', () async {
      await armDhuhrAndAsr();
      await coordinator.setSilence(Prayer.dhuhr, 20);
      final id = todaysDhuhrWindow();
      now = dhuhr.add(const Duration(minutes: 1));
      silence.start(id, dhuhr);

      silence.now = () => now;

      final ended = await coordinator.endSilenceNow();

      expect(silence.endedEarly, [id]);
      expect(ended?.outcome, SilenceOutcome.restored);
      expect(ended?.at, now);
      expect(
        store.silenceWindowsById[id]!.end?.outcome,
        SilenceOutcome.restored,
      );
      expect((await coordinator.rebuild()).activeSilence, isNull);
      expect(silence.log, isEmpty);

      // Nothing active: nothing to end.
      expect(await coordinator.endSilenceNow(), isNull);
    });

    test('"I prayed" before the action time cancels that silence; during a '
        'window it never ends it', () async {
      await armDhuhrAndAsr();
      await coordinator.setSilence(Prayer.dhuhr, 20);
      final id = todaysDhuhrWindow();
      final occurrenceId = store.silenceWindowsById[id]!.occurrenceId;

      await coordinator.recordPrayed(occurrenceId);
      await coordinator.rebuild();
      expect(silence.pending, isNot(contains(id)));
      expect(store.silenceWindowsById, isNot(contains(id)));

      // Tomorrow's Dhuhr: silenced, then "I prayed" mid-window.
      final tomorrow = silence.pending.entries
          .where((e) => e.value.startAt.isAfter(dhuhr))
          .reduce((a, b) => a.value.startAt.isBefore(b.value.startAt) ? a : b);
      now = tomorrow.value.startAt.add(const Duration(minutes: 1));
      silence.start(tomorrow.key, tomorrow.value.startAt);
      await coordinator.rebuild();
      await coordinator.recordPrayed(
        store.silenceWindowsById[tomorrow.key]!.occurrenceId,
      );
      await coordinator.rebuild();
      expect(silence.endedEarly, isEmpty);
      expect(silence.active, contains(tomorrow.key));
    });

    group('safety: nothing strands the phone silent', () {
      test('the clock set back mid-window: the window is not planned again '
          'and Today shows the end the phone keeps', () async {
        await armDhuhrAndAsr();
        await coordinator.setSilence(Prayer.dhuhr, 20);
        final id = todaysDhuhrWindow();
        now = dhuhr.add(const Duration(minutes: 5));
        silence.start(id, dhuhr);
        await coordinator.rebuild();

        // An hour back: the action time is "to come" again on the wall
        // clock, but the phone times the session on uptime, so 15 minutes
        // are left from now.
        now = now.subtract(const Duration(hours: 1));
        final endNow = now.add(const Duration(minutes: 15));
        silence.active[id] = (
          id: id,
          endAt: endNow,
          level: SilenceLevel.priority,
        );
        final status = await coordinator.rebuild();

        expect(silence.pending, isNot(contains(id)));
        expect(silence.endedEarly, isEmpty);
        expect(status.activeSilence?.endAt, endNow);
        expect(store.silenceWindowsById[id]!.outcome, SilenceOutcome.applied);
      });

      test('a start missed while the phone was off is recorded as skipped '
          'late and never planned again', () async {
        await armDhuhrAndAsr();
        await coordinator.setSilence(Prayer.dhuhr, 20);
        final id = todaysDhuhrWindow();

        // The phone comes back at Dhuhr +10: the start fires late.
        now = dhuhr.add(const Duration(minutes: 10));
        silence.start(id, now, SilenceOutcome.skipped, 'late');
        final status = await coordinator.rebuild();

        final record = store.silenceWindowsById[id]!;
        expect(record.outcome, SilenceOutcome.skipped);
        expect(record.start?.reason, 'late');
        expect(status.activeSilence, isNull);
        expect(silence.pending, isNot(contains(id)));
      });

      test('a report read again after the app died before saving is kept '
          'once, and a rebuild never repeats start or restore work', () async {
        await armDhuhrAndAsr();
        await coordinator.setSilence(Prayer.dhuhr, 20);
        final id = todaysDhuhrWindow();
        now = dhuhr.add(const Duration(minutes: 1));
        silence.start(id, dhuhr);
        silence.end(id, dhuhr.add(const Duration(minutes: 20)));
        final reports = List.of(silence.log);
        now = dhuhr.add(const Duration(minutes: 25));
        await coordinator.rebuild();

        // As if the app died before acknowledging: the phone hands the
        // same reports over again.
        silence.log.addAll(reports);
        await coordinator.rebuild();
        await coordinator.rebuild();

        expect(store.silenceWindowsById.keys.where((k) => k == id).length, 1);
        expect(store.silenceWindowsById[id]!.outcome, SilenceOutcome.restored);
        expect(silence.pending, isNot(contains(id)));
        expect(silence.endedEarly, isEmpty);
        expect(silence.log, isEmpty);
      });
    });
  });
}
