import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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
  final settings = CalculationSettings.defaultsFor(london.latitude);
  final profile = PrayerTimesProfile(
    location: ScheduleLocation.fromCity(london),
    timeZone: london.timeZone,
    settings: settings,
    resolved: calculator.resolve(settings),
    engine: calculator.engine,
  );
  final todayTimes = calculator.calculate(
    profile,
    const LocalDate(2026, 11, 15),
  );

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

  // The next-prayer card's action is rich text ending in an arrow.
  Finder cardAction(String label) =>
      find.textContaining(label, findRichText: true);

  testWidgets('a user picks prayers and rules, turns reminders on, and sees '
      'the next reminder on Today', (tester) async {
    final store = InMemoryPlanStore();
    final reminders = FakeReminderScheduler();
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: reminders,
    );
    await tester.pumpAndSettle();

    await tapVisible(tester, cardAction('Set up reminders'));
    await tapVisible(tester, find.byKey(const Key('select-dhuhr')));
    await tapVisible(tester, find.byTooltip('Later Dhuhr reminder'));
    await tapVisible(tester, find.byTooltip('Later Dhuhr reminder'));
    expect(find.text('10 min after the start'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('select-asr')));
    await tapVisible(tester, find.text('Fixed time').last);
    await tapVisible(tester, find.text('Turn on reminders'));

    expect(store.plan!.rules, {
      Prayer.dhuhr: const OffsetRule(10),
      Prayer.asr: FixedTimeRule(
        zones.wallClock('Europe/London', todayTimes[DailyTime.asr]).hour,
        zones.wallClock('Europe/London', todayTimes[DailyTime.asr]).minute,
      ),
    });
    expect(store.plan!.arming, ArmingPeriod.recurring);
    expect(reminders.pending, hasLength(6));

    final dhuhrAction = todayTimes[DailyTime.dhuhr].add(
      const Duration(minutes: 10),
    );
    // Dhuhr is next, so the card names its reminder time.
    expect(
      find.descendant(
        of: find.byKey(const Key('next-prayer')),
        matching: find.textContaining(
          'reminder ${formatClock(zones.wallClock('Europe/London', dhuhrAction))}',
        ),
      ),
      findsOneWidget,
    );
    expect(cardAction('View plan'), findsOneWidget);
    expect(find.byKey(const Key('notifications-off')), findsNothing);
  });

  testWidgets('Today says when notifications are off', (tester) async {
    final store = InMemoryPlanStore()
      ..plan = PrayerActionPlan(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        armedAt: testNow,
      );
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: FakeReminderScheduler(allowed: false),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('notifications-off')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.byKey(const Key('notifications-off')), findsOneWidget);
  });

  testWidgets('turning the plan off cancels reminders', (tester) async {
    final store = InMemoryPlanStore()
      ..plan = PrayerActionPlan(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        armedAt: testNow,
      );
    final reminders = FakeReminderScheduler();
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: reminders,
    );
    await tester.pumpAndSettle();
    expect(reminders.pending, isNotEmpty);

    await tapVisible(tester, cardAction('View plan'));
    await tapVisible(tester, find.text('Turn off reminders'));

    expect(store.plan, isNull);
    expect(reminders.pending, isEmpty);
    expect(cardAction('Set up reminders'), findsOneWidget);
  });
}
