import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:khushu/app/app.dart';

void main() {
  testWidgets('launches the branded Today shell', (WidgetTester tester) async {
    await tester.pumpWidget(const KhushuApp());

    expect(find.text('khushu\''), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('Today inherits the Earthbound paper background', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KhushuApp());
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFFDAD7CD));
  });

  testWidgets('Today text inherits the Earthbound primary text colour', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const KhushuApp());

    final context = tester.element(find.text('Today'));
    expect(DefaultTextStyle.of(context).style.color, const Color(0xFF344E41));
  });
  testWidgets('Night renders the same shell with paper text', (tester) async {
    await tester.pumpWidget(const KhushuApp(themeMode: ThemeMode.dark));
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).scaffoldBackgroundColor, const Color(0xFF1F342D));
    final labelContext = tester.element(find.text('Today'));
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
    await tester.pumpWidget(const KhushuApp());
    final context = tester.element(find.byType(Scaffold));
    expect(Theme.of(context).brightness, Brightness.light);
  });

  testWidgets('reduced motion disables theme and button transitions', (
    tester,
  ) async {
    await tester.pumpWidget(const KhushuApp());
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await tester.pump();
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeAnimationDuration, Duration.zero);
    final context = tester.element(find.text('Today'));
    expect(
      Theme.of(context).filledButtonTheme.style!.animationDuration,
      Duration.zero,
    );
  });

  testWidgets('Today and onboarding are navigable placeholders', (
    tester,
  ) async {
    await tester.pumpWidget(const KhushuApp());
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('Onboarding'), findsOneWidget);
    await tester.tap(find.text('View Today'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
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
    await tester.pumpWidget(const KhushuApp());
    await tester.tap(find.byTooltip('Appearance preview'));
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
