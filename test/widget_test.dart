import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/schedule/presentation/city_search_screen.dart';
import 'package:khushu/app/screens/today_screen.dart';

import 'helpers/khushu_test_app.dart';

void main() {
  testWidgets('launches the branded Today shell', (WidgetTester tester) async {
    await pumpKhushu(tester);

    expect(find.text('khushu\''), findsOneWidget);
    expect(find.text(todayGreeting), findsOneWidget);
  });

  testWidgets('Today inherits the Earthbound paper background', (
    WidgetTester tester,
  ) async {
    await pumpKhushu(tester);
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFFDAD7CD));
  });

  testWidgets('Today text inherits the Earthbound primary text colour', (
    WidgetTester tester,
  ) async {
    await pumpKhushu(tester);

    final context = tester.element(find.text(todayGreeting));
    expect(DefaultTextStyle.of(context).style.color, const Color(0xFF344E41));
  });
  testWidgets('Night renders the same shell with paper text', (tester) async {
    await pumpKhushu(tester, themeMode: ThemeMode.dark);
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFF1F342D));
    final labelContext = tester.element(find.text(todayGreeting));
    expect(
      DefaultTextStyle.of(labelContext).style.color,
      const Color(0xFFDAD7CD),
    );
  });

  testWidgets('Earthbound stays the default on a dark platform', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await pumpKhushu(tester);
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).brightness, Brightness.light);
  });

  testWidgets('reduced motion disables theme and button transitions', (
    tester,
  ) async {
    await pumpKhushu(tester);
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeAnimationDuration, Duration.zero);
    final context = tester.element(find.text(todayGreeting));
    expect(
      Theme.of(context).filledButtonTheme.style!.animationDuration,
      Duration.zero,
    );
  });

  testWidgets('Get started opens setup step 1, and back returns to Today', (
    tester,
  ) async {
    await pumpKhushu(tester);
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text(citySearchHeadline), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    // Step 1 has a back arrow to the welcome (unlike 5f's wordmark).
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('Get started'), findsOneWidget);
  });

  testWidgets('preview switches both appearances and supports large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpKhushu(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Appearance specimen'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Appearance specimen'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Night'));
    await tester.pumpAndSettle();
    var context = tester.element(find.byType(Scaffold).last);
    expect(Theme.of(context).brightness, Brightness.dark);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Earthbound'));
    await tester.pumpAndSettle();
    context = tester.element(find.byType(Scaffold).last);
    expect(Theme.of(context).brightness, Brightness.light);
    await tester.scrollUntilVisible(find.text('Primary action'), 250);
    expect(find.text('Primary action'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
