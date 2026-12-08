import 'package:flutter/material.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';
import '../../../app/widgets/widgets.dart';
import '../../schedule/presentation/time_format.dart';
import '../domain/prayer_action_plan.dart';
import 'plan_widgets.dart';

const completionDelayHeadline = 'When should we ask?';

/// An example preparation to show the delay against, such as Dhuhr's
/// action time today.
typedef DelayExample = ({String prayer, DateTime preparation});

/// The one completion-prompt delay for every prayer (`6e`). Pops with the
/// chosen minutes.
class CompletionDelayScreen extends StatefulWidget {
  const CompletionDelayScreen({super.key, required this.initial, this.example});

  final int initial;

  /// Shown as a worked example in the card; omitted when null.
  final DelayExample? example;

  @override
  State<CompletionDelayScreen> createState() => _CompletionDelayScreenState();
}

class _CompletionDelayScreenState extends State<CompletionDelayScreen> {
  static const _choices = PrayerActionPlan.completionDelayChoices;

  late var _index = _choices
      .indexOf(widget.initial)
      .clamp(0, _choices.length - 1);

  int get _minutes => _choices[_index];

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final example = widget.example;
    return Scaffold(
      appBar: AppBar(
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(
              end: KhushuSpacing.pageInset,
            ),
            child: Center(
              child: Text(
                'All prayers',
                style: type.meta.copyWith(color: colors.textSupport),
              ),
            ),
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
                  const KhushuEyebrow('After preparation'),
                  const SizedBox(height: KhushuSpacing.medium),
                  Text(completionDelayHeadline, style: type.displayWelcome),
                  const SizedBox(height: KhushuSpacing.medium),
                  Text(
                    'After “Begin preparation”, one quiet prompt asks if you '
                    'have prayed. No reply is fine.',
                    style: type.body.copyWith(color: colors.textSupport),
                  ),
                  const SizedBox(height: KhushuSpacing.xxLarge),
                  BigValueStepper(
                    value: '$_minutes min',
                    valueKey: const Key('completion-delay'),
                    caption: 'after preparation starts',
                    decreaseTooltip: 'Ask sooner',
                    increaseTooltip: 'Ask later',
                    onDecrease: _index > 0
                        ? () => setState(() => _index--)
                        : null,
                    onIncrease: _index < _choices.length - 1
                        ? () => setState(() => _index++)
                        : null,
                  ),
                  if (example != null) ...[
                    const SizedBox(height: KhushuSpacing.xLarge),
                    FactsCard(
                      facts: [
                        (
                          label: '${example.prayer} preparation',
                          value: formatClock(example.preparation),
                          emphasis: false,
                        ),
                        (
                          label: 'Prompt arrives',
                          value: formatClock(
                            example.preparation.add(
                              Duration(minutes: _minutes),
                            ),
                          ),
                          emphasis: true,
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: KhushuSpacing.xLarge),
                  Text(
                    'One delay for every prayer. If you tap “I prayed” '
                    'first, the prompt is cancelled.',
                    style: type.body.copyWith(color: colors.textSupport),
                  ),
                  const SizedBox(height: KhushuSpacing.large),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(KhushuSpacing.pageInset),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(_minutes),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
