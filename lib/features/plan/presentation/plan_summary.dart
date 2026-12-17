import 'package:flutter/material.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../domain/prayer_action_plan.dart';

/// The plan being edited, as the sentences [PlanSummary] shows: what
/// happens at one example prayer, in the person's own choices. It teaches
/// the plan screen by reflecting it, so there is no tour of it.
///
/// [example] is the first chosen prayer and its reminder time as text;
/// [silenceMinutes] is that prayer's Do Not Disturb length, if on;
/// [others] are the other chosen prayers.
List<String> describePlan({
  required ({String prayer, String time}) example,
  required List<String> others,
  required ArmingPeriod arming,
  required InterventionTier tier,
  required int completionDelayMinutes,
  required bool iPhone,
  int? silenceMinutes,
}) {
  final when = switch (arming) {
    ArmingPeriod.recurring => 'Every day at',
    ArmingPeriod.today => 'Today at',
    ArmingPeriod.nextPrayer => 'Once, at',
  };
  final how = switch (tier) {
    InterventionTier.gentle => 'you get a notification.',
    InterventionTier.focused when iPhone => 'you get a notification.',
    InterventionTier.focused => 'a full screen asks you to stop and get ready.',
    InterventionTier.strict =>
      'a full screen asks you to stop and get ready, and the screen locks '
          'once.',
  };
  return [
    '$when ${example.prayer} (${example.time}), $how',
    if (silenceMinutes != null)
      'Your phone goes quiet for $silenceMinutes minutes, then sound comes '
          'back on.',
    '$completionDelayMinutes minutes later, Khushu\' asks if you have '
        'prayed. No reply is fine.',
    if (others.isNotEmpty && arming != ArmingPeriod.nextPrayer)
      '${_list(others)} ${others.length == 1 ? 'works' : 'work'} the same '
          'way, each at its own time.',
    if (others.isNotEmpty && arming == ArmingPeriod.nextPrayer)
      'Only the next of your chosen prayers is planned.',
  ];
}

String _list(List<String> items) => switch (items.length) {
  1 => items.single,
  _ => '${items.sublist(0, items.length - 1).join(', ')} and ${items.last}',
};

/// "What will happen": [lines] from [describePlan], on a soft card at the
/// foot of the plan screen. Updates as the choices change.
class PlanSummary extends StatelessWidget {
  const PlanSummary({super.key, required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KhushuEyebrow('What will happen'),
        const SizedBox(height: KhushuSpacing.small),
        Container(
          key: const Key('plan-summary'),
          padding: const EdgeInsets.all(KhushuSpacing.large),
          decoration: BoxDecoration(
            color: colors.accentSurface,
            borderRadius: KhushuRadii.container,
          ),
          child: Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, line) in lines.indexed) ...[
                  if (i > 0) const SizedBox(height: KhushuSpacing.small),
                  Text(
                    line,
                    style: (i == 0 ? type.bodyLarge : type.body).copyWith(
                      color: colors.textPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
