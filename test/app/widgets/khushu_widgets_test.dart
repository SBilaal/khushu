import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_theme.dart';
import 'package:khushu/app/widgets/widgets.dart';

/// Every primitive once, as a screen would compose them.
Widget specimen({
  ThemeData? theme,
  VoidCallback? onRow,
  VoidCallback? onSetting,
  VoidCallback? onAction,
  ValueChanged<String>? onPick,
  String picked = 'week',
}) => MaterialApp(
  theme: theme ?? KhushuTheme.earthboundTheme,
  home: Scaffold(
    // Not lazy: every primitive is built even when it is off-screen.
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(KhushuSpacing.regularInset),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const KhushuWordmark(variant: KhushuWordmarkVariant.dot),
          const KhushuWordmark(),
          const KhushuEyebrow('Next prayer'),
          KhushuNextPrayerCard(
            prayer: 'Dhuhr',
            time: '12:46',
            detail: 'Begins in 2 hours 17 minutes',
            onAction: onAction,
          ),
          KhushuSectionHeading(
            title: 'Today’s rhythm',
            actionLabel: 'Full schedule',
            onAction: onAction,
          ),
          KhushuPrayerRow(
            name: 'Fajr',
            time: '05:12',
            status: KhushuStatus.prayed,
            onTap: onRow,
          ),
          const KhushuPrayerRow(
            name: 'Dhuhr',
            time: '12:46',
            status: KhushuStatus.preparing,
          ),
          const KhushuPrayerRow(
            name: 'Asr',
            time: '15:31',
            status: KhushuStatus.unresolved,
          ),
          const KhushuPrayerRow(name: 'Isha', time: '20:03'),
          KhushuSettingsRow(
            label: 'Prayer location',
            support: 'Calculated on this phone.',
            value: 'Lagos',
            onTap: onSetting,
          ),
          KhushuSegmentedPicker<String>(
            label: 'Range',
            value: picked,
            onChanged: onPick,
            segments: const [
              KhushuSegment(value: 'week', label: 'Week'),
              KhushuSegment(value: 'month', label: 'Month'),
            ],
          ),
        ],
      ),
    ),
  ),
);

Color? textColour(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

void main() {
  for (final (name, theme, colors) in [
    ('Earthbound', KhushuTheme.earthboundTheme, KhushuColors.earthbound),
    ('Night', KhushuTheme.nightTheme, KhushuColors.night),
  ]) {
    testWidgets('$name renders every primitive with semantic roles', (
      tester,
    ) async {
      await tester.pumpWidget(specimen(theme: theme));
      expect(tester.takeException(), isNull);

      // Status is in words; prayed and preparing are emphasised, unresolved
      // and later stay neutral and readable, never an alarm colour.
      expect(textColour(tester, 'Prayed'), colors.textEmphasis);
      expect(textColour(tester, 'Preparing'), colors.textEmphasis);
      expect(textColour(tester, 'Unresolved'), colors.textSupport);
      expect(textColour(tester, 'Later'), colors.textSupport);
      expect(textColour(tester, '05:12'), colors.textSupport);
      expect(textColour(tester, 'Lagos'), colors.textSupport);

      final card = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(KhushuNextPrayerCard),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((card.decoration! as BoxDecoration).color, colors.focusSurface);
    });
  }

  testWidgets('a section heading keeps its link at the trailing edge', (
    tester,
  ) async {
    await tester.pumpWidget(specimen(onAction: () {}));

    final heading = tester.getRect(find.byType(KhushuSectionHeading));
    final link = tester.getRect(
      find.widgetWithText(TextButton, 'Full schedule'),
    );
    expect(link.right, moreOrLessEquals(heading.right));
  });

  testWidgets('status is announced in text and marks stay decorative', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(specimen(onRow: () {}));

    expect(
      tester.getSemantics(find.byType(KhushuPrayerRow).first),
      matchesSemantics(
        label: 'Fajr, 05:12, Prayed',
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(find.byType(KhushuPrayerRow).at(2)),
      matchesSemantics(label: 'Asr, 15:31, Unresolved'),
    );
    // Eyebrows display uppercase but read in sentence case.
    expect(find.bySemanticsLabel('Next prayer'), findsWidgets);
    expect(find.text('NEXT PRAYER'), findsWidgets);
    expect(find.bySemanticsLabel("khushu'"), findsNWidgets(2));
    semantics.dispose();
  });

  testWidgets('interactive primitives meet the 48 px touch target', (
    tester,
  ) async {
    await tester.pumpWidget(
      specimen(onRow: () {}, onSetting: () {}, onAction: () {}, onPick: (_) {}),
    );
    final targets = {
      'prayer row': find.byType(KhushuPrayerRow).first,
      'settings row': find.byType(KhushuSettingsRow),
      'section action': find.widgetWithText(TextButton, 'Full schedule'),
      'card action': find.ancestor(
        of: find.textContaining('View plan'),
        matching: find.byType(TextButton),
      ),
      'segmented picker': find.byType(KhushuSegmentedPicker<String>),
    };
    for (final MapEntry(:key, :value) in targets.entries) {
      final size = tester.getSize(value);
      expect(
        size.height,
        greaterThanOrEqualTo(KhushuSpacing.touchMin),
        reason: key,
      );
    }
  });

  testWidgets('rows, links and picker report taps', (tester) async {
    final taps = <String>[];
    String? picked;
    await tester.pumpWidget(
      specimen(
        onRow: () => taps.add('row'),
        onSetting: () => taps.add('setting'),
        onAction: () => taps.add('action'),
        onPick: (value) => picked = value,
      ),
    );
    await tester.tap(find.text('Fajr'));
    await tester.tap(find.text('Prayer location'));
    await tester.tap(find.text('Full schedule'));
    await tester.tap(find.text('Month'));
    expect(taps, ['row', 'setting', 'action']);
    expect(picked, 'month');
  });

  testWidgets('segmented picker exposes the selected segment', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(specimen(onPick: (_) {}));
    expect(
      tester.getSemantics(find.text('Week')),
      isSemantics(
        label: 'Week',
        isButton: true,
        isSelected: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    expect(
      tester.getSemantics(find.text('Month')),
      isSemantics(label: 'Month', isSelected: false),
    );
    semantics.dispose();
  });

  testWidgets('primitives reflow at twice the text size on a small phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final theme in [KhushuTheme.earthboundTheme, KhushuTheme.nightTheme]) {
      await tester.pumpWidget(
        specimen(theme: theme, onAction: () {}, onPick: (_) {}),
      );
      await tester.scrollUntilVisible(find.text('Month'), 200);
      expect(tester.takeException(), isNull);
    }
  });
}
