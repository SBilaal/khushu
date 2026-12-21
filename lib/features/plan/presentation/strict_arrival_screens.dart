import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../../schedule/presentation/schedule_providers.dart';
import '../../schedule/presentation/time_format.dart';
import '../application/prayer_action_plan_coordinator.dart';
import '../domain/occurrence.dart';
import '../domain/plan_ports.dart';
import '../domain/prayer_action_plan.dart';
import 'plan_providers.dart';
import 'plan_widgets.dart';
import 'rule_format.dart';

/// Arms Strict with the plan being edited. Throws [StrictNotReady] when a
/// requirement is off, with nothing saved.
typedef ArmStrict = Future<void> Function();

const _androidOnly = 'Android only';

/// `3d`: what Strict will and will not do, before anything is asked for.
/// Pops with [InterventionTier.focused] when the user keeps Focused.
class StrictIntroScreen extends StatelessWidget {
  const StrictIntroScreen({super.key, required this.arm});

  final ArmStrict arm;

  static const will = [
    'Lock the screen once, at your action time.',
    'Show a reminder alongside the lock.',
  ];
  static const willNot = [
    'Block apps or keep you inside Khushu\'.',
    'Know or bypass your device credential.',
    'Weaken itself quietly if a permission is removed.',
  ];

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return _StrictPage(
      step: 1,
      body: [
        const KhushuEyebrow('Strict mode'),
        const SizedBox(height: KhushuSpacing.small),
        const _Headline('A lock you', 'choose.'),
        const SizedBox(height: KhushuSpacing.large),
        Text(
          'At your action time, the screen locks once. You unlock it as '
          'you always do.',
          style: type.body.copyWith(color: colors.textSupport),
        ),
        const SizedBox(height: KhushuSpacing.xLarge),
        const KhushuEyebrow('It will'),
        const SizedBox(height: KhushuSpacing.small),
        const Divider(height: 1),
        for (final line in will) _ListLine(line, icon: Icons.check),
        const SizedBox(height: KhushuSpacing.large),
        const KhushuEyebrow('It will not'),
        const SizedBox(height: KhushuSpacing.small),
        const Divider(height: 1),
        for (final line in willNot) _ListLine(line, icon: Icons.remove),
      ],
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => StrictRequirementsScreen(arm: arm),
            ),
          ),
          child: const Text('Continue'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(InterventionTier.focused),
          child: const Text('Keep Focused instead'),
        ),
      ],
    );
  }
}

/// `3e`: the three requirements, each read live and granted in place. Arm
/// stays disabled until all three are on.
class StrictRequirementsScreen extends ConsumerStatefulWidget {
  const StrictRequirementsScreen({super.key, required this.arm});

  final ArmStrict arm;

  @override
  ConsumerState<StrictRequirementsScreen> createState() =>
      _StrictRequirementsScreenState();
}

