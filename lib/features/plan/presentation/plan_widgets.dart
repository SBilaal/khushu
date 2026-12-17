import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../application/prayer_action_plan_coordinator.dart';
import '../domain/notification_wording.dart';
import '../domain/plan_ports.dart';
import 'plan_providers.dart';

/// A large serif value with − and + either side and a mono caption under
/// it, as in `1i` and `6e`. Null callbacks disable a button at its limit.
class BigValueStepper extends StatelessWidget {
  const BigValueStepper({
    super.key,
    required this.value,
    required this.caption,
    required this.decreaseTooltip,
    required this.increaseTooltip,
    required this.onDecrease,
    required this.onIncrease,
    this.onTapValue,
    this.valueKey,
  });

  final String value;
  final String caption;
  final String decreaseTooltip;
  final String increaseTooltip;
  final VoidCallback? onDecrease;
  final VoidCallback? onIncrease;

  /// Opens a precise picker when the value itself is tapped.
  final VoidCallback? onTapValue;
  final Key? valueKey;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final big = type.displayArrivalLarge.copyWith(
      fontSize: 72,
      height: 1,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.04 * 72,
      color: colors.textPrimary,
    );
    Widget shown = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(value, key: valueKey, style: big, maxLines: 1),
    );
    if (onTapValue != null) {
      shown = Semantics(
        button: true,
        child: InkWell(
          borderRadius: KhushuRadii.focus,
          onTap: onTapValue,
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: KhushuSpacing.small,
            ),
            child: shown,
          ),
        ),
      );
    }
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: decreaseTooltip,
              icon: const Icon(Icons.remove),
              onPressed: onDecrease,
            ),
            Expanded(child: Center(child: shown)),
            IconButton(
              tooltip: increaseTooltip,
              icon: const Icon(Icons.add),
              onPressed: onIncrease,
            ),
          ],
        ),
        const SizedBox(height: KhushuSpacing.small),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: type.meta.copyWith(color: colors.textSupport),
        ),
      ],
    );
  }
}

/// One line of a [FactsCard].
typedef Fact = ({String label, String value, bool emphasis});

/// A soft card of label/value lines separated by hairlines, such as the
/// calculated start, your action time and the tracked window.
class FactsCard extends StatelessWidget {
  const FactsCard({super.key, required this.facts});

  final List<Fact> facts;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: KhushuSpacing.large),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: KhushuRadii.focus,
      ),
      child: Column(
        children: [
          for (final (i, fact) in facts.indexed)
            MergeSemantics(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: KhushuSpacing.medium + 2,
                ),
                decoration: BoxDecoration(
                  border: i == 0
                      ? null
                      : Border(top: BorderSide(color: colors.divider)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        fact.label,
                        style: type.body.copyWith(
                          fontWeight: fact.emphasis
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    const SizedBox(width: KhushuSpacing.medium),
                    Flexible(
                      child: Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: Text(
                          fact.value,
                          textAlign: TextAlign.end,
                          style: type.meta.copyWith(
                            fontSize: 15,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The first maker restriction on this phone that can hold or drop
/// reminders, with the setting that lifts it (ticket 05.5). Once it is
/// lifted, returning to the app shows the next one, if any.
class BackgroundLimitNote extends ConsumerWidget {
  const BackgroundLimitNote({super.key, required this.limits});

  final Set<BackgroundLimit> limits;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final limit = BackgroundLimit.values.where(limits.contains).firstOrNull;
    if (limit == null) return const SizedBox.shrink();
    final (text, label) = switch (limit) {
      BackgroundLimit.batterySaver => (
        'Battery saver can hold reminders until the screen turns on.',
        'Set battery to No restrictions',
      ),
      BackgroundLimit.autostartOff => (
        'Autostart is off, so reminders can be missed once Khushu\' is '
            'closed.',
        'Allow Autostart',
      ),
    };
    return KhushuCapabilityNote(
      key: Key('background-limit-${limit.name}'),
      text: text,
      action: (
        label: label,
        onPressed: () =>
            ref.read(reminderSchedulerProvider).openBackgroundSettings(limit),
      ),
    );
  }
}

/// What a Focused or Strict Arrival will actually do on this Android
/// phone, read live, with the way to change it: nothing when it can take
/// over the screen. On Xiaomi it names Xiaomi's own switches, since those
/// block the takeover even when Android allows it. iPhone never takes
/// over, which the plan's tier copy already says.
class FocusedCapabilityNote extends ConsumerWidget {
  const FocusedCapabilityNote({super.key, required this.status});

  final PlanStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (defaultTargetPlatform != TargetPlatform.android) {
      return const SizedBox.shrink();
    }
    return switch (status) {
      PlanStatus(wording: NotificationWording.discreet) =>
        const KhushuCapabilityNote(
          key: Key('focused-discreet'),
          text:
              'Discreet wording is on, so reminders come as a high-priority '
              'notification, not full screen.',
        ),
      PlanStatus(fullScreenAllowed: false, fullScreenBlockedByMaker: true) =>
        KhushuCapabilityNote(
          key: const Key('full-screen-off-maker'),
          text:
              'Show on lock screen or Open new windows while running in the '
              'background is off, so reminders come as a notification instead '
              'of over the lock screen.',
          action: (
            label: 'Turn both on',
            onPressed: () =>
                ref.read(reminderSchedulerProvider).openFullScreenSettings(),
          ),
        ),
      PlanStatus(fullScreenAllowed: false) => KhushuCapabilityNote(
        key: const Key('full-screen-off'),
        text:
            'Full-screen access is off, so reminders come as a high-priority '
            'notification.',
        action: (
          label: 'Allow full screen',
          onPressed: () =>
              ref.read(reminderSchedulerProvider).openFullScreenSettings(),
        ),
      ),
      _ => const SizedBox.shrink(),
    };
  }
}
