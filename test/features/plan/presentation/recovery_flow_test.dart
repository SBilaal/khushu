import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';
import '../fakes.dart';

/// Recovery (ticket 05): open check-ins stay available for a late "I
/// prayed" (mockup 6g), and Today follows the day while it is open.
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
  const sunday = LocalDate(2026, 11, 15);
  final saturday = sunday.addDays(-1);

  OccurrenceSnapshot unresolved(Prayer prayer, LocalDate date) {
    final day = calculator.calculate(profile, date);
    return OccurrenceSnapshot(
      id: 'occ-${prayer.name}-$date',
      occurrence: PlannedOccurrence(
        prayer: prayer,
        localDate: date,
        timeZone: london.timeZone,
        calculatedStart: day[prayer.time],
        windowEnd: switch (prayer.windowEndSameDay) {
          final end? => day[end],
          null => calculator.calculate(
            profile,
            date.addDays(1),
          )[DailyTime.fajr],
        },
        actionAt: day[prayer.time],
        rule: const OffsetRule(0),
      ),
      profile: profile,
      createdAt: day[prayer.time],
    );
  }

  final sundayDhuhr = calculator.calculate(profile, sunday)[DailyTime.dhuhr];

  Future<InMemoryPlanStore> pumpWithOpen(WidgetTester tester) async {
    final store = InMemoryPlanStore();
    for (final s in [
      unresolved(Prayer.isha, saturday),
      unresolved(Prayer.fajr, sunday),
    ]) {
      store.snapshotsById[s.id] = s;
    }
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: FakeReminderScheduler(),
      now: sundayDhuhr.add(const Duration(minutes: 10)),
    );
    await tester.pumpAndSettle();
    return store;
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  FilledButton recordButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Record “I prayed”'),
  );

  testWidgets('History offers "I prayed, later": nothing is chosen for the '
      'user, and the chosen prayer is recorded with its factual timing', (
    tester,
  ) async {
    final store = await pumpWithOpen(tester);
    await tester.tap(find.byTooltip('Habit history'));
    await tester.pumpAndSettle();

    await tapVisible(tester, find.text('I prayed, later'));
    expect(find.text('UNRESOLVED'), findsOneWidget);
    expect(find.textContaining('Which prayer'), findsOneWidget);
    expect(
      find.text('These are still open. Choose one. Nothing is guessed.'),
      findsOneWidget,
    );
    // Newest first.
    final fajr = tester.getTopLeft(find.text('Fajr'));
    final isha = tester.getTopLeft(find.text('Isha'));
    expect(fajr.dy, lessThan(isha.dy));
    expect(find.text('Saturday 14 November'), findsOneWidget);
    expect(recordButton(tester).onPressed, isNull);

    await tester.tap(find.text('Isha'));
    await tester.pump();
    expect(
      find.text('Isha · recorded after calculated window'),
      findsOneWidget,
    );
    await tester.tap(find.text('Record “I prayed”'));
    await tester.pumpAndSettle();

    final prayed = store.eventsById.values.single;
    expect(prayed.occurrenceId, 'occ-isha-$saturday');
    expect(prayed.type, CheckInEventType.prayed);
    expect(prayed.timing, PrayerTiming.afterWindow);
    // Back on History, and only Fajr is still open.
    expect(find.text('I prayed, later'), findsOneWidget);
    await tapVisible(tester, find.text('I prayed, later'));
    expect(find.text('Isha'), findsNothing);
    expect(find.text('Fajr'), findsOneWidget);
  });

  testWidgets('an open check-in from an earlier day on Today opens the late '
      'check-in with it chosen', (tester) async {
    await pumpWithOpen(tester);

    await tapVisible(
      tester,
      find.bySemanticsLabel(RegExp('^Isha, Sat 14 Nov')),
    );

    expect(find.textContaining('Which prayer'), findsOneWidget);
    expect(
      find.text('Isha · recorded after calculated window'),
      findsOneWidget,
    );
    expect(recordButton(tester).onPressed, isNotNull);
  });

  testWidgets('with nothing open, the late check-in says so', (tester) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      reminders: FakeReminderScheduler(),
      now: sundayDhuhr,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Habit history'));
    await tester.pumpAndSettle();
    expect(find.text('I prayed, later'), findsNothing);
  });

  testWidgets('Today moves to the next day at midnight while it is open', (
    tester,
  ) async {
    // 23:59 in London on Sunday.
    var now = DateTime.utc(2026, 11, 15, 23, 59);
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      reminders: FakeReminderScheduler(),
      clock: () => now,
    );
    await tester.pumpAndSettle();
    expect(find.text('Sunday · 15 November'), findsOneWidget);

    now = now.add(const Duration(minutes: 2));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(find.text('Monday · 16 November'), findsOneWidget);
  });
}