class _StrictRequirementsScreenState
    extends ConsumerState<StrictRequirementsScreen> {
  var _arming = false;
  String? _error;

  Future<void> _arm() async {
    setState(() {
      _arming = true;
      _error = null;
    });
    try {
      await widget.arm();
    } on StrictNotReady {
      // Something was turned off between reading and arming.
      if (mounted) {
        ref.invalidate(planStatusProvider);
        setState(() {
          _arming = false;
          _error = 'A requirement was turned off, so Strict mode stayed off.';
        });
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _arming = false;
          _error = 'Strict mode couldn\'t be turned on. Please try again.';
        });
      }
      return;
    }
    invalidatePlanAndHistory(ref);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const StrictArmedScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final status = ref.watch(planStatusProvider).value;
    final missing = status?.strictMissing;
    final left = missing?.length;
    return _StrictPage(
      step: 2,
      body: [
        const KhushuEyebrow('Requirements'),
        const SizedBox(height: KhushuSpacing.small),
        const _Headline('Three things\nAndroid', 'needs.'),
        const SizedBox(height: KhushuSpacing.large),
        Text(
          'If any of these is turned off later, Strict mode turns off '
          'straight away and tells you why.',
          style: type.body.copyWith(color: colors.textSupport),
        ),
        const SizedBox(height: KhushuSpacing.xLarge),
        StrictRequirementList(missing: missing, grantable: true),
        const SizedBox(height: KhushuSpacing.large),
        Text(
          'Device Admin is used only to lock the screen. Khushu\' never '
          'sees your PIN, pattern or fingerprint.',
          style: type.label.copyWith(
            fontWeight: FontWeight.w400,
            color: colors.textSupport,
          ),
        ),
        // Not a requirement: the lock works without it, but Arrival then
        // comes as a notification rather than over the lock screen.
        if (status != null) ...[
          const SizedBox(height: KhushuSpacing.large),
          FocusedCapabilityNote(status: status),
        ],
        if (_error != null) ...[
          const SizedBox(height: KhushuSpacing.relatedGap),
          Text(
            _error!,
            style: type.body.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
      actions: [
        Text(
          switch (left) {
            null => ' ',
            0 => 'Ready to turn on',
            1 => '1 requirement left',
            _ => '$left requirements left',
          }.toUpperCase(),
          key: const Key('strict-requirements-left'),
          textAlign: TextAlign.center,
          style: type.eyebrow.copyWith(color: colors.textSupport),
        ),
        const SizedBox(height: KhushuSpacing.small),
        FilledButton(
          onPressed: left == 0 && !_arming ? _arm : null,
          child: const Text('Turn on Strict mode'),
        ),
      ],
    );
  }
}

/// `3f`: Strict is armed; when the next lock is, and the plan it belongs to.
class StrictArmedScreen extends ConsumerWidget {
  const StrictArmedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final status = ref.watch(planStatusProvider).value;
    final plan = status?.plan;
    final next = status?.upcoming
        .where((r) => r.delivery.trigger == DeliveryTrigger.arrival)
        .firstOrNull;
    final nextAt = next == null ? null : _wallClock(ref, next);
    void done() => Navigator.of(context).popUntil((r) => r.isFirst);
    return _StrictPage(
      step: 3,
      showBack: false,
      body: [
        const KhushuEyebrow('Strict mode'),
        const SizedBox(height: KhushuSpacing.small),
        const _Headline('Strict mode\nis', 'on.'),
        const SizedBox(height: KhushuSpacing.xLarge),
        if (next != null)
          _FocusCard(
            key: const Key('strict-next-lock'),
            eyebrow: 'Next lock',
            title: nextAt!,
            titleStyle: type.displayPrayer,
            body:
                '${next.occurrence.prayer.label} · '
                '${captionPrayerRule(plan!.rules[next.occurrence.prayer]!).replaceFirst('+', '')}',
          ),
        if (plan != null) ...[
          const SizedBox(height: KhushuSpacing.xLarge),
          const KhushuEyebrow('Plan'),
          const SizedBox(height: KhushuSpacing.small),
          const Divider(height: 1),
          KhushuSettingsRow(label: 'How often', value: plan.arming.label),
          KhushuSettingsRow(
            label: 'Prayers',
            value: [
              for (final p in Prayer.values)
                if (plan.rules.containsKey(p)) p.label,
            ].join(', '),
          ),
          KhushuSettingsRow(
            label: 'Requirements',
            value: status!.strictMissing.isEmpty ? 'All allowed' : 'Missing',
          ),
        ],
        const SizedBox(height: KhushuSpacing.large),
        Text(
          'A reminder arrives with the lock, so there is always a visible '
          'way to respond. If the phone is off at '
          '${nextAt ?? 'the action time'}, no lock happens.',
          style: type.label.copyWith(
            fontWeight: FontWeight.w400,
            color: colors.textSupport,
          ),
        ),
      ],
      actions: [
        FilledButton(onPressed: done, child: const Text('Done')),
        TextButton(
          key: const Key('strict-disarm'),
          onPressed: () async {
            await ref
                .read(planCoordinatorProvider)
                .changeTier(InterventionTier.focused);
            invalidatePlanAndHistory(ref);
            done();
          },
          child: const Text('Turn off'),
        ),
      ],
    );
  }
}

