import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/domain/strict_lock.dart';
import 'package:khushu/features/plan/presentation/history_screen.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';
import '../fakes.dart';

/// Ticket 07: Strict Arrival is armed deliberately, says when it locks,
/// disarms visibly, and is re-armed only by the user.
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

  bool enabled(WidgetTester tester, String label) =>
      tester
          .widget<ButtonStyleButton>(
            find.ancestor(
              of: find.text(label),
              matching: find.bySubtype<ButtonStyleButton>(),
            ),
          )
          .onPressed !=
      null;

  Future<void> resume(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  /// Opens the plan from Today, turns Dhuhr on, picks Strict and saves.
  Future<void> chooseStrictAndSave(WidgetTester tester) async {
    await tapVisible(
      tester,
      find.textContaining('Set up reminders', findRichText: true),
    );
    expect(find.text(planHeadline), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('toggle-dhuhr')));
    await tapVisible(tester, find.text('Strict'));
    await tapVisible(tester, find.text('Save plan'));
  }

  testWidgets('Strict is armed through what it does, then its requirements, '
      'and Arm stays off until all three are on', (tester) async {
    final store = InMemoryPlanStore();
    final reminders = FakeReminderScheduler()..exactAllowed = false;
    final strict = FakeStrictLock()..adminActive = false;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      reminders: reminders,
      strictLock: strict,
    );
    await tester.pumpAndSettle();
    await chooseStrictAndSave(tester);

    // 3d: nothing is saved or asked for yet.
    expect(find.text('A lock you choose.', findRichText: true), findsOneWidget);
    expect(find.text('Android only · 1 / 3'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Know or bypass your device credential.'),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    expect(store.plan, isNull);
    expect(strict.adminRequests, 0);

    // 3e: two of the three are off.
    await tapVisible(tester, find.text('Continue'));
    expect(find.text('2 REQUIREMENTS LEFT'), findsOneWidget);
    expect(enabled(tester, 'Arm Strict Arrival'), isFalse);

    // Exact alarms: the user allows it in system settings and comes back.
    await tapVisible(tester, find.text('Allow'));
    expect(reminders.exactSettingsOpened, 1);
    reminders.exactAllowed = true;
    await resume(tester);
    expect(find.text('1 REQUIREMENT LEFT'), findsOneWidget);

    // Device Admin: Android's own screen, where the user turns it on.
    await tapVisible(tester, find.text('Enable'));
    expect(strict.adminRequests, 1);
    expect(find.text('READY TO ARM'), findsOneWidget);
    expect(store.plan, isNull, reason: 'still nothing armed');

    await tapVisible(tester, find.text('Arm Strict Arrival'));

    // 3f: armed, with the next lock and the plan it belongs to.
    expect(store.plan!.tier, InterventionTier.strict);
    expect(store.plan!.strictDisarm, isNull);
    expect(
      find.textContaining('is armed.', findRichText: true),
      findsOneWidget,
    );
    expect(find.byKey(const Key('strict-next-lock')), findsOneWidget);
    expect(strict.scheduled, isNotEmpty);

    await tapVisible(tester, find.text('Done'));
    expect(find.byKey(const Key('strict-armed')), findsOneWidget);
  });

  testWidgets('"Keep Focused instead" returns to the plan with Focused '
      'chosen, and nothing armed', (tester) async {
    final store = InMemoryPlanStore();
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
    );
    await tester.pumpAndSettle();
    await chooseStrictAndSave(tester);

    await tapVisible(tester, find.text('Keep Focused instead'));

    expect(find.byType(PlanScreen), findsOneWidget);
    expect(store.plan, isNull);
    await tapVisible(tester, find.text('Save plan'));
    expect(store.plan!.tier, InterventionTier.focused);
  });

  testWidgets('a lost requirement shows on Today; repair shows it live, '
      'and only Arm brings Strict back', (tester) async {
    final store = InMemoryPlanStore()
      ..plan = PrayerActionPlan(
        rules: {Prayer.isha: const OffsetRule(0)},
        arming: ArmingPeriod.recurring,
        armedAt: testNow,
        tier: InterventionTier.strict,
      );
    final strict = FakeStrictLock()..adminActive = false;
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(profile),
      planStore: store,
      strictLock: strict,
    );
    await tester.pumpAndSettle();

    // Device Admin was turned off while Khushu' was closed.
    expect(find.byKey(const Key('strict-disarmed')), findsOneWidget);
    expect(find.text('Device Admin was turned off.'), findsOneWidget);
    expect(find.byKey(const Key('strict-armed')), findsNothing);

    await tapVisible(tester, find.text('Repair Strict Arrival'));
    expect(
      find.textContaining('is disarmed.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('NEEDS REPAIR'), findsOneWidget);
    expect(enabled(tester, 'Arm Strict Arrival'), isFalse);

    await tapVisible(tester, find.text('Enable Device Admin'));
    expect(strict.adminActive, isTrue);
    // The cause stays on record, but nothing re-arms by itself.
    expect(find.text('Device Admin was turned off.'), findsOneWidget);
    expect(find.text('READY TO ARM AGAIN'), findsOneWidget);
    expect(store.plan!.strictDisarm, isNotNull);

    await tapVisible(tester, find.text('Arm Strict Arrival'));
    expect(store.plan!.strictDisarm, isNull);
    expect(find.byKey(const Key('strict-disarmed')), findsNothing);
    expect(find.byKey(const Key('strict-armed')), findsOneWidget);
  });

  test('the history line never claims a lock the phone did not see', () {
    final at = DateTime.utc(2026, 11, 15, 12, 30);
    String wall(DateTime t) =>
        '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
    StrictLockRecord record([StrictLockAttempt? attempt]) =>
        StrictLockRecord(id: 1, occurrenceId: 'o', at: at, attempt: attempt);
    StrictLockAttempt attempt(StrictLockOutcome outcome, [String? reason]) =>
        StrictLockAttempt(
          attemptedAt: at.add(const Duration(minutes: 1)),
          outcome: outcome,
          reason: reason,
        );

    expect(
      strictLockLine(record(), wall),
      'Lock requested 12:30 · nothing '
      'recorded',
    );
    expect(
      strictLockLine(record(attempt(StrictLockOutcome.locked)), wall),
      'Locked 12:31',
    );
    expect(
      strictLockLine(record(attempt(StrictLockOutcome.alreadyLocked)), wall),
      'Lock 12:31 · phone was already locked',
    );
    expect(
      strictLockLine(record(attempt(StrictLockOutcome.unconfirmed)), wall),
      'Lock 12:31 · not confirmed',
    );
    expect(
      strictLockLine(record(attempt(StrictLockOutcome.failed, 'late')), wall),
      'Lock failed 12:31 · came too late',
    );
  });
}
