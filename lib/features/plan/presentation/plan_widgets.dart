import 'package:flutter/material.dart';

import '../../../app/theme/khushu_colors.dart';
import '../../../app/theme/khushu_layout.dart';
import '../../../app/theme/khushu_typography.dart';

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

/// A quiet factual line about what this phone allows (exact timing, full
/// screen), with an optional link to the setting that changes it. Not an
/// error: reminders still arrive.
class CapabilityNote extends StatelessWidget {
  const CapabilityNote({super.key, required this.text, this.action});

  final String text;
  final (String, VoidCallback)? action;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Padding(
      padding: const EdgeInsets.only(top: KhushuSpacing.medium),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(text, style: type.body.copyWith(color: colors.textSupport)),
          if (action case (final label, final onPressed))
            TextButton(
              style: TextButton.styleFrom(
                foregroundColor: colors.textEmphasis,
                padding: EdgeInsets.zero,
              ),
              onPressed: onPressed,
              child: Text(label),
            ),
        ],
      ),
    );
  }
}
