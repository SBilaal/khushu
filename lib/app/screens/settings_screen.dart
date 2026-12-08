import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_palette.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/widgets/widgets.dart';
import 'package:khushu/features/plan/presentation/plan_providers.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/schedule/presentation/calculation_settings_screen.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';

/// The Settings hub (mockup `1k`). In v1 it gathers the schedule entries and
/// appearance; privacy, backup and local-data deletion join it with the
/// tickets that build them.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, required this.onThemeChanged});

  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final today = ref.watch(todayScheduleProvider).value;
    final plan = today == null ? null : ref.watch(planStatusProvider).value;
    final night = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            KhushuSpacing.pageInset,
            KhushuSpacing.small,
            KhushuSpacing.pageInset,
            KhushuSpacing.chapterGap,
          ),
          children: [
            Semantics(
              header: true,
              child: Text(
                'Settings.',
                style: type.displayWelcome.copyWith(
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            const SizedBox(height: KhushuSpacing.xLarge),
            const KhushuEyebrow('Schedule'),
            const SizedBox(height: KhushuSpacing.xSmall),
            const Divider(),
            KhushuSettingsRow(
              label: 'Prayer location',
              value: today?.profile.location.label ?? 'Not set',
              onTap: () => Navigator.of(context).pushNamed('/choose-city'),
            ),
            if (today != null) ...[
              KhushuSettingsRow(
                label: 'Calculation',
                value:
                    '${today.profile.settings.method.shortLabel} · '
                    '${today.profile.settings.madhhab.shortLabel}',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => CalculationSettingsScreen(
                      location: today.profile.location,
                      timeZone: today.profile.timeZone,
                      initialSettings: today.profile.settings,
                    ),
                  ),
                ),
              ),
              KhushuSettingsRow(
                label: 'Action plan',
                value: switch (plan?.plan) {
                  null => 'Off',
                  final p => '${p.tier.label} · ${p.arming.label}',
                },
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        PlanScreen(today: today.schedule, current: plan?.plan),
                  ),
                ),
              ),
            ],
            const SizedBox(height: KhushuSpacing.sectionGap),
            const KhushuEyebrow('Appearance'),
            const SizedBox(height: KhushuSpacing.xSmall),
            const Divider(),
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: KhushuSpacing.medium,
              ),
              // Compact, as in mockup 1k: the track hugs its two choices.
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: KhushuSegmentedPicker<ThemeMode>(
                  label: 'Appearance',
                  value: night ? ThemeMode.dark : ThemeMode.light,
                  onChanged: onThemeChanged,
                  segments: const [
                    KhushuSegment(
                      value: ThemeMode.light,
                      label: 'Earthbound',
                      swatch: KhushuSwatch(
                        KhushuPalette.paper,
                        KhushuPalette.forest,
                      ),
                    ),
                    KhushuSegment(
                      value: ThemeMode.dark,
                      label: 'Night',
                      swatch: KhushuSwatch(
                        KhushuPalette.nightDeep,
                        KhushuPalette.sage,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const Divider(),
            KhushuSettingsRow(
              label: 'Appearance specimen',
              support: 'Type, surfaces and actions in the current appearance.',
              onTap: () => Navigator.of(context).pushNamed('/preview'),
            ),
          ],
        ),
      ),
    );
  }
}
