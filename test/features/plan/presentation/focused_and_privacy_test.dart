import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/notification_wording.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';
import '../fakes.dart';

/// Ticket 06: Focused Arrival with an honest fallback, and lock-screen
/// wording that can hide the prayer.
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

  InMemoryPlanStore storeWith([
    InterventionTier tier = InterventionTier.gentle,
  ]) => InMemoryPlanStore()
    ..plan = PrayerActionPlan(
      rules: {Prayer.isha: const OffsetRule(0)},
      arming: ArmingPeriod.recurring,
      armedAt: testNow,
      tier: tier,
    );

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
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

  Future<void> openPlan(WidgetTester tester) async {
    await tester.tap(find.textContaining('View plan', findRichText: true));
    await tester.pumpAndSettle();
  }

  const fallback =
      'Full-screen access is off, so reminders come as a high-priority '
      'notification.';

  testWidgets('choosing Focused saves it, and where full screen is off the '
      'plan and Today say it falls back to a notification', (tester) async {
    final store = storeWith();
    final reminders = FakeReminderScheduler()..fullScreen = false;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: reminders,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('full-screen-off')), findsNothing);

    await openPlan(tester);
    await tapVisible(tester, find.text('Focused'));
    expect(find.text(fallback), findsOneWidget);
    await tapVisible(tester, find.text('Allow full screen'));
    expect(reminders.fullScreenSettingsOpened, 1);

    await tapVisible(tester, find.text('Save plan'));
    expect(store.plan!.tier, InterventionTier.focused);
    expect(reminders.pending.values.map((r) => r.presentation).toSet(), {
      ReminderPresentation.takeover,
    });
    await tester.scrollUntilVisible(
      find.byKey(const Key('full-screen-off')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(fallback), findsOneWidget);
  });

  testWidgets('on Xiaomi, a Strict plan names the lock-screen switches on '
      'Today, and the action opens their page', (tester) async {
    final reminders = FakeReminderScheduler()
      ..fullScreen = false
      ..makerBlocksFullScreen = true;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: storeWith(InterventionTier.strict),
      reminders: reminders,
    );
    await tester.pumpAndSettle();
    final note = find.byKey(const Key('full-screen-off-maker'));
    await tester.scrollUntilVisible(
      note,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('Show on lock screen'), findsOneWidget);
    expect(find.byKey(const Key('full-screen-off')), findsNothing);
    await tapVisible(tester, find.text('Turn both on'));
    expect(reminders.fullScreenSettingsOpened, 1);
  });

  testWidgets('on Xiaomi with both switches on, nothing is shown', (
    tester,
  ) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: storeWith(InterventionTier.strict),
      reminders: FakeReminderScheduler(),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('full-screen-off-maker')), findsNothing);
    expect(find.byKey(const Key('full-screen-off')), findsNothing);
  });

  testWidgets('with full screen allowed, Focused needs no note', (
    tester,
  ) async {
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: storeWith(InterventionTier.focused),
      reminders: FakeReminderScheduler(),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('full-screen-off')), findsNothing);
    await openPlan(tester);
    await tester.scrollUntilVisible(
      find.text('Focused'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text(fallback), findsNothing);
  });

  testWidgets('on iPhone, Focused is a standard notification and nothing '
      'claims a screen takeover', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        planStore: storeWith(InterventionTier.focused),
        reminders: FakeReminderScheduler()..fullScreen = false,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('full-screen-off')), findsNothing);

      await openPlan(tester);
      await tester.scrollUntilVisible(
        find.text('Strict'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(
        find.text(
          'A standard notification on iPhone. No full-screen takeover.',
        ),
        findsOneWidget,
      );
      expect(find.text('Not available on iPhone.'), findsOneWidget);
      expect(find.textContaining('Full-screen access'), findsNothing);
      expect(find.text('Allow full screen'), findsNothing);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('Discreet wording in Settings hides the prayer on every '
      'reminder, and Focused then stays high priority without full screen', (
    tester,
  ) async {
    final wording = InMemoryNotificationWordingRepository();
    final reminders = FakeReminderScheduler();
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: storeWith(InterventionTier.focused),
      reminders: reminders,
      wording: wording,
    );
    await tester.pumpAndSettle();
    expect(reminders.pending.values.first.title, contains('Isha'));

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Lock-screen wording'));
    expect(find.text('Discreet hides prayer and status.'), findsOneWidget);
    await tapVisible(tester, find.text('Discreet'));

    expect(wording.saved, NotificationWording.discreet);
    expect(reminders.pending.values.map((r) => r.title).toSet(), {
      'A reminder is waiting.',
    });
    expect(
      reminders.pending.values.map((r) => r.presentation),
      everyElement(ReminderPresentation.priority),
    );
    expect(find.byKey(const Key('focused-discreet')), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await openPlan(tester);
    await tester.scrollUntilVisible(
      find.text(
        'Discreet wording is on, so reminders come as a high-priority '
        'notification, not full screen.',
      ),
      200,
      scrollable: find.byType(Scrollable).last,
    );
  });

  testWidgets('leaving Arrival releases the lock screen', (tester) async {
    final day = calculator.calculate(profile, const LocalDate(2026, 11, 15));
    final dhuhr = OccurrenceSnapshot(
      id: 'occ-dhuhr',
      occurrence: PlannedOccurrence(
        prayer: Prayer.dhuhr,
        localDate: const LocalDate(2026, 11, 15),
        timeZone: london.timeZone,
        calculatedStart: day[DailyTime.dhuhr],
        windowEnd: day[DailyTime.asr],
        actionAt: day[DailyTime.dhuhr],
        rule: const OffsetRule(0),
      ),
      profile: profile,
      createdAt: day[DailyTime.dhuhr],
    );
    final reminders = FakeReminderScheduler();
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: InMemoryPlanStore()..snapshotsById[dhuhr.id] = dhuhr,
      reminders: reminders,
      now: day[DailyTime.dhuhr].add(const Duration(minutes: 5)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rhythm-dhuhr')));
    await tester.pumpAndSettle();
    expect(find.text('I prayed'), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    expect(reminders.lockScreenReleases, 1);
  });
}
