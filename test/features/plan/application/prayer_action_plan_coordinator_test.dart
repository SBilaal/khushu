import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/application/prayer_action_plan_coordinator.dart';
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
}
