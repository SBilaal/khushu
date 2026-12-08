import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/schedule/presentation/city_search_screen.dart';
import 'package:khushu/app/widgets/widgets.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../../features/schedule/fakes.dart';
import '../../helpers/khushu_test_app.dart';

void main() {
  const calculator = AdhanPrayerTimesCalculator();
  final london = testCities.first;

  InMemoryProfileRepository savedLondon() {
    final settings = CalculationSettings.defaultsFor(london.latitude);
    return InMemoryProfileRepository(
      PrayerTimesProfile(
        location: ScheduleLocation.fromCity(london),
        timeZone: london.timeZone,
        settings: settings,
        resolved: calculator.resolve(settings),
        engine: calculator.engine,
      ),
    );
  }

  Future<void> openSettings(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
  }

  testWidgets('Today keeps a quiet top bar and no calculation button', (
    tester,
  ) async {
    await pumpKhushu(tester, repository: savedLondon());
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel("khushu'"), findsOneWidget);
    expect(find.byTooltip('Habit history'), findsOneWidget);
    expect(find.byTooltip('Settings'), findsOneWidget);
    expect(find.byTooltip('Appearance preview'), findsNothing);
    expect(find.text('Calculation settings'), findsNothing);
  });

  testWidgets('Settings gathers the saved schedule entries', (tester) async {
    await pumpKhushu(tester, repository: savedLondon());
    await openSettings(tester);

    expect(find.text('Settings.'), findsOneWidget);
    expect(find.text('Prayer location'), findsOneWidget);
    expect(find.text(ScheduleLocation.fromCity(london).label), findsOneWidget);
    expect(find.text('Calculation'), findsOneWidget);
    // Short labels keep the value on one line; full names stay on the
    // calculation screen and in history provenance.
    expect(find.text('MWL · Standard'), findsOneWidget);
    expect(find.text('Action plan'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);

    await tester.tap(find.text('Action plan'));
    await tester.pumpAndSettle();
    expect(find.byType(BackButton), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Prayer location'));
    await tester.pumpAndSettle();
    expect(find.text(citySearchHeadline), findsOneWidget);
    // Changing the location is not first setup, so there is no step count.
    expect(find.text('1 / 3'), findsNothing);
  });

  testWidgets('values sit on the trailing edge and the picker is compact', (
    tester,
  ) async {
    await pumpKhushu(tester, repository: savedLondon());
    await openSettings(tester);

    // Mockup 1k: each value lines up with the row's right edge.
    for (final value in ['MWL · Standard', 'Off']) {
      final row = find.ancestor(
        of: find.text(value),
        matching: find.byType(KhushuSettingsRow),
      );
      expect(
        tester.getTopRight(find.text(value)).dx,
        moreOrLessEquals(tester.getTopRight(row).dx, epsilon: 0.5),
        reason: '$value is right-aligned',
      );
    }

    // The appearance track hugs its two choices instead of filling the row.
    final picker = tester.getSize(
      find.byType(KhushuSegmentedPicker<ThemeMode>),
    );
    final page = tester.getSize(find.byType(Scaffold).last);
    expect(picker.width, lessThan(page.width * .75));
  });

  testWidgets('before setup only the location entry is offered', (
    tester,
  ) async {
    await pumpKhushu(tester);
    await openSettings(tester);

    expect(find.text('Not set'), findsOneWidget);
    expect(find.text('Calculation'), findsNothing);
    expect(find.text('Action plan'), findsNothing);
  });

  testWidgets('the appearance picker changes the running app', (tester) async {
    final appearance = InMemoryAppearanceRepository();
    await pumpKhushu(tester, appearance: appearance);
    await openSettings(tester);

    await tester.tap(find.text('Night'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings.'))).brightness,
      Brightness.dark,
    );
    expect(appearance.saved, ThemeMode.dark, reason: 'remembered for launch');

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );

    await openSettings(tester);
    await tester.tap(find.text('Earthbound'));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Settings.'))).brightness,
      Brightness.light,
    );
    expect(appearance.saved, ThemeMode.light);
  });

  testWidgets('Settings stays usable at twice the text size', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpKhushu(tester, repository: savedLondon());
    await openSettings(tester);
    await tester.scrollUntilVisible(find.text('Appearance specimen'), 200);
    expect(tester.takeException(), isNull);
  });
}