/// `1j`: Strict was disarmed. Says what disarmed it, shows each requirement
/// as it is now, and arms again only when the user taps Arm.
class StrictRepairScreen extends ConsumerStatefulWidget {
  const StrictRepairScreen({super.key});

  @override
  ConsumerState<StrictRepairScreen> createState() => _StrictRepairScreenState();
}

class _StrictRepairScreenState extends ConsumerState<StrictRepairScreen> {
  var _busy = false;
  String? _error;

  Future<void> _changeTier(InterventionTier tier) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(planCoordinatorProvider).changeTier(tier);
    } on StrictNotReady {
      if (mounted) {
        ref.invalidate(planStatusProvider);
        setState(() {
          _busy = false;
          _error = 'A requirement was turned off, so Strict mode stayed off.';
        });
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Your plan could not be saved. Please try again.';
        });
      }
      return;
    }
    invalidatePlanAndHistory(ref);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final status = ref.watch(planStatusProvider).value;
    final disarm = status?.plan?.strictDisarm;
    final missing = status?.strictMissing;
    final cause = disarm == null ? null : StrictDisarmCause.of(disarm);
    // The first requirement still off, so the card offers what fixes it.
    final fix = missing == null || missing.isEmpty
        ? null
        : StrictRequirement.values.firstWhere(missing.contains);
    return _StrictPage(
      body: [
        const KhushuEyebrow('Strict mode'),
        const SizedBox(height: KhushuSpacing.small),
        const _Headline('Strict mode\nis', 'off.'),
        const SizedBox(height: KhushuSpacing.xLarge),
        if (cause != null)
          _FocusCard(
            key: const Key('strict-disarm-cause'),
            eyebrow: fix == null ? 'Ready to turn on again' : 'Needs repair',
            title: cause.title,
            titleStyle: type.titleSection,
            body: '${cause.detail} Your reminders still arrive.',
            action: fix == null
                ? null
                : (
                    label: _requirementAction(fix),
                    onPressed: () => grantStrictRequirement(ref, fix),
                  ),
          ),
        const SizedBox(height: KhushuSpacing.xLarge),
        const KhushuEyebrow('Requirements'),
        const SizedBox(height: KhushuSpacing.small),
        StrictRequirementList(missing: missing, grantable: false),
        const SizedBox(height: KhushuSpacing.large),
        Text(
          'After the lock, your own device credential unlocks the phone as '
          'usual. Khushu\' never sees it.',
          style: type.label.copyWith(
            fontWeight: FontWeight.w400,
            color: colors.textSupport,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: KhushuSpacing.relatedGap),
          Text(
            _error!,
            style: type.body.copyWith(
              color: Theme.of(context).colorScheme.error,
            ),
          ),
        ],
      ],
      actions: [
        FilledButton(
          onPressed: missing != null && missing.isEmpty && !_busy
              ? () => _changeTier(InterventionTier.strict)
              : null,
          child: const Text('Turn on Strict mode'),
        ),
        TextButton(
          onPressed: _busy ? null : () => _changeTier(InterventionTier.focused),
          child: const Text('Keep Focused instead'),
        ),
      ],
    );
  }

  static String _requirementAction(StrictRequirement r) => switch (r) {
    StrictRequirement.notifications => 'Turn on notifications',
    StrictRequirement.exactAlarms => 'Open alarm settings',
    StrictRequirement.deviceAdmin => 'Enable Device Admin',
  };
}

/// What disarmed Strict, in words: the record kept when it happened, which
/// stays true even after the cause is fixed.
@immutable
class StrictDisarmCause {
  const StrictDisarmCause(this.title, this.detail);

