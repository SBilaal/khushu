import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/presentation/completion_delay_screen.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/plan/presentation/prayer_time_screen.dart';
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
    // Lazy lists build only what is near the viewport; scroll down to
    // anything not yet built.
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  DateTime wall(DateTime utc) => zones.wallClock('Europe/London', utc);

  Future<String> ruleShown(WidgetTester tester, Prayer prayer) async {
    final finder = find.byKey(Key('plan-rule-${prayer.name}'));
    await tester.scrollUntilVisible(
      finder,
      100,
      scrollable: find.byType(Scrollable).last,
    );
    return tester.widget<Text>(finder).data!;
  }

  Future<void> tapStepper(WidgetTester tester, String tooltip) async {
    await tester.ensureVisible(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip(tooltip));
    await tester.pumpAndSettle();
  }

  String actionTime(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const Key('action-time'))).data!;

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
    expect(find.text(planHeadline), findsOneWidget);
    // Editing from Today is not first setup, so there is no step count.
    expect(find.text('3 / 3'), findsNothing);
    expect(await ruleShown(tester, Prayer.dhuhr), 'Off');

    // Dhuhr: ten minutes after the calculated start.
    await tapVisible(tester, find.byKey(const Key('plan-dhuhr')));
    expect(find.text(prayerTimeHeadline), findsOneWidget);
    final dhuhrStart = wall(todayTimes[DailyTime.dhuhr]);
    expect(actionTime(tester), formatClock(dhuhrStart));
    await tapStepper(tester, 'Later Dhuhr reminder');
    await tapStepper(tester, 'Later Dhuhr reminder');
    expect(find.text('+10 min after calculated start'), findsOneWidget);
    expect(
      actionTime(tester),
      formatClock(dhuhrStart.add(const Duration(minutes: 10))),
    );
    await tapVisible(tester, find.text('Save for Dhuhr'));
    expect(await ruleShown(tester, Prayer.dhuhr), '+10 min');

    // Asr: a fixed time, starting from the calculated start.
    await tapVisible(tester, find.byKey(const Key('plan-asr')));
    await tester.tap(find.text('Fixed'));
    await tester.pumpAndSettle();
    final asrStart = wall(todayTimes[DailyTime.asr]);
    expect(actionTime(tester), formatClock(asrStart));
    await tapVisible(tester, find.text('Save for Asr'));
    expect(await ruleShown(tester, Prayer.asr), formatClock(asrStart));

    await tapVisible(tester, find.text('Save plan'));

    expect(store.plan!.rules, {
      Prayer.dhuhr: const OffsetRule(10),
      Prayer.asr: FixedTimeRule(
        zones.wallClock('Europe/London', todayTimes[DailyTime.asr]).hour,
        zones.wallClock('Europe/London', todayTimes[DailyTime.asr]).minute,
      ),
    });
    expect(store.plan!.arming, ArmingPeriod.recurring);
    expect(reminders.pending, hasLength(14)); // Two prayers, seven days.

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

  testWidgets('with notifications off, Today shows the 6c card in place of '
      'the next prayer and offers to turn them on', (tester) async {
    final store = InMemoryPlanStore()
      ..plan = PrayerActionPlan(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        armedAt: testNow,
      );
    final reminders = FakeReminderScheduler(
      allowed: false,
      grantOnRequest: false,
    );
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: reminders,
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('notifications-off')), findsOneWidget);
    expect(find.text('REMINDERS INACTIVE'), findsOneWidget);
    expect(find.text('Notifications are off for Khushu\'.'), findsOneWidget);
    expect(find.byKey(const Key('next-prayer')), findsNothing);
    // Times still show.
    expect(find.byKey(const Key('rhythm-fajr')), findsOneWidget);

    // Refused again: the phone's notification settings open instead.
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();
    expect(reminders.permissionRequests, 1);
    expect(reminders.settingsOpened, 1);
    expect(find.byKey(const Key('notifications-off')), findsOneWidget);

    // Allowed: the card gives way to the next prayer.
    reminders.grantOnRequest = true;
    await tester.tap(find.text('Turn on notifications'));
    await tester.pumpAndSettle();
    expect(reminders.settingsOpened, 1);
    expect(find.byKey(const Key('notifications-off')), findsNothing);
    expect(find.byKey(const Key('next-prayer')), findsOneWidget);
  });

  testWidgets('without exact timing, Today says reminders can be late and '
      'opens the setting', (tester) async {
    final store = InMemoryPlanStore()
      ..plan = PrayerActionPlan(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        armedAt: testNow,
      );
    final reminders = FakeReminderScheduler()..exactAllowed = false;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: reminders,
    );
    await tester.pumpAndSettle();

    // Reminders still arrive, so the next prayer stays.
    expect(find.byKey(const Key('next-prayer')), findsOneWidget);
    expect(find.byKey(const Key('exact-timing-off')), findsOneWidget);
    await tester.tap(find.text('Allow exact timing'));
    await tester.pumpAndSettle();
    expect(reminders.exactSettingsOpened, 1);
  });

  testWidgets('with exact timing, or no plan, there is no timing note', (
    tester,
  ) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      reminders: FakeReminderScheduler()..exactAllowed = false,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exact-timing-off')), findsNothing);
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

  testWidgets('a prayer is switched off, another uses its calculated start, '
      'and the completion delay changes', (tester) async {
    final store = InMemoryPlanStore()
      ..plan = PrayerActionPlan(
        rules: {
          Prayer.dhuhr: const OffsetRule(15),
          Prayer.maghrib: const OffsetRule(10),
          Prayer.isha: const OffsetRule(0),
        },
        arming: ArmingPeriod.recurring,
        armedAt: testNow,
      );
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: FakeReminderScheduler(),
    );
    await tester.pumpAndSettle();
    await tapVisible(tester, cardAction('View plan'));

    expect(await ruleShown(tester, Prayer.isha), 'At start');
    await tapVisible(tester, find.byTooltip('Turn off Isha reminder'));
    expect(await ruleShown(tester, Prayer.isha), 'Off');

    await tester.scrollUntilVisible(
      find.byKey(const Key('plan-maghrib')),
      -100,
      scrollable: find.byType(Scrollable).last,
    );
    await tapVisible(tester, find.byKey(const Key('plan-maghrib')));
    await tapVisible(tester, find.text('Use calculated start'));
    expect(await ruleShown(tester, Prayer.maghrib), 'At start');

    // On Android every arrival style can be chosen, Strict included.
    await tester.scrollUntilVisible(
      find.text('Strict'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.text('Android only · locks the screen once at the reminder.'),
      findsOneWidget,
    );
    expect(find.textContaining('Not available yet'), findsNothing);

    await tapVisible(tester, find.byKey(const Key('completion-delay-row')));
    expect(find.text(completionDelayHeadline), findsOneWidget);
    expect(find.text('15 min'), findsOneWidget);
    // The example is the first prayer in the plan: Dhuhr, 15 min late.
    final preparation = wall(
      todayTimes[DailyTime.dhuhr],
    ).add(const Duration(minutes: 15));
    expect(find.text('Dhuhr preparation'), findsOneWidget);
    expect(find.text(formatClock(preparation)), findsOneWidget);
    await tapStepper(tester, 'Ask later');
    expect(find.text('20 min'), findsOneWidget);
    expect(
      find.text(formatClock(preparation.add(const Duration(minutes: 20)))),
      findsOneWidget,
    );
    await tapVisible(tester, find.text('Save'));
    expect(find.text('20 min later'), findsOneWidget);

    await tapVisible(tester, find.text('Save plan'));
    expect(store.plan!.rules, {
      Prayer.dhuhr: const OffsetRule(15),
      Prayer.maghrib: const OffsetRule(0),
    });
    expect(store.plan!.completionDelayMinutes, 20);
  });

  testWidgets('first setup ends on the plan as step 3', (tester) async {
    await pumpKhushu(tester, repository: InMemoryProfileRepository());
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lon');
    await tester.pumpAndSettle();
    await tester.tap(find.text('England, United Kingdom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Use this profile'));

    expect(find.text(planHeadline), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
    expect(find.text('Turn off reminders'), findsNothing);
  });

  testWidgets('plan screens stay usable at twice the text size in Night', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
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
      themeMode: ThemeMode.dark,
    );
    await tester.pumpAndSettle();

    await tapVisible(tester, cardAction('View plan'));
    await tester.scrollUntilVisible(
      find.text('Strict'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.byKey(const Key('plan-asr')),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tapVisible(tester, find.byKey(const Key('plan-asr')));
    await tester.scrollUntilVisible(
      find.text('Calculated start'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('completion-delay-row')));
    expect(tester.takeException(), isNull);
  });
}
