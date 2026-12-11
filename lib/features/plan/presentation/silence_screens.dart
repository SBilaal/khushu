import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../../schedule/presentation/time_format.dart';
import '../application/prayer_action_plan_coordinator.dart';
import '../domain/prayer_action_plan.dart';
import '../domain/silence.dart';
import 'plan_providers.dart';

/// How a prayer's arrival actions read on its row in `1i`.
String describeArrivalActions(SilenceSettings settings, Prayer prayer) =>
    switch (settings.minutes[prayer]) {
      final minutes? => 'Silence · $minutes min',
      null => 'Off',
    };

/// `5a`: what else happens at one prayer's action time on this phone. For
/// now that is silence: Do Not Disturb for a set time, then put back.
/// Saved straight away, on this phone only, apart from the plan.
class ArrivalActionsScreen extends ConsumerStatefulWidget {
  const ArrivalActionsScreen({
    super.key,
    required this.prayer,
    required this.actionTime,
  });

  final Prayer prayer;

  /// The prayer's action time as shown on `1i`, for the eyebrow.
  final String actionTime;

  @override
  ConsumerState<ArrivalActionsScreen> createState() =>
      _ArrivalActionsScreenState();
}

class _ArrivalActionsScreenState extends ConsumerState<ArrivalActionsScreen> {
  bool? _on;
  var _minutes = SilenceSettings.defaultMinutes;
  var _level = SilenceLevel.priority;
  var _saving = false;
  String? _error;

  void _load(SilenceSettings settings) {
    final minutes = settings.minutes[widget.prayer];
    _on = minutes != null;
    _minutes = minutes ?? SilenceSettings.defaultMinutes;
    _level = settings.level;
  }