  factory StrictDisarmCause.of(StrictDisarm disarm) {
    if (disarm.missing.isNotEmpty) {
      return switch (StrictRequirement.values.firstWhere(
        disarm.missing.contains,
      )) {
        StrictRequirement.notifications => const StrictDisarmCause(
          'Notifications were turned off.',
          'Without them, there is no visible way to respond at the lock, so '
              'it will not happen.',
        ),
        StrictRequirement.exactAlarms => const StrictDisarmCause(
          'Exact alarm access was turned off.',
          'Without it, the lock cannot happen at the chosen minute, so it '
              'will not happen at all.',
        ),
        StrictRequirement.deviceAdmin => const StrictDisarmCause(
          'Device Admin was turned off.',
          'Without it, Khushu\' cannot lock the screen, so the lock will not '
              'happen.',
        ),
      };
    }
    return switch (disarm.lockFailure) {
      'late' => const StrictDisarmCause(
        'A lock came too late.',
        'The phone held the lock past its minute, so it did not lock while '
            'you might be using it.',
      ),
      'notPermitted' => const StrictDisarmCause(
        'The phone refused a lock.',
        'Android did not let Khushu\' lock the screen.',
      ),
      'deviceAdminOff' => const StrictDisarmCause(
        'Device Admin was off at the lock.',
        'Without it, Khushu\' cannot lock the screen.',
      ),
      'notificationsOff' => const StrictDisarmCause(
        'Notifications were off at the lock.',
        'Without them, there was no visible way to respond, so it did not '
            'lock.',
      ),
      _ => const StrictDisarmCause(
        'A lock did not happen.',
        'The phone could not make the lock.',
      ),
    };
  }

  final String title;
  final String detail;
}

/// Asks for one Strict requirement: the permission prompt or the system
/// screen that grants it. The status is read again afterwards, and again
/// when the user comes back to Khushu'.
Future<void> grantStrictRequirement(
  WidgetRef ref,
  StrictRequirement requirement,
) async {
  final reminders = ref.read(reminderSchedulerProvider);
  switch (requirement) {
    case StrictRequirement.notifications:
      if (!await reminders.requestPermission()) {
        await reminders.openNotificationSettings();
      }
    case StrictRequirement.exactAlarms:
      await reminders.openExactTimingSettings();
    case StrictRequirement.deviceAdmin:
      await ref.read(strictLockProvider).requestDeviceAdmin();
  }
  ref.invalidate(planStatusProvider);
}

/// The three Strict requirements with their live state. With [grantable],
/// each one that is off has its own button (`3e`); otherwise each shows
/// only On or Off (`1j`). [missing] is null while loading.
class StrictRequirementList extends ConsumerWidget {
  const StrictRequirementList({
    super.key,
    required this.missing,
    required this.grantable,
  });

  final Set<StrictRequirement>? missing;
  final bool grantable;

  static const _labels = {
    StrictRequirement.notifications: (
      'Notifications',
      'A visible way to respond at the lock.',
      'Allow',
    ),
    StrictRequirement.exactAlarms: (
      'Exact alarms',
      'So the lock happens at the chosen minute.',
      'Allow',
    ),
    StrictRequirement.deviceAdmin: (
      'Device Admin',
      'Lets Khushu\' lock the screen, nothing more.',
      'Enable',
    ),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 1),
        for (final r in StrictRequirement.values)
          Builder(
            builder: (context) {
              final (label, support, cta) = _labels[r]!;
              final on = missing != null && !missing!.contains(r);
              final Widget trailing = switch (missing) {
                null => const SizedBox.shrink(),
                _ when on || !grantable => Text(
                  on ? (grantable ? 'Allowed' : 'On') : 'Off',
                  style: type.meta.copyWith(color: colors.textSupport),
                ),
                _ => OutlinedButton(
                  onPressed: () => grantStrictRequirement(ref, r),
                  child: Text(cta),
                ),
              };
              // At large text the state or button sits under the words, so
              // they keep the row's width.
              final stacked = MediaQuery.textScalerOf(context).scale(10) > 13;
              return Container(
                key: Key('strict-requirement-${r.name}'),
                constraints: const BoxConstraints(minHeight: 72),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: colors.divider)),
                ),
                child: Row(
                  children: [
                    KhushuStatusMark(
                      status: on
                          ? KhushuStatus.prayed
                          : KhushuStatus.unresolved,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            label,
                            style: type.body.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            support,
                            style: type.label.copyWith(
                              fontWeight: FontWeight.w400,
                              color: colors.textSupport,
                            ),
                          ),
                          if (stacked) ...[
                            const SizedBox(height: KhushuSpacing.small),
                            trailing,
                          ],
                        ],
                      ),
                    ),
                    if (!stacked) ...[
                      const SizedBox(width: KhushuSpacing.medium),
                      trailing,
                    ],
                  ],
                ),
              );
            },
          ),
      ],
    );
  }
}

