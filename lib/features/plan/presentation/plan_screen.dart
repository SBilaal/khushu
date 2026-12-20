import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../../schedule/domain/daily_schedule.dart';
import '../../schedule/presentation/schedule_providers.dart';
import '../../schedule/presentation/time_format.dart';
import '../domain/plan_ports.dart';
import '../domain/prayer_action_plan.dart';
import 'completion_delay_screen.dart';
import 'plan_providers.dart';
import 'plan_summary.dart';
import 'plan_widgets.dart';
import 'prayer_time_screen.dart';
import 'rule_format.dart';
import 'strict_arrival_screens.dart';

const planHeadline = 'Plan when to act.';

/// Choose prayers, an action time for each, how long the plan lasts and
/// how the reminder is presented (`1h`), with a plain summary of the result.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({
    super.key,
    required this.today,
    this.current,
    this.onboarding = false,
  });

  /// Today's calculated times, used for action times and examples.
  final DailySchedule today;

  /// The armed plan being edited, if any.
  final PrayerActionPlan? current;

  /// Step 3 of first setup.
  final bool onboarding;

  @override
  ConsumerState<PlanScreen> createState() => _PlanScreenState();
}

class _PlanScreenState extends ConsumerState<PlanScreen> {
  late final Map<Prayer, PrayerCustomRule> _rules = {
    for (final prayer in Prayer.values)
      prayer: widget.current?.rules[prayer] ?? const OffsetRule(0),
  };
  late final Set<Prayer> _selected = {...?widget.current?.selected};
  late var _arming = widget.current?.arming ?? ArmingPeriod.recurring;
  late var _tier = widget.current?.tier ?? InterventionTier.gentle;
  late var _delay =
      widget.current?.completionDelayMinutes ??
      PrayerActionPlan.defaultCompletionDelayMinutes;
  var _saving = false;
  String? _error;

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Your plan could not be saved. Please try again.';
        });
      }
      return;
    }
    ref.invalidate(planStatusProvider);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _arm(InterventionTier tier) => ref
      .read(planCoordinatorProvider)
      .arm(
        rules: {for (final p in _selected) p: _rules[p]!},
        arming: _arming,
        completionDelayMinutes: _delay,
        tier: tier,
      );

  Future<void> _save() async {
    if (_tier != InterventionTier.strict) return _run(() => _arm(_tier));
    final current = widget.current;
    final alreadyArmed =
        current?.tier == InterventionTier.strict &&
        current?.strictDisarm == null;
    if (alreadyArmed) {
      // A change to an armed Strict plan saves at once, unless a
      // requirement has gone; then the requirements are shown.
      try {
        await _arm(InterventionTier.strict);
      } on StrictNotReady {
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => StrictRequirementsScreen(
              arm: () => _arm(InterventionTier.strict),
            ),
          ),
        );
        return;
      } catch (_) {
        if (mounted) {
          setState(
            () => _error = 'Your plan could not be saved. Please try again.',
          );
        }
        return;
      }
      ref.invalidate(planStatusProvider);
      if (mounted) Navigator.of(context).pop();
      return;
    }
    // Arming Strict is its own deliberate flow (`3d`–`3f`).
    final choice = await Navigator.of(context).push<InterventionTier>(
      MaterialPageRoute(
        builder: (_) =>
            StrictIntroScreen(arm: () => _arm(InterventionTier.strict)),
      ),
    );
    if (choice != null && mounted) setState(() => _tier = choice);
  }

  static String _tierSupport(InterventionTier tier, {required bool iPhone}) =>
      switch (tier) {
        InterventionTier.gentle => 'A standard notification.',
        InterventionTier.focused =>
          iPhone
              ? 'A standard notification on iPhone. No full-screen takeover.'
              : 'Full screen where allowed, else a high-priority '
                    'notification.',
        InterventionTier.strict =>
          iPhone
              ? 'Not available on iPhone.'
              : 'Android only · locks the screen once at the reminder.',
      };

  Future<void> _turnOff() =>
      _run(() => ref.read(planCoordinatorProvider).disarm());

  Future<void> _editPrayer(Prayer prayer) async {
    final rule = await Navigator.of(context).push<PrayerCustomRule>(
      MaterialPageRoute(
        builder: (_) => PrayerTimeScreen(
          prayer: prayer,
          today: widget.today,
          initial: _rules[prayer]!,
        ),
      ),
    );
    if (rule != null && mounted) {
      setState(() {
        _rules[prayer] = rule;
        _selected.add(prayer);
      });
    }
  }

  /// The first selected prayer's action time today, as a worked example
  /// for the completion delay.
  DelayExample? _delayExample() {
    if (_selected.isEmpty) return null;
    final prayer = Prayer.values.firstWhere(_selected.contains);
    final start = ref
        .read(zoneConverterProvider)
        .wallClock(widget.today.timeZone, widget.today[prayer.time]);
    final preparation = switch (_rules[prayer]!) {
      OffsetRule(:final minutes) => start.add(Duration(minutes: minutes)),
      FixedTimeRule(:final hour, :final minute) => DateTime(
        start.year,
        start.month,
        start.day,
        hour,
        minute,
      ),
    };
    return (prayer: prayer.label, preparation: preparation);
  }

  Future<void> _editDelay() async {
    final minutes = await Navigator.of(context).push<int>(
      MaterialPageRoute(
        builder: (_) =>
            CompletionDelayScreen(initial: _delay, example: _delayExample()),
      ),
    );
    if (minutes != null && mounted) setState(() => _delay = minutes);
  }

  /// The summary sentences, once at least one prayer is chosen.
  List<String>? _summary(bool iPhone) {
    final example = _delayExample();
    if (example == null) return null;
    final first = Prayer.values.firstWhere(_selected.contains);
    final silence = ref.watch(planStatusProvider).value?.silence;
    return describePlan(
      example: (prayer: example.prayer, time: formatClock(example.preparation)),
      others: [
        for (final p in Prayer.values)
          if (p != first && _selected.contains(p)) p.label,
      ],
      arming: _arming,
      tier: _tier,
      completionDelayMinutes: _delay,
      iPhone: iPhone,
      silenceMinutes: silence?.minutes[first],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Copy states what this platform can do (no false parity, mockup 6b).
    final iPhone = defaultTargetPlatform == TargetPlatform.iOS;
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Scaffold(
      body: KhushuSetupFrame(
        step: widget.onboarding ? 3 : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: KhushuSpacing.pageInset,
                ),
                children: [
                  SizedBox(height: khushuSetupTopSpace(context)),
                  Text(planHeadline, style: type.displayWelcome),
                  const SizedBox(height: KhushuSpacing.xLarge),
                  const KhushuEyebrow('Prayers'),
                  const SizedBox(height: KhushuSpacing.small),
                  const Divider(height: 1),
                  for (final prayer in Prayer.values)
                    _PrayerRow(
                      prayer: prayer,
                      rule: _selected.contains(prayer) ? _rules[prayer] : null,
                      onOpen: () => _editPrayer(prayer),
                      onToggle: () => setState(
                        () => _selected.contains(prayer)
                            ? _selected.remove(prayer)
                            : _selected.add(prayer),
                      ),
                    ),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: KhushuSpacing.medium,
                    spacing: KhushuSpacing.large,
                    children: [
                      const KhushuEyebrow('How often'),
                      KhushuSegmentedPicker<ArmingPeriod>(
                        label: 'How often',
                        value: _arming,
                        segments: const [
                          KhushuSegment(
                            value: ArmingPeriod.nextPrayer,
                            label: 'Once',
                          ),
                          KhushuSegment(
                            value: ArmingPeriod.today,
                            label: 'Today',
                          ),
                          KhushuSegment(
                            value: ArmingPeriod.recurring,
                            label: 'Every day',
                          ),
                        ],
                        onChanged: (period) => setState(() => _arming = period),
                      ),
                    ],
                  ),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  const KhushuEyebrow('After preparation'),
                  const SizedBox(height: KhushuSpacing.small),
                  const Divider(height: 1),
                  KhushuSettingsRow(
                    key: const Key('completion-delay-row'),
                    label: 'Ask if you have prayed',
                    value: '$_delay min later',
                    onTap: _editDelay,
                  ),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  const KhushuEyebrow('How you\'re reminded'),
                  const SizedBox(height: KhushuSpacing.small),
                  const Divider(height: 1),
                  // Strict is Android only; on iPhone it is listed, disabled.
                  for (final tier in [
                    InterventionTier.gentle,
                    InterventionTier.focused,
                    if (!iPhone) InterventionTier.strict,
                  ])
                    _ArrivalOption(
                      title: tier.label,
                      support: _tierSupport(tier, iPhone: iPhone),
                      selected: _tier == tier,
                      onTap: () => setState(() => _tier = tier),
                    ),
                  if (_tier == InterventionTier.focused ||
                      _tier == InterventionTier.strict)
                    if (ref.watch(planStatusProvider).value case final status?)
                      FocusedCapabilityNote(status: status),
                  if (iPhone)
                    _ArrivalOption(
                      title: InterventionTier.strict.label,
                      support: _tierSupport(
                        InterventionTier.strict,
                        iPhone: true,
                      ),
                    ),
                  if (_summary(iPhone) case final lines?) ...[
                    const SizedBox(height: KhushuSpacing.sectionGap),
                    PlanSummary(lines: lines),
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
                  const SizedBox(height: KhushuSpacing.large),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KhushuSpacing.pageInset,
                KhushuSpacing.medium,
                KhushuSpacing.pageInset,
                KhushuSpacing.medium,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: _saving || _selected.isEmpty ? null : _save,
                    child: const Text('Save plan'),
                  ),
                  if (widget.current != null)
                    TextButton(
                      onPressed: _saving ? null : _turnOff,
                      child: Text(
                        'Turn off reminders',
                        style: type.meta.copyWith(color: colors.textPrimary),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A prayer in the plan: tapping the row opens its action time; the
/// trailing button turns it on or off. [rule] is null when it is off.
class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.prayer,
    required this.rule,
    required this.onOpen,
    required this.onToggle,
  });

  final Prayer prayer;
  final PrayerCustomRule? rule;
  final VoidCallback onOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final on = rule != null;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.divider)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: '${prayer.label}, ${on ? shortPrayerRule(rule!) : 'Off'}',
              hint: 'Choose action time',
              excludeSemantics: true,
              child: InkWell(
                key: Key('plan-${prayer.name}'),
                onTap: onOpen,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          prayer.label,
                          style: type.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        on ? shortPrayerRule(rule!) : 'Off',
                        key: Key('plan-rule-${prayer.name}'),
                        style: type.meta.copyWith(color: colors.textSupport),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: Key('toggle-${prayer.name}'),
            tooltip: on
                ? 'Turn off ${prayer.label} reminder'
                : 'Turn on ${prayer.label} reminder',
            isSelected: on,
            icon: Icon(Icons.add, color: colors.textSupport, size: 20),
            selectedIcon: Icon(Icons.check, color: colors.textEmphasis),
            onPressed: onToggle,
          ),
        ],
      ),
    );
  }
}

/// One arrival presentation. One the platform cannot offer is shown but
/// cannot be chosen.
class _ArrivalOption extends StatelessWidget {
  const _ArrivalOption({
    required this.title,
    required this.support,
    this.selected = false,
    this.onTap,
  });

  final String title;
  final String support;
  final bool selected;

  /// Null for a style that is not available.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final enabled = onTap != null;
    final ink = enabled ? colors.textPrimary : colors.textSupport;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      enabled: enabled,
      label: '$title. $support',
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.medium),
          decoration: BoxDecoration(
            border: Border(bottom: BorderSide(color: colors.divider)),
          ),
          child: Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? colors.textEmphasis : colors.divider,
                    width: selected ? 6 : 1.5,
                  ),
                ),
              ),
              const SizedBox(width: KhushuSpacing.large),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: type.bodyLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: ink,
                      ),
                    ),
                    Text(
                      support,
                      style: type.label.copyWith(
                        fontWeight: FontWeight.w400,
                        color: colors.textSupport,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
