import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/screens/today_screen.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';
import 'package:khushu/features/schedule/presentation/city_search_screen.dart';

import '../../helpers/khushu_test_app.dart';
import '../plan/fakes.dart';
import '../schedule/fakes.dart';

/// Launch readiness 03: the intro on first launch and the tour on Today.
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

  InMemoryPlanStore withPlan() => InMemoryPlanStore()
    ..plan = PrayerActionPlan(
      rules: {Prayer.isha: const OffsetRule(0)},
      arming: ArmingPeriod.recurring,
      armedAt: testNow,
    );

  group('intro', () {
    testWidgets('first launch shows the intro; Get started on the last page '
        'opens setup step 1 and never shows the intro again', (tester) async {
      final onboarding = InMemoryOnboardingRepository(
        introSeen: false,
        tourSeen: false,
      );
      await pumpKhushu(tester, onboarding: onboarding);
      expect(find.text('Arrive at each prayer.'), findsOneWidget);
      expect(
        find.textContaining('stillness and presence', findRichText: true),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('intro-next')));
      await tester.pumpAndSettle();
      expect(find.text('You choose the moment.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('intro-next')));
      await tester.pumpAndSettle();
      expect(find.text('No streaks. No scores.'), findsOneWidget);
      expect(find.byKey(const Key('intro-skip')), findsNothing);

      await tester.tap(find.text('Get started'));
      await tester.pumpAndSettle();
      expect(onboarding.introSeen, isTrue);
      expect(find.text(citySearchHeadline), findsOneWidget);

      // Backing out of step 1 lands on the welcome, not the intro.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Arrive at each prayer.'), findsNothing);
      expect(find.text('Get started'), findsOneWidget);
    });

    testWidgets('Skip goes to the welcome and is remembered', (tester) async {
      final onboarding = InMemoryOnboardingRepository(introSeen: false);
      await pumpKhushu(tester, onboarding: onboarding);
      await tester.tap(find.byKey(const Key('intro-skip')));
      await tester.pumpAndSettle();
      expect(onboarding.introSeen, isTrue);
      expect(find.text(todayGreeting), findsOneWidget);
      expect(find.text('Get started'), findsOneWidget);
    });

    testWidgets('with a saved schedule, the intro never shows', (tester) async {
      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        onboarding: InMemoryOnboardingRepository(introSeen: false),
      );
      expect(find.text('Arrive at each prayer.'), findsNothing);
    });

    testWidgets('on iPhone, page 2 leaves out Strict and silence', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        await pumpKhushu(
          tester,
          onboarding: InMemoryOnboardingRepository(introSeen: false),
        );
        await tester.tap(find.byKey(const Key('intro-next')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('Focused', findRichText: true),
          findsOneWidget,
        );
        expect(find.textContaining('Strict', findRichText: true), findsNothing);
        expect(find.textContaining('silence the phone'), findsNothing);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('every page holds up at twice the text size on a small '
        'phone', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpKhushu(
        tester,
        onboarding: InMemoryOnboardingRepository(introSeen: false),
      );
      for (var page = 0; page < 3; page++) {
        expect(tester.takeException(), isNull);
        await tester.tap(find.byKey(const Key('intro-next')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);
    });
  });

  group('tour', () {
    testWidgets('with a plan and the tour unseen, four tips run in order '
        'and Done saves it as seen', (tester) async {
      final onboarding = InMemoryOnboardingRepository(tourSeen: false);
      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        planStore: withPlan(),
        onboarding: onboarding,
      );
      await tester.pumpAndSettle();
      final tips = [
        'Your next prayer',
        'Change your times',
        'Today\'s prayers.',
        'What happened, day by day.',
      ];
      for (final (i, tip) in tips.indexed) {
        expect(find.textContaining(tip), findsOneWidget, reason: tip);
        expect(find.text('${i + 1} / 4'), findsOneWidget);
        await tester.tap(find.byKey(const Key('tour-next')));
        await tester.pumpAndSettle();
      }
      expect(find.byKey(const Key('tour-tip')), findsNothing);
      expect(onboarding.tourSeen, isTrue);
    });

    testWidgets('Skip tour ends it at once and saves it as seen', (
      tester,
    ) async {
      final onboarding = InMemoryOnboardingRepository(tourSeen: false);
      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        planStore: withPlan(),
        onboarding: onboarding,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('tour-skip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour-tip')), findsNothing);
      expect(onboarding.tourSeen, isTrue);
    });

    testWidgets('without a plan there is no tour', (tester) async {
      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        onboarding: InMemoryOnboardingRepository(tourSeen: false),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour-tip')), findsNothing);
    });

    testWidgets('Settings → Show the tour again brings it back on Today', (
      tester,
    ) async {
      final onboarding = InMemoryOnboardingRepository();
      await pumpKhushu(
        tester,
        repository: InMemoryProfileRepository(profile),
        planStore: withPlan(),
        onboarding: onboarding,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('tour-tip')), findsNothing);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      final replay = find.byKey(const Key('replay-tour'));
      await tester.scrollUntilVisible(
        replay,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(replay);
      await tester.pumpAndSettle();
      expect(onboarding.tourSeen, isFalse);
      expect(find.textContaining('Your next prayer'), findsOneWidget);
    });
  });
}
