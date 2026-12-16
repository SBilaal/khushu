import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/features/onboarding/onboarding_repository.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_palette.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/widgets/widgets.dart';
import 'package:khushu/features/plan/application/prayer_action_plan_coordinator.dart';
import 'package:khushu/features/plan/domain/notification_wording.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/plan/presentation/plan_providers.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/plan/presentation/plan_widgets.dart';
import 'package:khushu/features/schedule/presentation/calculation_settings_screen.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';

/// The Settings hub (mockup `1k`): the schedule entries, privacy (lock-screen
/// wording) and appearance. Backup and local-data deletion join it with the
/// tickets that build them.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key, required this.onThemeChanged});

  final ValueChanged<ThemeMode> onThemeChanged;

  /// Saves the wording, then rebuilds reminders so the ones already
  /// scheduled use it too.
  Future<void> _setWording(
    BuildContext context,
    WidgetRef ref,
    NotificationWording wording,
  ) async {
    try {
      await ref.read(notificationWordingRepositoryProvider).save(wording);
    } on Object {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('That change could not be saved.')),
        );
      }
      return;
    } finally {
      ref.invalidate(notificationWordingProvider);
    }
    ref.invalidate(planStatusProvider);
  }

  /// Turns Device Admin off. While Strict is armed it asks first, because
  /// Strict then disarms.
  Future<void> _turnOffDeviceAdmin(
    BuildContext context,
    WidgetRef ref,
    PlanStatus status,
  ) async {
    if (status.strictArmed) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Turn off Device Admin?'),
          content: const Text(
            'Strict Arrival will disarm. Your reminders still arrive, as '
            'Focused.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Turn off'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await ref.read(strictLockProvider).removeDeviceAdmin();
    ref.invalidate(planStatusProvider);
  }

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
              // What this phone does to reminders, and how to change it.
              if (plan case PlanStatus(plan: _?, :final backgroundLimits))
                BackgroundLimitNote(limits: backgroundLimits),
              // What Focused or Strict can do on this phone, and how to
              // change it.
              if (plan case PlanStatus(
                plan: PrayerActionPlan(
                  tier: InterventionTier.focused || InterventionTier.strict,
                ),
              ))
                FocusedCapabilityNote(status: plan),
              // Only while it is on: an active Device Admin also blocks
              // uninstalling Khushu', so turning it off is always here.
              if (plan case PlanStatus(deviceAdminActive: true))
                KhushuSettingsRow(
                  key: const Key('device-admin-row'),
                  label: 'Device Admin',
                  support: 'Lets Khushu\' lock the screen for Strict Arrival.',
                  value: 'On',
                  trailing: TextButton(
                    onPressed: () => _turnOffDeviceAdmin(context, ref, plan),
                    child: const Text('Turn off'),
                  ),
                ),
            ],
            const SizedBox(height: KhushuSpacing.sectionGap),
            const KhushuEyebrow('Privacy'),
            const SizedBox(height: KhushuSpacing.xSmall),
            const Divider(),
            // The picker sits under its label, as Appearance does, so large
            // text never squeezes it.
            Padding(
              padding: const EdgeInsets.symmetric(
                vertical: KhushuSpacing.medium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Lock-screen wording', style: type.label),
                  Text(
                    'Discreet hides prayer and status.',
                    style: type.body.copyWith(
                      color: context.khushuColors.textSupport,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.small),
                  KhushuSegmentedPicker<NotificationWording>(
                    label: 'Lock-screen wording',
                    value:
                        ref.watch(notificationWordingProvider).value ??
                        NotificationWording.detailed,
                    onChanged: (wording) => _setWording(context, ref, wording),
                    segments: [
                      for (final w in NotificationWording.values)
                        KhushuSegment(value: w, label: w.label),
                    ],
                  ),
                ],
              ),
            ),
            const Divider(),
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
            // The tour points at Today's plan controls, so it needs a plan.
            if (plan?.plan != null)
              KhushuSettingsRow(
                key: const Key('replay-tour'),
                label: 'Show the tour again',
                support: 'A few tips on Today about how Khushu\' works.',
                onTap: () async {
                  await ref
                      .read(onboardingRepositoryProvider)
                      .setTourSeen(false);
                  ref.invalidate(onboardingProvider);
                  if (context.mounted) {
                    Navigator.of(context).popUntil((r) => r.isFirst);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }
}
