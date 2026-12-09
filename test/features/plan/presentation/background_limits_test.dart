import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';
import '../fakes.dart';

/// Ticket 05.5: a phone maker's background limits that hold or drop
/// reminders are named, with the setting that lifts them.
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

  InMemoryPlanStore armed() => InMemoryPlanStore()
    ..plan = PrayerActionPlan(
      rules: {Prayer.isha: const OffsetRule(0)},
      arming: ArmingPeriod.recurring,
      armedAt: testNow,
    );

  const battery = 'Battery saver can hold reminders until the screen turns on.';
  const autostart =
      'Autostart is off, so reminders can be missed once Khushu\' is closed.';

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('Today names the first limit and opens its setting', (
    tester,
  ) async {
    final reminders = FakeReminderScheduler()
      ..limits = {BackgroundLimit.autostartOff, BackgroundLimit.batterySaver};
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: armed(),
      reminders: reminders,
    );
    await tester.pumpAndSettle();

    expect(find.text(battery), findsOneWidget);
    expect(find.text(autostart), findsNothing);
    await tapVisible(tester, find.text('Set battery to No restrictions'));
    expect(reminders.backgroundSettingsOpened, [BackgroundLimit.batterySaver]);
  });

  testWidgets('once battery is lifted, coming back shows Autostart; with '
      'both lifted nothing is shown', (tester) async {
    final reminders = FakeReminderScheduler()
      ..limits = {BackgroundLimit.batterySaver, BackgroundLimit.autostartOff};
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: armed(),
      reminders: reminders,
    );
    await tester.pumpAndSettle();
    expect(find.text(battery), findsOneWidget);

    reminders.limits = {BackgroundLimit.autostartOff};
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text(battery), findsNothing);
    expect(find.text(autostart), findsOneWidget);
    await tapVisible(tester, find.text('Allow Autostart'));
    expect(reminders.backgroundSettingsOpened, [BackgroundLimit.autostartOff]);

    reminders.limits = {};
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text(autostart), findsNothing);
  });

  testWidgets('Settings names the limit under the action plan', (tester) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: armed(),
      reminders: FakeReminderScheduler()
        ..limits = {BackgroundLimit.batterySaver},
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(find.text(battery), findsOneWidget);
  });

  testWidgets('without a plan, or with no limits, nothing is claimed', (
    tester,
  ) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: InMemoryPlanStore(),
      reminders: FakeReminderScheduler()
        ..limits = {BackgroundLimit.batterySaver},
    );
    await tester.pumpAndSettle();
    expect(find.text(battery), findsNothing);

    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: armed(),
      reminders: FakeReminderScheduler(),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Battery saver'), findsNothing);
    expect(find.textContaining('Autostart'), findsNothing);
  });
}
