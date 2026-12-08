import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/data/iana_zone_converter.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';
import 'package:khushu/features/schedule/presentation/calculation_settings_screen.dart';
import 'package:khushu/features/schedule/presentation/time_format.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';

import '../../../helpers/khushu_test_app.dart';
import '../fakes.dart';

void main() {
  const calculator = AdhanPrayerTimesCalculator();
  final zones = IanaZoneConverter();
  final london = testCities.first;

  /// What the real engine gives London today, shown in London time.
  String expectedLondon(DailyTime time, CalculationSettings settings) {
    final profile = PrayerTimesProfile(
      location: ScheduleLocation.fromCity(london),
      timeZone: london.timeZone,
      settings: settings,
      resolved: calculator.resolve(settings),
      engine: calculator.engine,
    );
    final schedule = calculator.calculate(
      profile,
      const LocalDate(2026, 11, 15),
    );
    return formatClock(zones.wallClock(london.timeZone, schedule[time]));
  }

  // Today's rhythm row is name, time, status; the time is the second text.
  String shown(WidgetTester tester, DailyTime time) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.byKey(Key('rhythm-${time.name}')),
          matching: find.byType(Text),
        ),
      )
      .elementAt(1)
      .data!;

  FilledButton continueButton(WidgetTester tester) => tester
      .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'));

  FilledButton saveButton(WidgetTester tester) => tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Save changes'),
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

  testWidgets('a guest searches, reviews the defaults and sees today\'s '
      'schedule in the city\'s time zone', (tester) async {
    final repository = InMemoryProfileRepository();
    await pumpKhushu(tester, repository: repository);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'lon');
    await tester.pumpAndSettle();
    expect(find.text('England, United Kingdom'), findsOneWidget);
    expect(find.text('Ontario, Canada'), findsOneWidget);
    expect(find.text('Europe/London'), findsOneWidget);

    // Continue waits for a choice.
    expect(continueButton(tester).onPressed, isNull);
    await tester.tap(find.text('England, United Kingdom'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();

    expect(find.text(calculationProfileHeadline), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    expect(find.text('London, England, United Kingdom'), findsOneWidget);
    expect(find.text('MWL'), findsOneWidget);
    expect(
      find.text('A common default, not the only correct one.'),
      findsOneWidget,
    );
    expect(find.text('Seventh of the night'), findsOneWidget);
    final defaults = CalculationSettings.defaultsFor(london.latitude);
    await tester.scrollUntilVisible(
      find.byKey(const Key('preview-isha')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    for (final time in DailyTime.values) {
      expect(
        find.descendant(
          of: find.byKey(Key('preview-${time.name}')),
          matching: find.text(expectedLondon(time, defaults)),
        ),
        findsOneWidget,
      );
    }

    await tapVisible(tester, find.text('Use this profile'));
    // Step 3, the action plan, opens over Today; leaving it shows Today.
    expect(find.byType(PlanScreen), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Sunday · 15 November'), findsOneWidget);
    // Sunrise is not a prayer, so Today's rhythm lists only the five.
    expect(find.byKey(const Key('rhythm-sunrise')), findsNothing);
    for (final time in DailyTime.values.where((t) => t != DailyTime.sunrise)) {
      expect(shown(tester, time), expectedLondon(time, defaults));
    }
    // The location moves from the heading to the provenance line.
    await tester.scrollUntilVisible(
      find.byKey(const Key('provenance')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(
      find.textContaining('London, England, United Kingdom'),
      findsOneWidget,
    );
    expect(repository.saved!.engine.version, '2.0.1');
    expect(repository.saved!.resolved.fajrAngle, 18);
  });

  testWidgets('a relaunch shows the saved schedule without setup', (
    tester,
  ) async {
    final settings = CalculationSettings.defaultsFor(london.latitude);
    final repository = InMemoryProfileRepository(
      PrayerTimesProfile(
        location: ScheduleLocation.fromCity(london),
        timeZone: london.timeZone,
        settings: settings,
        resolved: calculator.resolve(settings),
        engine: calculator.engine,
      ),
    );

    await pumpKhushu(tester, repository: repository);

    expect(find.text('Get started'), findsNothing);
    expect(
      shown(tester, DailyTime.dhuhr),
      expectedLondon(DailyTime.dhuhr, settings),
    );
  });

  testWidgets('changing Asr and an offset updates the saved schedule', (
    tester,
  ) async {
    final settings = CalculationSettings.defaultsFor(london.latitude);
    final repository = InMemoryProfileRepository(
      PrayerTimesProfile(
        location: ScheduleLocation.fromCity(london),
        timeZone: london.timeZone,
        settings: settings,
        resolved: calculator.resolve(settings),
        engine: calculator.engine,
      ),
    );
    await pumpKhushu(tester, repository: repository);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Calculation'));
    await tester.pumpAndSettle();
    expect(find.text(calculationAdvancedHeadline), findsOneWidget);
    expect(find.text('Muslim World League'), findsOneWidget);
    expect(find.text('Fajr 18° · Isha 17° · Dhuhr +1 min'), findsOneWidget);
    expect(saveButton(tester).onPressed, isNull);

    await tester.tap(find.byKey(const Key('madhhab-row')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AsrMadhhab.hanafi.label).last);
    await tester.pumpAndSettle();
    expect(find.text(AsrMadhhab.hanafi.shortLabel), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('offset-maghrib')));
    await tester.tap(find.byTooltip('Later Maghrib'));
    await tester.tap(find.byTooltip('Later Maghrib'));
    await tester.pumpAndSettle();
    expect(find.text('+2 min'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Text>(find.byKey(const Key('offset-maghrib'))).data,
      '+2',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('calculation-provenance')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.textContaining('adhan_dart 2.0.1'), findsOneWidget);
    await tapVisible(tester, find.text('Save changes'));

    final changed = settings
        .copyWith(madhhab: AsrMadhhab.hanafi)
        .withOffset(DailyTime.maghrib, 2);
    expect(repository.saved!.settings, changed);
    expect(repository.saved!.location, ScheduleLocation.fromCity(london));
    expect(
      shown(tester, DailyTime.asr),
      expectedLondon(DailyTime.asr, changed),
    );
    expect(
      shown(tester, DailyTime.maghrib),
      expectedLondon(DailyTime.maghrib, changed),
    );
    expect(
      shown(tester, DailyTime.asr),
      isNot(expectedLondon(DailyTime.asr, settings)),
    );
  });

  testWidgets('setup screens stay usable at twice the text size', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpKhushu(tester);

    await tapVisible(tester, find.text('Get started'));
    await tester.scrollUntilVisible(
      find.byType(TextField),
      100,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.enterText(find.byType(TextField), 'lon');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('England, United Kingdom'));
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('Use this profile'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('provenance')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);

    // The advanced view, from Settings, also fits.
    await tester.scrollUntilVisible(
      find.byTooltip('Settings'),
      -200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Calculation'));
    await tester.scrollUntilVisible(
      find.byKey(const Key('calculation-provenance')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
  });
}