  Future<void> _turn(bool on, {required bool access}) async {
    setState(() => _on = on);
    // Access is explained and asked for only once silence is chosen.
    if (on && !access) {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => const SilenceAccessScreen()),
      );
    }
  }

  VoidCallback? _step(int by) {
    final next = _minutes + by;
    if (next < SilenceSettings.minMinutes ||
        next > SilenceSettings.maxMinutes) {
      return null;
    }
    return () => setState(() => _minutes = next);
  }

  Future<void> _save(SilenceSettings saved) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final coordinator = ref.read(planCoordinatorProvider);
      if (_on! && _level != saved.level) {
        await coordinator.setSilenceLevel(_level);
      }
      await coordinator.setSilence(widget.prayer, _on! ? _minutes : null);
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Your choice could not be saved. Please try again.';
        });
      }
      return;
    }
    ref.invalidate(planStatusProvider);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final status = ref.watch(planStatusProvider).value;
    if (status != null && _on == null) _load(status.silence);
    final label = widget.prayer.label;
    final on = _on ?? false;
    final access = status?.silenceAccess ?? true;
    return Scaffold(
      body: KhushuSetupFrame(
        note: 'Android only',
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
                  KhushuEyebrow('$label · ${widget.actionTime}'),
                  const SizedBox(height: KhushuSpacing.small),
                  Semantics(
                    header: true,
                    child: Text(
                      'At your action time, also…',
                      style: type.displayWelcome,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.xLarge),
                  const KhushuEyebrow('Silence phone'),
                  const SizedBox(height: KhushuSpacing.small),
                  const Divider(height: 1),
                  KhushuSettingsRow(
                    label: 'Turn on Do Not Disturb',
                    support: 'Then put it back exactly as it was.',
                    trailing: Switch(
                      key: const Key('silence-switch'),
                      value: on,
                      onChanged: status == null
                          ? null
                          : (v) => _turn(v, access: access),
                    ),
                    onTap: status == null
                        ? null
                        : () => _turn(!on, access: access),
                  ),
                  if (on) ...[
                    KhushuSettingsRow(
                      label: 'For',
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'Shorter silence',
                            icon: const Icon(Icons.remove),
                            onPressed: _step(-SilenceSettings.stepMinutes),
                          ),
                          SizedBox(
                            width: 72,
                            child: Text(
                              '$_minutes min',
                              key: const Key('silence-minutes'),
                              textAlign: TextAlign.center,
                              style: type.body.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Longer silence',
                            icon: const Icon(Icons.add),
                            onPressed: _step(SilenceSettings.stepMinutes),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: KhushuSpacing.medium),
                    Text(
                      'Let through',
                      style: type.body.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: KhushuSpacing.small),
                    KhushuSegmentedPicker<SilenceLevel>(
                      label: 'Let through',
                      value: _level,
                      segments: [
                        for (final l in SilenceLevel.values)
                          KhushuSegment(value: l, label: l.label),
                      ],
                      onChanged: (l) => setState(() => _level = l),
                    ),
                    const SizedBox(height: KhushuSpacing.small),
                    Text(
                      'The same for every prayer you silence on this phone.',
                      style: type.label.copyWith(
                        fontWeight: FontWeight.w400,
                        color: colors.textSupport,
                      ),
                    ),
                    if (!access)
                      KhushuCapabilityNote(
                        key: const Key('silence-access-missing'),
                        text:
                            'Do Not Disturb access is off, so the phone will '
                            'not go quiet. Your reminder still arrives.',
                        action: (
                          label: 'Allow Do Not Disturb',
                          onPressed: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => const SilenceAccessScreen(),
                            ),
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: KhushuSpacing.xLarge),
                  Text(
                    'This does not record a check-in. Your reminder arrives '
                    'as usual. These choices stay on this phone and never '
                    'sync.',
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
              child: FilledButton(
                onPressed: status == null || _saving
                    ? null
                    : () => _save(status.silence),
                child: Text('Save for $label'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// `5c`: why Khushu' needs Do Not Disturb access and what it does with it,
/// before Android's own screen. Closes by itself once access is on.
class SilenceAccessScreen extends ConsumerWidget {
  const SilenceAccessScreen({super.key});

  static const uses = [
    (
      'Turns it on at your action time',
      'Only for prayers where you chose silence.',
    ),
    (
      'Puts it back exactly as it was',
      'If your phone was already quieter, nothing changes.',
    ),
    ('Never blocks alarms', 'Total silence is never used.'),
    (
      'Leaves your own changes alone',
      'Change it yourself mid-prayer and Khushu\' won\'t undo it.',
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    // Back from system settings with access on: return to `5a`.
    ref.listen(planStatusProvider, (_, next) {
      if (next.value?.silenceAccess ?? false) Navigator.of(context).pop();
    });
    return Scaffold(
      body: KhushuSetupFrame(
        note: 'One permission',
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
                  const KhushuEyebrow('Silence phone'),
                  const SizedBox(height: KhushuSpacing.small),
                  Semantics(
                    header: true,
                    child: Text.rich(
                      TextSpan(
                        text: 'Let the phone go ',
                        children: [
                          TextSpan(
                            text: 'quiet.',
                            style: TextStyle(color: colors.textEmphasis),
                          ),
                        ],
                      ),
                      style: type.displayWelcome,
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.large),
                  Text(
                    'Android asks you to allow Do Not Disturb access in '
                    'system settings. This is what Khushu\' does with it.',
                    style: type.body.copyWith(color: colors.textSupport),
                  ),
                  const SizedBox(height: KhushuSpacing.xLarge),
                  const Divider(height: 1),
                  for (final (title, support) in uses)
                    Container(
                      constraints: const BoxConstraints(minHeight: 64),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: colors.divider),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Icon(
                                Icons.check,
                                size: 17,
                                color: colors.textEmphasis,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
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
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: KhushuSpacing.large),
                  Text(
                    'You can end Do Not Disturb yourself at any time, from '
                    'Khushu\' or from system settings.',
                    style: type.label.copyWith(
                      fontWeight: FontWeight.w400,
                      color: colors.textSupport,
                    ),
                  ),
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
                    onPressed: () async {
                      await ref
                          .read(silenceControlProvider)
                          .openAccessSettings();
                      ref.invalidate(planStatusProvider);
                    },
                    child: const Text('Open system settings'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Not now'),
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

/// `5e`: on Today while silence holds the phone quiet, with the way to end
/// it now; then, once ended, what became of the person's own setting.
class SilenceCard extends StatelessWidget {
  const SilenceCard({
    super.key,
    required this.active,
    required this.ended,
    required this.wallClock,
    required this.onEnd,
  });

  final ({Prayer prayer, DateTime endAt, SilenceLevel level})? active;

  /// How the last "End silence now" went, while it is still worth saying.
  final SilenceStep? ended;
  final DateTime Function(DateTime utc) wallClock;
  final VoidCallback? onEnd;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final (title, detail) = switch ((active, ended)) {
      ((:final prayer, :final endAt, :final level), _) => (
        'Silent until ${formatClock(wallClock(endAt))}',
        'Do Not Disturb · ${level.label.toLowerCase()} · for ${prayer.label}',
      ),
      (null, final step?) => (
        'Silence ended at ${formatClock(wallClock(step.at))}',
        switch (step.outcome) {
          SilenceOutcome.restored => 'Your previous setting is back.',
          SilenceOutcome.leftAlone =>
            'You had changed Do Not Disturb yourself, so it was left as '
                'you set it.',
          _ =>
            'Khushu\' could not put your setting back. Check Do Not '
                'Disturb in system settings.',
        },
      ),
      (null, null) => ('', ''),
    };
    return Container(
      key: Key(active != null ? 'silence-active' : 'silence-ended'),
      padding: const EdgeInsets.all(KhushuSpacing.large),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: KhushuRadii.focus,
        border: Border.all(color: colors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: type.body.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  detail,
                  style: type.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: colors.textSupport,
                  ),
                ),
              ],
            ),
          ),
          if (active != null) ...[
            const SizedBox(width: KhushuSpacing.medium),
            OutlinedButton(
              key: const Key('end-silence'),
              onPressed: onEnd,
              child: const Text('End silence now'),
            ),
          ],
        ],
      ),
    );
  }
}

/// The quiet line on Today when silence is chosen but cannot happen on
/// time, with what fixes it. Reminders still arrive.
Widget? silenceInactiveNote(
  BuildContext context,
  WidgetRef ref,
  PlanStatus status,
) {
  if (!status.silenceInactive) return null;
  if (!status.silenceAccess) {
    return KhushuCapabilityNote(
      key: const Key('silence-inactive'),
      text:
          'Silence at salah is off: Do Not Disturb access is not allowed. '
          'Your reminders still arrive.',
      action: (
        label: 'Allow Do Not Disturb',
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const SilenceAccessScreen()),
        ),
      ),
    );
  }
  return KhushuCapabilityNote(
    key: const Key('silence-inactive'),
    text:
        'Silence at salah is off: it needs exact timing to start on time. '
        'Your reminders still arrive.',
    action: (
      label: 'Allow exact timing',
      onPressed: () =>
          ref.read(reminderSchedulerProvider).openExactTimingSettings(),
    ),
  );
}
