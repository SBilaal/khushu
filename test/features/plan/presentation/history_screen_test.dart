import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/presentation/history_screen.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';
import '../fakes.dart';

void main() {
  const calculator = AdhanPrayerTimesCalculator();
  final london = testCities.first;
  final settings = CalculationSettings.defaultsFor(london.latitude);
  final profile = PrayerTimesProfile(
    location: ScheduleLocation.fromCity(london),
    timeZone: london.timeZone,
    settings: settings,
    resolved: calculator.resolve(settings),
    engine: calculator.engine,
  );
  // Sunday 15 November 2026: the last day of the week Mon 9 – Sun 15.
  const sunday = LocalDate(2026, 11, 15);
  final times = calculator.calculate(profile, sunday);

  InMemoryPlanStore storeWithUnresolvedAsr() {
    final snapshot = OccurrenceSnapshot(
      id: 'occ-asr',
      occurrence: PlannedOccurrence(
        prayer: Prayer.asr,
        localDate: sunday,
        timeZone: london.timeZone,
        calculatedStart: times[DailyTime.asr],
        windowEnd: times[DailyTime.maghrib],
        actionAt: times[DailyTime.asr],
        rule: const OffsetRule(0),
      ),
      profile: profile,
      createdAt: times[DailyTime.asr],
    );
    return InMemoryPlanStore()..snapshotsById[snapshot.id] = snapshot;
  }

  Future<void> openHistory(WidgetTester tester) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: storeWithUnresolvedAsr(),
      reminders: FakeReminderScheduler(),
      now: times[DailyTime.maghrib],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Habit history'));
    await tester.pumpAndSettle();
  }

  testWidgets('days without a planned reminder are not called unresolved', (
    tester,
  ) async {
    await openHistory(tester);

    expect(find.text('9 – 15 November'), findsOneWidget);
    expect(find.text(historyHeadline), findsOneWidget);
    // Only the one planned Asr is unresolved; the rest say "no record".
    final asr = tester.getSemantics(find.byKey(const Key('week-asr')));
    expect(asr.label, contains('Sun 15 Nov Unresolved'));
    expect(asr.label, contains('Mon 9 Nov no record'));
    final fajr = tester.getSemantics(find.byKey(const Key('week-fajr')));
    expect(fajr.label, isNot(contains('Unresolved')));
    expect(find.byKey(const ValueKey('status-mark-unresolved')), findsWidgets);
  });

  testWidgets('History stays usable in Night at twice the text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: storeWithUnresolvedAsr(),
      reminders: FakeReminderScheduler(),
      now: times[DailyTime.maghrib],
      themeMode: ThemeMode.dark,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Habit history'));
    await tester.pumpAndSettle();

    for (final view in ['Week', 'Month']) {
      await tester.tap(find.text(view));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('not rulings'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull, reason: view);
      await tester.scrollUntilVisible(
        find.text(historyHeadline),
        -200,
        scrollable: find.byType(Scrollable).last,
      );
    }
  });
}
