import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/screens/settings_screen.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/presentation/arrival_screen.dart';
import 'package:khushu/features/plan/presentation/completion_delay_screen.dart';
import 'package:khushu/features/plan/presentation/history_screen.dart';
import 'package:khushu/features/plan/presentation/late_check_in_screen.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/plan/presentation/prayer_time_screen.dart';
import 'package:khushu/features/plan/presentation/silence_screens.dart';
import 'package:khushu/features/plan/presentation/strict_arrival_screens.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';
import 'package:khushu/features/schedule/presentation/calculation_settings_screen.dart';
import 'package:khushu/features/schedule/presentation/city_search_screen.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';

import '../features/plan/fakes.dart';
import '../features/schedule/fakes.dart';
import '../helpers/khushu_test_app.dart';

/// Launch readiness 04: every screen holds up on a small phone, a tablet and
/// in landscape, at 1×, 1.3× and 2× text. Each screen is scrolled end to end
/// so lazily built rows are laid out too; any layout error fails the size.
///
/// With [checkWords] on, a single word that breaks mid-word fails too. That
/// needs the app's real fonts: in the wide test font most words break.
void responsivenessSweep({required bool checkWords}) {
  const sizes = {
    'small 320×568': Size(320, 568),
    'phone 360×800': Size(360, 800),
    'tablet 800×1280': Size(800, 1280),
    'phone landscape 800×360': Size(800, 360),
    'tablet landscape 1280×800': Size(1280, 800),
  };
  const scales = [1.0, 1.3, 2.0];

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

  InMemoryPlanStore store({StrictDisarm? disarm}) => InMemoryPlanStore()
    ..plan = PrayerActionPlan(
      rules: {for (final p in Prayer.values) p: const OffsetRule(-10)},
      arming: ArmingPeriod.recurring,
      armedAt: testNow,
      tier: InterventionTier.strict,
      strictDisarm: disarm,
    )
    ..snapshotsById[snapshot.id] = snapshot;

  /// Sets the screen, runs [body] and returns every layout error it raised.
  Future<List<String>> collect(
    WidgetTester tester,
    Size size,
    double scale,
    Future<void> Function(void Function(String) at) body,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final issues = <String>[];
    var where = 'start';
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      final source = RegExp(
        r'lib/[\w/]+\.dart:\d+',
      ).firstMatch(details.toString())?.group(0);
      issues.add(
        '$where: ${details.exceptionAsString().split('\n').first}'
        '${source == null ? '' : ' ($source)'}',
      );
    };
    try {
      await body((label) => where = label);
    } finally {
      FlutterError.onError = original;
    }
    return issues;
  }

  /// A single word laid out narrower than its natural width has broken
  /// mid-word ("Magh/rib"); report it like a layout error.
  void wordCheck(WidgetTester tester) {
    if (!checkWords) return;
    for (final element in find.byType(RichText).evaluate()) {
      final paragraph = element.renderObject! as RenderParagraph;
      if (!paragraph.hasSize) continue;
      final words = paragraph.text.toPlainText().trim();
      if (words.isEmpty || words.contains(RegExp(r'\s'))) continue;
      final natural = paragraph.getMaxIntrinsicWidth(double.infinity);
      if (paragraph.size.width + 0.5 < natural) {
        FlutterError.reportError(
          FlutterErrorDetails(exception: '"$words" broke mid-word'),
        );
      }
    }
  }

  /// Scrolls every vertical scrollable on screen from top to bottom,
  /// checking words at each step.
  Future<void> scrollThrough(WidgetTester tester) async {
    wordCheck(tester);
    for (final element in find.byType(Scrollable).evaluate().toList()) {
      final state = (element as StatefulElement).state as ScrollableState;
      final position = state.position;
      if (position.axis != Axis.vertical || !position.hasContentDimensions) {
        continue;
      }
      for (var step = 0; step < 60; step++) {
        final before = position.pixels;
        if (before >= position.maxScrollExtent) break;
        position.jumpTo(
          (before + position.viewportDimension * .8 + 1).clamp(
            0,
            position.maxScrollExtent,
          ),
        );
        await tester.pump();
        wordCheck(tester);
        if (position.pixels <= before) break;
      }
      position.jumpTo(0);
      await tester.pump();
    }
  }

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final scale in scales) {
      testWidgets('$name at $scale× text: no layout errors', (tester) async {
        final issues = await collect(tester, size, scale, (at) async {
          // The intro, page by page.
          at('intro');
          await pumpKhushu(
            tester,
            onboarding: InMemoryOnboardingRepository(introSeen: false),
          );
          await tester.pumpAndSettle();
          for (var page = 1; page <= 3; page++) {
            at('intro page $page');
            await scrollThrough(tester);
            if (page < 3) {
              await tester.tap(find.byKey(const Key('intro-next')));
              await tester.pumpAndSettle();
            }
          }
          await tester.tap(find.byKey(const Key('intro-next')));
          await tester.pumpAndSettle();
          at('welcome');
          await scrollThrough(tester);

          // Today with the tour, then every screen pushed on top of it.
          await tester.pumpWidget(const SizedBox());
          at('today + tour');
          await pumpKhushu(
            tester,
            repository: InMemoryProfileRepository(profile),
            planStore: store(),
            strictLock: FakeStrictLock()..adminActive = true,
            onboarding: InMemoryOnboardingRepository(tourSeen: false),
            now: times[DailyTime.dhuhr],
          );
          await tester.pumpAndSettle();
          for (var tip = 1; tip <= 2; tip++) {
            at('tour tip $tip');
            // Reachable, scrolling the card if it is taller than the screen.
            await tester.ensureVisible(find.byKey(const Key('tour-next')));
            await tester.pumpAndSettle();
            final next = tester.getRect(find.byKey(const Key('tour-next')));
            if (next.isEmpty || !(Offset.zero & size).contains(next.center)) {
              FlutterError.reportError(
                FlutterErrorDetails(
                  exception: 'Next is off screen or squeezed: $next',
                ),
              );
            }
            await tester.tap(
              find.byKey(const Key('tour-next')),
              warnIfMissed: false,
            );
            await tester.pumpAndSettle();
          }
          if (find.byKey(const Key('tour-tip')).evaluate().isNotEmpty) {
            FlutterError.reportError(
              const FlutterErrorDetails(exception: 'the tour did not finish'),
            );
          }
          at('today');
          await scrollThrough(tester);

          final context = tester.element(find.byType(Navigator).first);
          final today = (await ProviderScope.containerOf(
            context,
          ).read(todayScheduleProvider.future))!;
          final plan = store().plan!;
          final screens = <String, Widget>{
            'plan': PlanScreen(today: today.schedule, current: plan),
            'plan (setup)': PlanScreen(today: today.schedule, onboarding: true),
            'prayer time': PrayerTimeScreen(
              prayer: Prayer.asr,
              today: today.schedule,
              initial: const OffsetRule(-10),
            ),
            'completion delay': const CompletionDelayScreen(initial: 15),
            'with the reminder': const ArrivalActionsScreen(
              prayer: Prayer.asr,
              actionTime: '14:05',
            ),
            'silence access': const SilenceAccessScreen(),
            'strict intro': StrictIntroScreen(arm: () async {}),
            'strict requirements': StrictRequirementsScreen(arm: () async {}),
            'strict on': const StrictArmedScreen(),
            'reminder': const ArrivalScreen(occurrenceId: 'occ-asr'),
            'history': const HistoryScreen(),
            'late check-in': const LateCheckInScreen(),
            'settings': SettingsScreen(onThemeChanged: (_) {}),
            'city search': const CitySearchScreen(),
            'calculation': CalculationSettingsScreen(
              location: today.profile.location,
              timeZone: today.profile.timeZone,
              initialSettings: today.profile.settings,
            ),
          };
          final navigator = tester.state<NavigatorState>(
            find.byType(Navigator).first,
          );
          for (final MapEntry(key: label, value: screen) in screens.entries) {
            at(label);
            navigator.push(MaterialPageRoute<void>(builder: (_) => screen));
            await tester.pumpAndSettle();
            await scrollThrough(tester);
            navigator.pop();
            await tester.pumpAndSettle();
          }

          // Strict turned off, on Today and on the repair screen.
          await tester.pumpWidget(const SizedBox());
          at('today, strict off');
          await pumpKhushu(
            tester,
            repository: InMemoryProfileRepository(profile),
            planStore: store(
              disarm: StrictDisarm(
                at: testNow,
                missing: {StrictRequirement.deviceAdmin},
              ),
            ),
            strictLock: FakeStrictLock()..adminActive = false,
            now: times[DailyTime.dhuhr],
          );
          await tester.pumpAndSettle();
          await scrollThrough(tester);
          at('strict repair');
          tester
              .state<NavigatorState>(find.byType(Navigator).first)
              .push(
                MaterialPageRoute<void>(
                  builder: (_) => const StrictRepairScreen(),
                ),
              );
          await tester.pumpAndSettle();
          await scrollThrough(tester);
        });
        expect(issues, isEmpty, reason: issues.toSet().join('\n'));
      }, timeout: const Timeout(Duration(seconds: 90)));
    }
  }
}
