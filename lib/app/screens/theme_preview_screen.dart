import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_elevation.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// A small design specimen, deliberately separate from product behaviour.
class ThemePreviewScreen extends StatelessWidget {
  const ThemePreviewScreen({super.key, required this.onThemeChanged});

  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    final night = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Appearance preview')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KhushuSpacing.pageInset),
          children: [
            SegmentedButton<ThemeMode>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: ThemeMode.light,
                  label: Text('Earthbound'),
                ),
                ButtonSegment(value: ThemeMode.dark, label: Text('Night')),
              ],
              selected: {night ? ThemeMode.dark : ThemeMode.light},
              onSelectionChanged: (selection) =>
                  onThemeChanged(selection.single),
            ),
            const SizedBox(height: KhushuSpacing.chapterGap),
            Text('Quiet in daily use.', style: type.displayWelcome),
            const SizedBox(height: KhushuSpacing.relatedGap),
            Text('A little space for what matters.', style: type.bodyLarge),
            const SizedBox(height: KhushuSpacing.sectionGap),
            Container(
              padding: const EdgeInsets.all(KhushuSpacing.xLarge),
              decoration: BoxDecoration(
                color: colors.focusSurface,
                borderRadius: KhushuRadii.focus,
                boxShadow: context.khushuElevation.focus,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'A MOMENT OF FOCUS',
                    style: type.eyebrow.copyWith(color: colors.accentOnFocus),
                  ),
                  const SizedBox(height: KhushuSpacing.medium),
                  Text(
                    'A pause with purpose.',
                    style: type.displayPrayer.copyWith(
                      color: colors.textOnFocus,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.relatedGap),
                  Text(
                    '12:46 · Thursday',
                    style: type.meta.copyWith(color: colors.textOnFocus),
                  ),
                ],
              ),
            ),
            const SizedBox(height: KhushuSpacing.xxLarge),
            Text('Type and rhythm', style: type.titleSection),
            const SizedBox(height: KhushuSpacing.relatedGap),
            Text(
              'Body copy stays clear and familiar. Space and fine dividers give the page its rhythm.',
              style: type.body,
            ),
            const SizedBox(height: KhushuSpacing.sectionGap),
            const Divider(),
            const SizedBox(height: KhushuSpacing.sectionGap),
            Container(
              padding: const EdgeInsets.all(KhushuSpacing.large),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: KhushuRadii.container,
              ),
              child: Text('A standard surface', style: type.body),
            ),
            const SizedBox(height: KhushuSpacing.sectionGap),
            FilledButton(onPressed: () {}, child: const Text('Primary action')),
            const SizedBox(height: KhushuSpacing.small),
            OutlinedButton(
              onPressed: () {},
              child: const Text('Secondary action'),
            ),
            const SizedBox(height: KhushuSpacing.small),
            const FilledButton(onPressed: null, child: Text('Disabled action')),
            const SizedBox(height: KhushuSpacing.chapterGap),
            Text('Reminder screen', style: type.titleSection),
            const SizedBox(height: KhushuSpacing.relatedGap),
            Container(
              padding: const EdgeInsets.all(KhushuSpacing.xLarge),
              decoration: BoxDecoration(
                color: colors.arrivalBackground,
                borderRadius: KhushuRadii.container,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Step away when you are ready.',
                    style: type.displayArrival.copyWith(
                      color: colors.arrivalText,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.relatedGap),
                  Text(
                    'A quiet reminder surface in both appearances.',
                    style: type.body.copyWith(color: colors.arrivalTextMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: KhushuSpacing.sectionGap),
          ],
        ),
      ),
    );
  }
}
