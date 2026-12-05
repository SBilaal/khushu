import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../schedule/domain/daily_schedule.dart';
import '../../schedule/presentation/schedule_providers.dart';
import '../../schedule/presentation/time_format.dart';
import '../domain/prayer_action_plan.dart';
import 'plan_providers.dart';

/// Choose prayers, a time rule for each, and how long the plan lasts.
class PlanScreen extends ConsumerStatefulWidget {
  const PlanScreen({super.key, required this.today, this.current});

  /// Today's calculated times, shown next to each prayer.
  final DailySchedule today;

  /// The armed plan being edited, if any.
  final PrayerActionPlan? current;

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
  late var _delay =
      widget.current?.completionDelayMinutes ??
      PrayerActionPlan.defaultCompletionDelayMinutes;
  var _saving = false;
  String? _error;

  DateTime _calculatedWall(Prayer prayer) => ref
      .read(zoneConverterProvider)
      .wallClock(widget.today.timeZone, widget.today[prayer.time]);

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

  Future<void> _save() => _run(
    () => ref
        .read(planCoordinatorProvider)
        .arm(
          rules: {for (final p in _selected) p: _rules[p]!},
          arming: _arming,
          completionDelayMinutes: _delay,
        ),
  );

  Future<void> _turnOff() =>
      _run(() => ref.read(planCoordinatorProvider).disarm());

  Future<void> _pickTime(Prayer prayer) async {
    final initial = switch (_rules[prayer]!) {
      FixedTimeRule(:final hour, :final minute) => TimeOfDay(
        hour: hour,
        minute: minute,
      ),
      OffsetRule() => TimeOfDay.fromDateTime(_calculatedWall(prayer)),
    };
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText: '${prayer.label} reminder time',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(
        () => _rules[prayer] = FixedTimeRule(picked.hour, picked.minute),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    return Scaffold(
      appBar: AppBar(title: const Text('Prayer plan')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(KhushuSpacing.pageInset),
          children: [
            Text(
              'Choose the prayers you want a reminder for, and when. Your '
              'calculated prayer times stay as they are.',
              style: type.body,
            ),
            const SizedBox(height: KhushuSpacing.sectionGap),
            for (final prayer in Prayer.values) ...[
              _PrayerRuleTile(
                prayer: prayer,
                calculated: formatClock(_calculatedWall(prayer)),
                selected: _selected.contains(prayer),
                rule: _rules[prayer]!,
                onSelected: (on) => setState(
                  () => on ? _selected.add(prayer) : _selected.remove(prayer),
                ),
                onRuleChanged: (rule) => setState(() => _rules[prayer] = rule),
                onPickTime: () => _pickTime(prayer),
                defaultFixed: FixedTimeRule(
                  _calculatedWall(prayer).hour,
                  _calculatedWall(prayer).minute,
                ),
              ),
              const Divider(),
            ],
            const SizedBox(height: KhushuSpacing.sectionGap),
            DropdownButtonFormField<ArmingPeriod>(
              key: const ValueKey('arming'),
              initialValue: _arming,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Remind me for'),
              items: [
                for (final period in ArmingPeriod.values)
                  DropdownMenuItem(value: period, child: Text(period.label)),
              ],
              onChanged: (value) => setState(() => _arming = value!),
            ),
            const SizedBox(height: KhushuSpacing.relatedGap),
            DropdownButtonFormField<int>(
              key: const ValueKey('completion-delay'),
              initialValue: _delay,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'After I start preparing, ask if I prayed in',
              ),
              items: [
                for (final minutes in PrayerActionPlan.completionDelayChoices)
                  DropdownMenuItem(
                    value: minutes,
                    child: Text('$minutes minutes'),
                  ),
              ],
              onChanged: (value) => setState(() => _delay = value!),
            ),
            const SizedBox(height: KhushuSpacing.sectionGap),
            Text('Reminder style', style: type.titleSection),
            const SizedBox(height: KhushuSpacing.xSmall),
            Text(
              '${InterventionTier.gentle.label}: '
              '${InterventionTier.gentle.description}',
              style: type.body,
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
            const SizedBox(height: KhushuSpacing.sectionGap),
            FilledButton(
              onPressed: _saving || _selected.isEmpty ? null : _save,
              child: Text(
                widget.current == null ? 'Turn on reminders' : 'Save plan',
              ),
            ),
            if (widget.current != null) ...[
              const SizedBox(height: KhushuSpacing.small),
              TextButton(
                onPressed: _saving ? null : _turnOff,
                child: const Text('Turn off reminders'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PrayerRuleTile extends StatelessWidget {
  const _PrayerRuleTile({
    required this.prayer,
    required this.calculated,
    required this.selected,
    required this.rule,
    required this.onSelected,
    required this.onRuleChanged,
    required this.onPickTime,
    required this.defaultFixed,
  });

  final Prayer prayer;
  final String calculated;
  final bool selected;
  final PrayerCustomRule rule;
  final ValueChanged<bool> onSelected;
  final ValueChanged<PrayerCustomRule> onRuleChanged;
  final VoidCallback onPickTime;
  final FixedTimeRule defaultFixed;

  static const _step = 5;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          key: Key('select-${prayer.name}'),
          contentPadding: EdgeInsets.zero,
          title: Text(prayer.label, style: type.titleSection),
          subtitle: Text('Calculated today at $calculated', style: type.meta),
          value: selected,
          onChanged: onSelected,
        ),
        if (selected) ...[
          SegmentedButton<bool>(
            key: Key('rule-kind-${prayer.name}'),
            segments: const [
              ButtonSegment(value: false, label: Text('From start')),
              ButtonSegment(value: true, label: Text('Fixed time')),
            ],
            selected: {rule is FixedTimeRule},
            onSelectionChanged: (choice) => onRuleChanged(
              choice.single ? defaultFixed : const OffsetRule(0),
            ),
          ),
          const SizedBox(height: KhushuSpacing.small),
          switch (rule) {
            OffsetRule(:final minutes) => Row(
              children: [
                IconButton(
                  tooltip: 'Earlier ${prayer.label} reminder',
                  icon: const Icon(Icons.remove),
                  onPressed: minutes - _step >= OffsetRule.minMinutes
                      ? () => onRuleChanged(OffsetRule(minutes - _step))
                      : null,
                ),
                Expanded(
                  child: Text(
                    describeOffsetRule(minutes),
                    key: Key('rule-${prayer.name}'),
                    textAlign: TextAlign.center,
                    style: type.body.copyWith(
                      color: context.khushuColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Later ${prayer.label} reminder',
                  icon: const Icon(Icons.add),
                  onPressed: minutes + _step <= OffsetRule.maxMinutes
                      ? () => onRuleChanged(OffsetRule(minutes + _step))
                      : null,
                ),
              ],
            ),
            FixedTimeRule() => OutlinedButton.icon(
              key: Key('rule-${prayer.name}'),
              icon: const Icon(Icons.schedule),
              label: Text('At ${describeFixedRule(rule)}'),
              onPressed: onPickTime,
            ),
          },
          const SizedBox(height: KhushuSpacing.small),
        ],
      ],
    );
  }
}

/// For example `At the calculated start` or `10 min after the start`.
String describeOffsetRule(int minutes) => switch (minutes) {
  0 => 'At the calculated start',
  > 0 => '$minutes min after the start',
  _ => '${-minutes} min before the start',
};

String describeFixedRule(PrayerCustomRule rule) => switch (rule) {
  FixedTimeRule(:final hour, :final minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
  OffsetRule(:final minutes) => describeOffsetRule(minutes),
};
