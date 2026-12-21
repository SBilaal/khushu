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
import '../domain/prayer_action_plan.dart';
import 'plan_widgets.dart';
import 'plan_providers.dart';
import 'rule_format.dart';
import 'silence_screens.dart';

const prayerTimeHeadline = 'When do you want to begin?';

/// Personal action time for one prayer (`1i`): an offset from the
/// calculated start, or a fixed clock time. Pops with the chosen rule.
class PrayerTimeScreen extends ConsumerStatefulWidget {
  const PrayerTimeScreen({
    super.key,
    required this.prayer,
    required this.today,
    required this.initial,
  });

  final Prayer prayer;

  /// Today's calculated times, for the card and the fixed-time default.
  final DailySchedule today;
  final PrayerCustomRule initial;

  @override
  ConsumerState<PrayerTimeScreen> createState() => _PrayerTimeScreenState();
}

class _PrayerTimeScreenState extends ConsumerState<PrayerTimeScreen> {
  static const _step = 5;

  late var _rule = widget.initial;

  /// The offset kept while Fixed is shown, so switching back restores it.
  late var _lastOffset = switch (widget.initial) {
    OffsetRule() => widget.initial as OffsetRule,
    FixedTimeRule() => const OffsetRule(0),
  };

  DateTime _wall(DateTime utc) =>
      ref.read(zoneConverterProvider).wallClock(widget.today.timeZone, utc);

  DateTime get _start => _wall(widget.today[widget.prayer.time]);

  void _setKind(bool fixed) => setState(() {
    if (fixed && _rule is OffsetRule) {
      _lastOffset = _rule as OffsetRule;
      final at = _start.add(Duration(minutes: _lastOffset.minutes));
      _rule = FixedTimeRule(at.hour, at.minute);
    } else if (!fixed && _rule is FixedTimeRule) {
      _rule = _lastOffset;
    }
  });

  /// Moves the action time by [minutes], within the offset limits or
  /// around the clock for a fixed time.
  VoidCallback? _shift(int minutes) => switch (_rule) {
    OffsetRule(minutes: final m)
        when m + minutes < OffsetRule.minMinutes ||
            m + minutes > OffsetRule.maxMinutes =>
      null,
    OffsetRule(minutes: final m) => () => setState(
      () => _rule = OffsetRule(m + minutes),
    ),
    FixedTimeRule(:final hour, :final minute) => () => setState(() {
      final total = (hour * 60 + minute + minutes) % (24 * 60);
      _rule = FixedTimeRule(total ~/ 60, total % 60);
    }),
  };

  Future<void> _pickFixed() async {
    final rule = _rule;
    if (rule is! FixedTimeRule) return;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: rule.hour, minute: rule.minute),
      helpText: '${widget.prayer.label} action time',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _rule = FixedTimeRule(picked.hour, picked.minute));
    }
  }

  String get _actionTime => switch (_rule) {
    OffsetRule(:final minutes) => formatClock(
      _start.add(Duration(minutes: minutes)),
    ),
    FixedTimeRule() => describeFixedRule(_rule),
  };

  String get _windowEnd => switch (widget.prayer.windowEndSameDay) {
    final end? => formatClock(_wall(widget.today[end])),
    null => 'Fajr',
  };

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final label = widget.prayer.label;
    final fixed = _rule is FixedTimeRule;
    final kind = KhushuSegmentedPicker<bool>(
      label: 'Action time kind',
      value: fixed,
      segments: const [
        KhushuSegment(value: false, label: 'Offset'),
        KhushuSegment(value: true, label: 'Fixed'),
      ],
      onChanged: _setKind,
    );
    // In the app bar while it fits beside the back button; otherwise at the
    // top of the page.
    final kindInBar =
        160 * MediaQuery.textScalerOf(context).scale(1) <=
        MediaQuery.sizeOf(context).width - 72;
    return Scaffold(
      appBar: AppBar(
        actions: [
          if (kindInBar)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                end: KhushuSpacing.pageInset,
              ),
              child: kind,
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: KhushuSpacing.pageInset,
                ),
                children: [
                  const SizedBox(height: KhushuSpacing.large),
                  if (!kindInBar) ...[
                    Align(alignment: Alignment.centerLeft, child: kind),
                    const SizedBox(height: KhushuSpacing.large),
                  ],
                  KhushuEyebrow(label),
                  const SizedBox(height: KhushuSpacing.medium),
                  Text(prayerTimeHeadline, style: type.displayWelcome),
                  const SizedBox(height: KhushuSpacing.chapter),
                  BigValueStepper(
                    value: _actionTime,
                    valueKey: const Key('action-time'),
                    caption: captionPrayerRule(_rule),
                    decreaseTooltip: 'Earlier $label reminder',
                    increaseTooltip: 'Later $label reminder',
                    onDecrease: _shift(-_step),
                    onIncrease: _shift(_step),
                    onTapValue: fixed ? _pickFixed : null,
                  ),
                  const SizedBox(height: KhushuSpacing.xLarge),
                  FactsCard(
                    facts: [
                      (
                        label: 'Calculated start',
                        value: formatClock(_start),
                        emphasis: false,
                      ),
                      (
                        label: 'Your action time',
                        value: _actionTime,
                        emphasis: true,
                      ),
                      (
                        label: 'Tracked window',
                        value: '${formatClock(_start)} – $_windowEnd',
                        emphasis: false,
                      ),
                    ],
                  ),
                  const SizedBox(height: KhushuSpacing.xLarge),
                  Text(
                    'Use this for a mosque routine or your own rhythm. It '
                    'sets when the reminder arrives. The calculated start '
                    'stays unchanged.',
                    style: type.body.copyWith(color: colors.textSupport),
                  ),
                  // Arrival actions act on the phone itself: Android only.
                  if (defaultTargetPlatform == TargetPlatform.android) ...[
                    const SizedBox(height: KhushuSpacing.xLarge),
                    const Divider(height: 1),
                    KhushuSettingsRow(
                      key: const Key('arrival-actions'),
                      label: 'With the reminder',
                      support: 'Silence the phone at your action time.',
                      value: switch (ref.watch(planStatusProvider).value) {
                        final status? => describeArrivalActions(
                          status.silence,
                          widget.prayer,
                        ),
                        null => null,
                      },
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => ArrivalActionsScreen(
                            prayer: widget.prayer,
                            actionTime: _actionTime,
                          ),
                        ),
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
                    onPressed: () => Navigator.of(context).pop(_rule),
                    child: Text('Save for $label'),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pop(const OffsetRule(0)),
                    child: Text(
                      'Use calculated start',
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
