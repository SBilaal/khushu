import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/screens/today_screen.dart';
import 'package:khushu/features/plan/presentation/history_screen.dart';
import 'package:khushu/features/plan/domain/arrival.dart';
import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/data/iana_zone_converter.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';
import 'package:khushu/features/schedule/presentation/time_format.dart';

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

  final sunday = const LocalDate(2026, 11, 15);

  // The number beside [label] in History's count card.
  String shownCount(WidgetTester tester, String label) {
    final row = find.ancestor(
      of: find.descendant(
        of: find.byKey(const Key('history-counts')),
        matching: find.text(label),
      ),
      matching: find.byType(Row),
    );
    return tester
        .widgetList<Text>(
          find.descendant(of: row.first, matching: find.byType(Text)),
        )
        .last
        .data!;
  }

  Finder inSheet(Finder finder) =>
      find.descendant(of: find.byType(BottomSheet), matching: finder);

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('arrival notification flow: 5-min follow-up removes snooze, '
      'Begin preparation schedules completion without guided screen, '
      'and I prayed records factual window timing', (tester) async {
    final profile = londonProfile();
    final todayTimes = calculator.calculate(profile, sunday);
    final dhuhrStart = todayTimes[DailyTime.dhuhr];
    var currentNow = testNow; // 09:00 before Dhuhr.

    final store = InMemoryPlanStore()
      ..plan = PrayerActionPlan(
        rules: {Prayer.dhuhr: const OffsetRule(0)},
        arming: ArmingPeriod.today,
        armedAt: testNow,
        completionDelayMinutes: 15,
      );
    final reminders = FakeReminderScheduler();

    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: reminders,
      clock: () => currentNow,
    );
    await tester.pumpAndSettle();

    final arrivalReq = reminders.pending.values.single;
    expect(arrivalReq.actions, [
      ArrivalAction.beginPreparation,
      ArrivalAction.prayed,
      ArrivalAction.remindInFiveMinutes,
    ]);

    // Simulate first arrival notification tap at Dhuhr time.
    currentNow = dhuhrStart;
    reminders.simulateResponse(
      ReminderResponse(payload: arrivalReq.payload, action: null),
    );
    await tester.pumpAndSettle();

    // Mockup 1b: eyebrow, headline and the prayer with the time.
    expect(find.text('IT IS TIME FOR DHUHR'), findsOneWidget);
    expect(find.text('Make room for prayer.'), findsOneWidget);
    expect(find.textContaining('DHUHR · '), findsOneWidget);
    expect(find.text('Begin preparation'), findsOneWidget);
    expect(find.text('I prayed'), findsOneWidget);
    expect(find.text('Remind me in 5 minutes'), findsOneWidget);

    // Choose 5-minute reminder -> pops back to Today, schedules single follow-up.
    await tapVisible(tester, find.text('Remind me in 5 minutes'));
    expect(find.text(todayGreeting), findsOneWidget);
    expect(reminders.pending, hasLength(1));
    final followUpReq = reminders.pending.values.single;
    expect(followUpReq.trigger, DeliveryTrigger.followUp);

    // Tapping the follow-up notification shows ONLY Begin preparation and I prayed.
    currentNow = dhuhrStart.add(const Duration(minutes: 5));
    reminders.simulateResponse(
      ReminderResponse(payload: followUpReq.payload, action: null),
    );
    await tester.pumpAndSettle();

    expect(find.text('Begin preparation'), findsOneWidget);
    expect(find.text('I prayed'), findsOneWidget);
    expect(find.text('Remind me in 5 minutes'), findsNothing);
    // Mockup 1c: the follow-up says so and that the reminder is used.
    expect(find.text('Still room to prepare.'), findsOneWidget);
    expect(find.text('REMINDER ALREADY USED'), findsOneWidget);

    // Begin preparation records event, schedules completion prompt, and exits arrival
    // without opening a guided-prayer screen.
    await tapVisible(tester, find.text('Begin preparation'));
    expect(find.text(todayGreeting), findsOneWidget);
    expect(reminders.pending, hasLength(1));
    final completionReq = reminders.pending.values.single;
    expect(completionReq.trigger, DeliveryTrigger.completionPrompt);
    expect(store.eventsById.values.single.type, CheckInEventType.preparing);

    // Habit history shows Preparing with NO timing classification.
    await tester.tap(find.byTooltip('Habit history'));
    await tester.pumpAndSettle();
    expect(find.text(historyHeadline), findsOneWidget);
    expect(shownCount(tester, 'Preparing now'), '1');
    expect(shownCount(tester, 'Preparation started by your plan'), '1');
    expect(shownCount(tester, 'Recorded within calculated window'), '0');
    expect(
      find.descendant(
        of: find.byKey(const Key('week-dhuhr')),
        matching: find.byKey(const ValueKey('status-mark-preparing')),
      ),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Completion prompt tap shows only I prayed.
    currentNow = dhuhrStart.add(const Duration(minutes: 20));
    reminders.simulateResponse(
      ReminderResponse(payload: completionReq.payload, action: null),
    );
    await tester.pumpAndSettle();
    expect(find.text('I prayed'), findsOneWidget);
    expect(find.text('Begin preparation'), findsNothing);
    expect(find.text('Remind me in 5 minutes'), findsNothing);

    await tapVisible(tester, find.text('I prayed'));
    expect(reminders.pending, isEmpty);
    expect(find.text(todayGreeting), findsOneWidget);

    // Habit history now shows Prayed + factual within-window classification
    // and never makes religious validity/acceptance claims.
    await tester.tap(find.byTooltip('Habit history'));
    await tester.pumpAndSettle();
    expect(shownCount(tester, 'Recorded within calculated window'), '1');
    await tester.tap(find.byKey(const Key('week-dhuhr')));
    await tester.pumpAndSettle();
    expect(inSheet(find.text('Dhuhr · Prayed')), findsOneWidget);
    expect(
      inSheet(find.text('Recorded within calculated window')),
      findsOneWidget,
    );
    for (final forbidden in [
      'valid',
      'validity',
      'accepted',
      'acceptance',
      'verified',
      'on time',
    ]) {
      expect(
        find.textContaining(RegExp(forbidden, caseSensitive: false)),
        findsNothing,
      );
    }
  });

  testWidgets(
    'unresolved occurrence in history allows explicit check-in and retains original snapshot after settings change',
    (tester) async {
      final initialProfile = londonProfile();
      final todayTimes = calculator.calculate(initialProfile, sunday);
      final standardAsr = todayTimes[DailyTime.asr];
      final standardMaghrib = todayTimes[DailyTime.maghrib];
      final snapshot = OccurrenceSnapshot(
        id: 'occ-asr-past',
        occurrence: PlannedOccurrence(
          prayer: Prayer.asr,
          localDate: sunday,
          timeZone: london.timeZone,
          calculatedStart: standardAsr,
          windowEnd: standardMaghrib,
          actionAt: standardAsr,
          rule: const OffsetRule(0),
        ),
        profile: initialProfile,
        createdAt: testNow,
      );

      // Change active profile to Hanafi Asr before opening history & checking in.
      final hanafiProfile = londonProfile(
        CalculationSettings.defaultsFor(
          london.latitude,
        ).copyWith(madhhab: AsrMadhhab.hanafi),
      );
      final currentNow = standardAsr.add(const Duration(minutes: 10));
      final store = InMemoryPlanStore()..snapshotsById[snapshot.id] = snapshot;

      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(hanafiProfile),
        planStore: store,
        reminders: FakeReminderScheduler(),
        now: currentNow,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Habit history'));
      await tester.pumpAndSettle();

      expect(shownCount(tester, 'Unresolved'), '1');
      // The week row opens the saved snapshot (adaptation 4).
      await tapVisible(tester, find.byKey(const Key('week-asr')));
      expect(inSheet(find.text('Asr · Unresolved')), findsOneWidget);
      expect(
        find.textContaining(
          '${formatClock(zones.wallClock(london.timeZone, standardAsr))}–'
          '${formatClock(zones.wallClock(london.timeZone, standardMaghrib))}',
        ),
        findsOneWidget,
      );
      expect(find.textContaining(AsrMadhhab.standard.label), findsOneWidget);

      // Record check-in directly for this unresolved occurrence.
      await tester.tap(find.text('Record check-in'));
      await tester.pumpAndSettle();
      expect(find.text('Begin preparation'), findsNothing);
      expect(find.text('Remind me in 5 minutes'), findsNothing);
      await tapVisible(tester, find.text('I prayed'));

      // Popping ArrivalScreen returns to the sheet, updated in place, over
      // the updated History; the original Standard snapshot is kept.
      expect(inSheet(find.text('Asr · Prayed')), findsOneWidget);
      expect(
        inSheet(find.text('Recorded within calculated window')),
        findsOneWidget,
      );
      expect(find.textContaining(AsrMadhhab.standard.label), findsOneWidget);
      expect(find.text('Record check-in'), findsNothing);
      expect(find.textContaining('By planned time:'), findsOneWidget);
      expect(shownCount(tester, 'Recorded within calculated window'), '1');
      expect(shownCount(tester, 'Unresolved'), '0');

      // The month view counts the same check-in.
      await tester.tapAt(const Offset(10, 10)); // dismiss the sheet
      await tester.pumpAndSettle();
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('November 2026 · 15 days so far'),
        -200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('November 2026 · 15 days so far'), findsOneWidget);
      expect(shownCount(tester, 'Recorded within calculated window'), '1');
      expect(find.byKey(const Key('month-15')), findsOneWidget);
    },
  );

  testWidgets(
    'foreground notification action records check-in without opening ArrivalScreen',
    (tester) async {
      final profile = londonProfile();
      final todayTimes = calculator.calculate(profile, sunday);
      final dhuhrStart = todayTimes[DailyTime.dhuhr];
      var currentNow = testNow;

      final store = InMemoryPlanStore()
        ..plan = PrayerActionPlan(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          armedAt: testNow,
          completionDelayMinutes: 15,
        );
      final reminders = FakeReminderScheduler();

      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        planStore: store,
        reminders: reminders,
        clock: () => currentNow,
      );
      await tester.pumpAndSettle();

      final arrivalReq = reminders.pending.values.single;
      currentNow = dhuhrStart;
      reminders.simulateResponse(
        ReminderResponse(
          payload: arrivalReq.payload,
          action: ArrivalAction.beginPreparation,
        ),
      );
      await tester.pumpAndSettle();

      // Still on Today, completion prompt scheduled, preparing event recorded.
      expect(find.text(todayGreeting), findsOneWidget);
      // Today's rhythm shows Dhuhr as Preparing.
      expect(
        find.descendant(
          of: find.byKey(const Key('rhythm-dhuhr')),
          matching: find.text('Preparing'),
        ),
        findsOneWidget,
      );
      expect(store.eventsById.values.single.type, CheckInEventType.preparing);
      expect(
        reminders.pending.values.single.trigger,
        DeliveryTrigger.completionPrompt,
      );
    },
  );

  testWidgets(
    'Arrival and History support Earthbound, Night, and 2x text size',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final profile = londonProfile();
      final dhuhrStart = calculator.calculate(profile, sunday)[DailyTime.dhuhr];
      final snapshot = OccurrenceSnapshot(
        id: 'occ-dhuhr-launch',
        occurrence: PlannedOccurrence(
          prayer: Prayer.dhuhr,
          localDate: sunday,
          timeZone: london.timeZone,
          calculatedStart: dhuhrStart,
          windowEnd: calculator.calculate(profile, sunday)[DailyTime.asr],
          actionAt: dhuhrStart,
          rule: const OffsetRule(0),
        ),
        profile: profile,
        createdAt: testNow,
      );
      final store = InMemoryPlanStore()
        ..plan = PrayerActionPlan(
          rules: {Prayer.dhuhr: const OffsetRule(0)},
          arming: ArmingPeriod.today,
          armedAt: testNow,
        )
        ..snapshotsById[snapshot.id] = snapshot;
      final reminders = FakeReminderScheduler(
        initialLaunchResponse: const ReminderResponse(
          payload: ReminderPayload(
            occurrenceId: 'occ-dhuhr-launch',
            trigger: DeliveryTrigger.arrival,
            deliveryId: 101,
          ),
        ),
      );

      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        planStore: store,
        reminders: reminders,
        now: dhuhrStart,
        themeMode: ThemeMode.dark,
      );
      await tester.pumpAndSettle();

      // Launched directly into ArrivalScreen in Night mode without overflow.
      expect(find.text('Begin preparation'), findsOneWidget);
      expect(tester.takeException(), isNull);

      expect(find.byType(BackButton), findsNothing);
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Habit history'));
      await tester.pumpAndSettle();
      expect(find.text(historyHeadline), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text('Month'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
