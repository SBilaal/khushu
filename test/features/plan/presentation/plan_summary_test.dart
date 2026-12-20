import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/presentation/plan_summary.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../../helpers/khushu_test_app.dart';
import '../../schedule/fakes.dart';

/// The plan screen explains itself with "What will happen" instead of a
/// tour: the person's own choices, in plain words.
void main() {
  group('describePlan', () {
    List<String> describe({
      ArmingPeriod arming = ArmingPeriod.recurring,
      InterventionTier tier = InterventionTier.gentle,
      List<String> others = const [],
      int? silence,
      bool iPhone = false,
    }) => describePlan(
      example: (prayer: 'Isha', time: '19:46'),
      others: others,
      arming: arming,
      tier: tier,
      completionDelayMinutes: 15,
      iPhone: iPhone,
      silenceMinutes: silence,
    );

    test('a Gentle daily plan for one prayer', () {
      expect(describe(), [
        'Every day at Isha (19:46), you get a notification.',
        '15 minutes later, Khushu\' asks if you have prayed. No reply is '
            'fine.',
      ]);
    });

    test('Strict with silence, and the other prayers in a list', () {
      expect(
        describe(
          tier: InterventionTier.strict,
          silence: 20,
          others: ['Asr', 'Maghrib'],
        ),
        [
          'Every day at Isha (19:46), a full screen asks you to stop and get '
              'ready, and the screen locks once.',
          'Your phone goes quiet for 20 minutes, then sound comes back on.',
          '15 minutes later, Khushu\' asks if you have prayed. No reply is '
              'fine.',
          'Asr and Maghrib work the same way, each at its own time.',
        ],
      );
    });

    test('Focused is a notification on iPhone', () {
      expect(
        describe(tier: InterventionTier.focused, iPhone: true).first,
        'Every day at Isha (19:46), you get a notification.',
      );
      expect(
        describe(tier: InterventionTier.focused).first,
        'Every day at Isha (19:46), a full screen asks you to stop and get '
        'ready.',
      );
    });

    test('how long the plan lasts leads the first line', () {
      expect(describe(arming: ArmingPeriod.today).first, startsWith('Today'));
      expect(
        describe(arming: ArmingPeriod.nextPrayer, others: ['Fajr']),
        contains('Only the next of your chosen prayers is planned.'),
      );
    });
  });

  testWidgets('the plan screen shows the summary once a prayer is chosen '
      'and updates it as choices change', (tester) async {
    const calculator = AdhanPrayerTimesCalculator();
    final london = testCities.first;
    final settings = CalculationSettings.defaultsFor(london.latitude);
    await pumpKhushu(
      tester,
      repository: InMemoryProfileRepository(
        PrayerTimesProfile(
          location: ScheduleLocation.fromCity(london),
          timeZone: london.timeZone,
          settings: settings,
          resolved: calculator.resolve(settings),
          engine: calculator.engine,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.textContaining('Set up reminders', findRichText: true),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('plan-summary')), findsNothing);

    await tester.tap(find.byKey(const Key('toggle-isha')));
    await tester.pumpAndSettle();
    final summary = find.byKey(const Key('plan-summary'));
    await tester.scrollUntilVisible(
      summary,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.descendant(
        of: summary,
        matching: find.textContaining('you get a notification'),
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.text('Focused'));
    await tester.tap(find.text('Focused'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: summary,
        matching: find.textContaining('a full screen asks you'),
      ),
      findsOneWidget,
    );
  });
}