String _wallClock(WidgetRef ref, UpcomingReminder reminder) => formatClock(
  ref
      .read(zoneConverterProvider)
      .wallClock(reminder.occurrence.occurrence.timeZone, reminder.delivery.at),
);

/// The shared layout of the Strict pages: the setup frame with the Android
/// note, scrolling content and actions pinned at the bottom.
class _StrictPage extends StatelessWidget {
  const _StrictPage({
    required this.body,
    required this.actions,
    this.step,
    this.showBack = true,
  });

  final List<Widget> body;
  final List<Widget> actions;
  final int? step;
  final bool showBack;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: KhushuSetupFrame(
      step: step,
      note: _androidOnly,
      showBack: showBack,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.symmetric(horizontal: context.pageInset),
              children: [
                SizedBox(height: khushuSetupTopSpace(context)),
                ...body,
                const SizedBox(height: KhushuSpacing.large),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              context.pageInset,
              KhushuSpacing.medium,
              context.pageInset,
              KhushuSpacing.medium,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: actions,
            ),
          ),
        ],
      ),
    ),
  );
}

/// A display headline whose last word carries the emphasis colour.
class _Headline extends StatelessWidget {
  const _Headline(this.lead, this.emphasis);

  final String lead;
  final String emphasis;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text.rich(
      TextSpan(
        text: '$lead ',
        children: [
          TextSpan(
            text: emphasis,
            style: TextStyle(color: context.khushuColors.textEmphasis),
          ),
        ],
      ),
      style: context.khushuType.displayWelcome,
    ),
  );
}

class _ListLine extends StatelessWidget {
  const _ListLine(this.text, {required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final will = icon == Icons.check;
    return Container(
      constraints: const BoxConstraints(minHeight: KhushuSpacing.touchMin),
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.divider)),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Icon(
              icon,
              size: 17,
              color: will ? colors.textEmphasis : colors.textSupport,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              text,
              style: type.body.copyWith(
                color: will ? colors.textPrimary : colors.textSupport,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The deep focus card used for the next lock (`3f`) and the repair (`1j`).
class _FocusCard extends StatelessWidget {
  const _FocusCard({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.titleStyle,
    required this.body,
    this.action,
  });

  final String eyebrow;
  final String title;
  final TextStyle titleStyle;
  final String body;
  final ({String label, VoidCallback onPressed})? action;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Container(
      padding: EdgeInsets.all(context.pageInset),
      decoration: BoxDecoration(
        color: colors.focusSurface,
        borderRadius: KhushuRadii.focus,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KhushuEyebrow(eyebrow, tone: KhushuEyebrowTone.focus),
          const SizedBox(height: 10),
          Text(title, style: titleStyle.copyWith(color: colors.textOnFocus)),
          const SizedBox(height: KhushuSpacing.small),
          Text(body, style: type.body.copyWith(color: colors.textOnFocusMuted)),
          if (action case (:final label, :final onPressed)) ...[
            const SizedBox(height: KhushuSpacing.large),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.arrivalAction,
                foregroundColor: colors.arrivalActionText,
              ),
              onPressed: onPressed,
              child: Text(label),
            ),
          ],
        ],
      ),
    );
  }
}
