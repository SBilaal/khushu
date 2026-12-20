import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/screens/today_screen.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../features/plan/fakes.dart';
import '../../features/schedule/fakes.dart';
import '../../helpers/khushu_test_app.dart';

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
  final times = calculator.calculate(profile, sunday);

  OccurrenceSnapshot unresolved(
    Prayer prayer,
    LocalDate date, {
    Duration early = Duration.zero,
  }) {
    final day = calculator.calculate(profile, date);
    return OccurrenceSnapshot(
      id: 'occ-${prayer.name}-$date',
      occurrence: PlannedOccurrence(
        prayer: prayer,
        localDate: date,
        timeZone: london.timeZone,
        calculatedStart: day[prayer.time],
        // Isha's window runs to the next calculated Fajr.
        windowEnd: switch (prayer.windowEndSameDay) {
          final end? => day[end],
          null => calculator.calculate(
            profile,
            date.addDays(1),
          )[DailyTime.fajr],
        },
        actionAt: day[prayer.time].subtract(early),
        rule: OffsetRule(-early.inMinutes),
      ),
      profile: profile,
      createdAt: day[prayer.time],
    );
  }

  Finder inRow(Prayer prayer, String text) => find.descendant(
    of: find.byKey(Key('rhythm-${prayer.name}')),
    matching: find.text(text),
  );

  Future<void> pumpAt(
    WidgetTester tester,
    DateTime now, {
    InMemoryPlanStore? store,
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: FakeReminderScheduler(),
      now: now,
      themeMode: themeMode,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('greets without a name and lists the five prayers', (
    tester,
  ) async {
    await pumpAt(tester, times[DailyTime.dhuhr].add(const Duration(hours: 1)));

    expect(find.text(todayGreeting), findsOneWidget);
    expect(find.text('Sunday · 15 November'), findsOneWidget);
    expect(find.text('Today\'s prayers'), findsOneWidget);
    for (final prayer in Prayer.values) {
      expect(find.byKey(Key('rhythm-${prayer.name}')), findsOneWidget);
    }
    expect(find.text('Sunrise'), findsNothing);
  });

  testWidgets('a begun prayer does not say No reminder while the plan loads', (
    tester,
  ) async {
    final reminders = FakeReminderScheduler()..hold = Completer<void>();
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      reminders: reminders,
      now: times[DailyTime.dhuhr].add(const Duration(hours: 1)),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.byKey(const Key('rhythm-fajr')), findsOneWidget);
    expect(inRow(Prayer.fajr, 'No reminder'), findsNothing);

    reminders.hold!.complete();
    await tester.pumpAndSettle();
    expect(inRow(Prayer.fajr, 'No reminder'), findsOneWidget);
  });

  testWidgets('rows say Later until a prayer begins, and the card names the '
      'next one', (tester) async {
    await pumpAt(tester, times[DailyTime.dhuhr].add(const Duration(hours: 1)));

    // Begun without a planned reminder: nothing to record, said plainly.
    expect(inRow(Prayer.fajr, 'No reminder'), findsOneWidget);
    expect(inRow(Prayer.dhuhr, 'No reminder'), findsOneWidget);
    expect(inRow(Prayer.asr, 'Later'), findsOneWidget);
    expect(inRow(Prayer.isha, 'Later'), findsOneWidget);

    final card = find.byKey(const Key('next-prayer'));
    expect(
      find.descendant(
        of: card,
        matching: find.textContaining('Asr', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: card, matching: find.textContaining('Begins in')),
      findsOneWidget,
    );
  });

  testWidgets('after Isha the card shows tomorrow\'s Fajr', (tester) async {
    await pumpAt(tester, times[DailyTime.isha].add(const Duration(hours: 1)));

    final card = find.byKey(const Key('next-prayer'));
    expect(
      find.descendant(
        of: card,
        matching: find.textContaining('Fajr', findRichText: true),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: card,
        matching: find.textContaining('Tomorrow · Begins in'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('an open check-in today is shown in its row and opens Arrival', (
    tester,
  ) async {
    final dhuhr = unresolved(Prayer.dhuhr, sunday);
    final store = InMemoryPlanStore()..snapshotsById[dhuhr.id] = dhuhr;
    await pumpAt(
      tester,
      times[DailyTime.dhuhr].add(const Duration(minutes: 30)),
      store: store,
    );

    expect(inRow(Prayer.dhuhr, 'Unresolved'), findsOneWidget);
    await tester.tap(find.byKey(const Key('rhythm-dhuhr')));
    await tester.pumpAndSettle();
    expect(find.text('I prayed'), findsOneWidget);
  });

  testWidgets('an early plan says the prayer begins later only until it '
      'has begun', (tester) async {
    final maghrib = unresolved(
      Prayer.maghrib,
      sunday,
      early: const Duration(minutes: 15),
    );
    final start = times[DailyTime.maghrib];
    for (final (now, eyebrow) in [
      (
        start.subtract(const Duration(minutes: 5)),
        RegExp(r'^MAGHRIB BEGINS AT \d\d:\d\d$'),
      ),
      (
        start.add(const Duration(minutes: 6)),
        RegExp(r'^IT IS TIME FOR MAGHRIB$'),
      ),
    ]) {
      // An armed plan, so this is a live arrival rather than a late one.
      final store = InMemoryPlanStore()
        ..plan = PrayerActionPlan(
          rules: {Prayer.maghrib: const OffsetRule(-15)},
          arming: ArmingPeriod.recurring,
          armedAt: testNow,
        )
        ..snapshotsById[maghrib.id] = maghrib;
      await pumpAt(tester, now, store: store);
      await tester.tap(find.byKey(const Key('rhythm-maghrib')));
      await tester.pumpAndSettle();
      expect(find.textContaining(eyebrow), findsOneWidget, reason: '$now');
      // A fresh tree, so the next case starts on Today again.
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('open check-ins from earlier days stay reachable', (
    tester,
  ) async {
    final lastNight = unresolved(Prayer.isha, sunday.addDays(-1));
    final store = InMemoryPlanStore()..snapshotsById[lastNight.id] = lastNight;
    await pumpAt(
      tester,
      times[DailyTime.dhuhr].add(const Duration(hours: 1)),
      store: store,
    );

    final awaiting = find.text('Awaiting check-in');
    await tester.scrollUntilVisible(
      awaiting,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(awaiting, findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^Isha, Sat 14 Nov')), findsOneWidget);
  });

  testWidgets('Today stays usable in Night at twice the text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpAt(
      tester,
      times[DailyTime.dhuhr].add(const Duration(hours: 1)),
      themeMode: ThemeMode.dark,
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('provenance')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });
}
