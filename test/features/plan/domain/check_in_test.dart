import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/arrival.dart';
import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

void main() {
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

  OccurrenceSnapshot makeSnapshot({
    required String id,
    Prayer prayer = Prayer.dhuhr,
    LocalDate localDate = const LocalDate(2026, 11, 15),
    required DateTime calculatedStart,
    required DateTime windowEnd,
    required DateTime actionAt,
    PrayerCustomRule rule = const OffsetRule(0),
    PrayerTimesProfile? customProfile,
  }) => OccurrenceSnapshot(
    id: id,
    occurrence: PlannedOccurrence(
      prayer: prayer,
      localDate: localDate,
      timeZone: (customProfile ?? profile).timeZone,
      calculatedStart: calculatedStart,
      windowEnd: windowEnd,
      actionAt: actionAt,
      rule: rule,
    ),
    profile: customProfile ?? profile,
    createdAt: DateTime.utc(2026, 11, 15, 6),
  );

  group('PrayerTiming.classify', () {
    final start = DateTime.utc(2026, 11, 15, 11, 51);
    final end = DateTime.utc(2026, 11, 15, 13, 52);

    test('treats start inclusive and end exclusive', () {
      expect(
        PrayerTiming.classify(
          recordedAt: start.subtract(const Duration(milliseconds: 1)),
          windowStart: start,
          windowEnd: end,
        ),
        PrayerTiming.beforeWindow,
      );
      expect(
        PrayerTiming.classify(
          recordedAt: start,
          windowStart: start,
          windowEnd: end,
        ),
        PrayerTiming.withinWindow,
      );
      expect(
        PrayerTiming.classify(
          recordedAt: end.subtract(const Duration(milliseconds: 1)),
          windowStart: start,
          windowEnd: end,
        ),
        PrayerTiming.withinWindow,
      );
      expect(
        PrayerTiming.classify(
          recordedAt: end,
          windowStart: start,
          windowEnd: end,
        ),
        PrayerTiming.afterWindow,
      );
    });

    test('classifies Isha across midnight up to next Fajr', () {
      final ishaStart = DateTime.utc(2026, 11, 15, 18, 2);
      final nextFajr = DateTime.utc(2026, 11, 16, 5, 22);

      expect(
        PrayerTiming.classify(
          recordedAt: DateTime.utc(2026, 11, 16, 4, 30),
          windowStart: ishaStart,
          windowEnd: nextFajr,
        ),
        PrayerTiming.withinWindow,
      );
      expect(
        PrayerTiming.classify(
          recordedAt: nextFajr,
          windowStart: ishaStart,
          windowEnd: nextFajr,
        ),
        PrayerTiming.afterWindow,
      );
    });

    test('rejects non-UTC timestamps', () {
      final local = DateTime(2026, 11, 15, 12);
      expect(
        () => PrayerTiming.classify(
          recordedAt: local,
          windowStart: start,
          windowEnd: end,
        ),
        throwsArgumentError,
      );
    });
  });

  group('PlanAdherence.classify', () {
    final planned = DateTime.utc(2026, 11, 15, 12, 0);

    test('classifies before, within first minute, and after planned time', () {
      expect(
        PlanAdherence.classify(
          recordedAt: planned.subtract(const Duration(seconds: 1)),
          plannedAt: planned,
        ),
        PlanAdherence.beforePlannedTime,
      );
      expect(
        PlanAdherence.classify(recordedAt: planned, plannedAt: planned),
        PlanAdherence.atPlannedTime,
      );
      expect(
        PlanAdherence.classify(
          recordedAt: planned.add(const Duration(seconds: 45)),
          plannedAt: planned,
        ),
        PlanAdherence.atPlannedTime,
      );
      expect(
        PlanAdherence.classify(
          recordedAt: planned.add(const Duration(minutes: 1)),
          plannedAt: planned,
        ),
        PlanAdherence.afterPlannedTime,
      );
    });
  });

  group('CheckInEvent', () {
    test('enforces timing presence for prayed and absence for preparing', () {
      expect(
        () => CheckInEvent(
          id: 'e1',
          occurrenceId: 'o1',
          prayer: Prayer.dhuhr,
          localDate: const LocalDate(2026, 11, 15),
          timeZone: 'Europe/London',
          type: CheckInEventType.prayed,
          recordedAt: DateTime.utc(2026, 11, 15, 12),
          idempotencyKey: 'k1',
          timing: null,
          planAdherence: PlanAdherence.atPlannedTime,
        ),
        throwsArgumentError,
      );

      expect(
        () => CheckInEvent(
          id: 'e2',
          occurrenceId: 'o1',
          prayer: Prayer.dhuhr,
          localDate: const LocalDate(2026, 11, 15),
          timeZone: 'Europe/London',
          type: CheckInEventType.preparing,
          recordedAt: DateTime.utc(2026, 11, 15, 12),
          idempotencyKey: 'k2',
          timing: PrayerTiming.withinWindow,
          planAdherence: PlanAdherence.atPlannedTime,
        ),
        throwsArgumentError,
      );

      expect(
        () => CheckInEvent(
          id: 'e3',
          occurrenceId: 'o1',
          prayer: Prayer.dhuhr,
          localDate: const LocalDate(2026, 11, 15),
          timeZone: 'Europe/London',
          type: CheckInEventType.preparing,
          recordedAt: DateTime(2026, 11, 15, 12),
          idempotencyKey: 'k3',
          timing: null,
          planAdherence: PlanAdherence.atPlannedTime,
        ),
        throwsArgumentError,
      );
    });

    test('survives JSON round trip', () {
      final event = CheckInEvent(
        id: 'evt-1',
        occurrenceId: 'occ-1',
        prayer: Prayer.asr,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.prayed,
        recordedAt: DateTime.utc(2026, 11, 15, 14, 15, 30, 250),
        idempotencyKey: 'occ-1:prayed',
        timing: PrayerTiming.withinWindow,
        planAdherence: PlanAdherence.afterPlannedTime,
      );
      expect(CheckInEvent.fromJson(event.toJson()), event);

      final prep = CheckInEvent(
        id: 'evt-2',
        occurrenceId: 'occ-2',
        prayer: Prayer.maghrib,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: 'Europe/London',
        type: CheckInEventType.preparing,
        recordedAt: DateTime.utc(2026, 11, 15, 16, 10),
        idempotencyKey: 'occ-2:preparing',
        timing: null,
        planAdherence: PlanAdherence.beforePlannedTime,
      );
      expect(CheckInEvent.fromJson(prep.toJson()), prep);
    });
  });

  group('Arrival actions & payload', () {
    test('each delivery stage exposes only its permitted actions', () {
      expect(DeliveryTrigger.arrival.actions, [
        ArrivalAction.beginPreparation,
        ArrivalAction.prayed,
        ArrivalAction.remindInFiveMinutes,
      ]);
      expect(DeliveryTrigger.followUp.actions, [
        ArrivalAction.beginPreparation,
        ArrivalAction.prayed,
      ]);
      expect(DeliveryTrigger.completionPrompt.actions, [ArrivalAction.prayed]);
    });

    test('ReminderPayload round-trips through JSON string', () {
      const payload = ReminderPayload(
        occurrenceId: 'occ-42',
        trigger: DeliveryTrigger.followUp,
        deliveryId: 9001,
      );
      expect(ReminderPayload.tryDecode(payload.encode()), payload);
      expect(ReminderPayload.tryDecode('not-json'), isNull);
      expect(ReminderPayload.tryDecode(null), isNull);
    });
  });

  group('HabitHistory.project', () {
    test(
      'excludes future unacted occurrences, separates status from timing, and retains snapshot timing',
      () {
        final dhuhrSnap = makeSnapshot(
          id: 'occ-dhuhr',
          prayer: Prayer.dhuhr,
          calculatedStart: DateTime.utc(2026, 11, 15, 11, 51),
          windowEnd: DateTime.utc(2026, 11, 15, 13, 52),
          actionAt: DateTime.utc(2026, 11, 15, 11, 51),
        );
        final asrSnap = makeSnapshot(
          id: 'occ-asr',
          prayer: Prayer.asr,
          calculatedStart: DateTime.utc(2026, 11, 15, 13, 52),
          windowEnd: DateTime.utc(2026, 11, 15, 16, 12),
          actionAt: DateTime.utc(2026, 11, 15, 13, 52),
        );
        final maghribSnap = makeSnapshot(
          id: 'occ-maghrib',
          prayer: Prayer.maghrib,
          calculatedStart: DateTime.utc(2026, 11, 15, 16, 12),
          windowEnd: DateTime.utc(2026, 11, 15, 18, 2),
          actionAt: DateTime.utc(2026, 11, 15, 16, 12),
        );
        final futureIshaSnap = makeSnapshot(
          id: 'occ-isha-future',
          prayer: Prayer.isha,
          calculatedStart: DateTime.utc(2026, 11, 15, 18, 2),
          windowEnd: DateTime.utc(2026, 11, 16, 5, 22),
          actionAt: DateTime.utc(2026, 11, 15, 18, 2),
        );
        final earlyNextFajrSnap = makeSnapshot(
          id: 'occ-fajr-early',
          prayer: Prayer.fajr,
          localDate: const LocalDate(2026, 11, 16),
          calculatedStart: DateTime.utc(2026, 11, 16, 5, 22),
          windowEnd: DateTime.utc(2026, 11, 16, 7, 19),
          actionAt: DateTime.utc(2026, 11, 16, 5, 22),
        );

        final dhuhrPrep = CheckInEvent(
          id: 'e-dhuhr-prep',
          occurrenceId: 'occ-dhuhr',
          prayer: Prayer.dhuhr,
          localDate: const LocalDate(2026, 11, 15),
          timeZone: 'Europe/London',
          type: CheckInEventType.preparing,
          recordedAt: DateTime.utc(2026, 11, 15, 11, 52),
          idempotencyKey: 'k-d-p',
          timing: null,
          planAdherence: PlanAdherence.afterPlannedTime,
        );
        final dhuhrPrayed = CheckInEvent(
          id: 'e-dhuhr-prayed',
          occurrenceId: 'occ-dhuhr',
          prayer: Prayer.dhuhr,
          localDate: const LocalDate(2026, 11, 15),
          timeZone: 'Europe/London',
          type: CheckInEventType.prayed,
          recordedAt: DateTime.utc(2026, 11, 15, 12, 10),
          idempotencyKey: 'k-d-ok',
          timing: PrayerTiming.withinWindow,
          planAdherence: PlanAdherence.afterPlannedTime,
        );
        final asrPrep = CheckInEvent(
          id: 'e-asr-prep',
          occurrenceId: 'occ-asr',
          prayer: Prayer.asr,
          localDate: const LocalDate(2026, 11, 15),
          timeZone: 'Europe/London',
          type: CheckInEventType.preparing,
          recordedAt: DateTime.utc(2026, 11, 15, 13, 55),
          idempotencyKey: 'k-a-p',
          timing: null,
          planAdherence: PlanAdherence.afterPlannedTime,
        );
        final earlyFajrPrayed = CheckInEvent(
          id: 'e-fajr-early',
          occurrenceId: 'occ-fajr-early',
          prayer: Prayer.fajr,
          localDate: const LocalDate(2026, 11, 16),
          timeZone: 'Europe/London',
          type: CheckInEventType.prayed,
          recordedAt: DateTime.utc(2026, 11, 15, 17, 0),
          idempotencyKey: 'k-f-ok',
          timing: PrayerTiming.beforeWindow,
          planAdherence: PlanAdherence.beforePlannedTime,
        );

        final history = HabitHistory.project(
          snapshots: [
            dhuhrSnap,
            asrSnap,
            maghribSnap,
            futureIshaSnap,
            earlyNextFajrSnap,
          ],
          events: [dhuhrPrep, dhuhrPrayed, asrPrep, earlyFajrPrayed],
          followUpUsedIds: {'occ-maghrib'},
          now: DateTime.utc(2026, 11, 15, 17, 0),
        );

        expect(history.entries.map((e) => e.snapshot.id), [
          'occ-fajr-early',
          'occ-maghrib',
          'occ-asr',
          'occ-dhuhr',
        ]);

        final byId = {for (final e in history.entries) e.snapshot.id: e};
        expect(byId['occ-dhuhr']!.status, PrayerStatus.prayed);
        expect(byId['occ-dhuhr']!.timing, PrayerTiming.withinWindow);
        expect(
          byId['occ-dhuhr']!.currentArrivalStage,
          DeliveryTrigger.completionPrompt,
        );

        expect(byId['occ-asr']!.status, PrayerStatus.preparing);
        expect(byId['occ-asr']!.timing, isNull);
        expect(byId['occ-asr']!.canRespond, isTrue);

        expect(byId['occ-maghrib']!.status, PrayerStatus.unresolved);
        expect(byId['occ-maghrib']!.timing, isNull);
        expect(
          byId['occ-maghrib']!.currentArrivalStage,
          DeliveryTrigger.followUp,
        );
        expect(byId['occ-maghrib']!.canRespond, isTrue);

        expect(byId['occ-fajr-early']!.status, PrayerStatus.prayed);
        expect(byId['occ-fajr-early']!.timing, PrayerTiming.beforeWindow);

        expect(history.summary.total, 4);
        expect(history.summary.prayed, 2);
        expect(history.summary.prayedBeforeWindow, 1);
        expect(history.summary.prayedWithinWindow, 1);
        expect(history.summary.prayedAfterWindow, 0);
        expect(history.summary.preparing, 1);
        expect(history.summary.preparationStartedCount, 2);
        expect(history.summary.unresolved, 1);
        expect(history.summary.startedByPlannedTime, 1);
        expect(history.summary.adherenceAfterPlanned, 2);

        expect(history.summaryFor(Prayer.dhuhr).prayedWithinWindow, 1);
        expect(history.byPrayer(Prayer.asr), hasLength(1));

        // Period filtering by week and month.
        expect(
          history.filter(
            period: HistoryPeriod.thisWeek,
            referenceDate: const LocalDate(2026, 11, 15),
          ),
          hasLength(3), // Nov 15 only; Mon Nov 16 is next week.
        );
        expect(
          history.filter(
            period: HistoryPeriod.thisMonth,
            referenceDate: const LocalDate(2026, 11, 15),
          ),
          hasLength(4),
        );
      },
    );
  });
}
