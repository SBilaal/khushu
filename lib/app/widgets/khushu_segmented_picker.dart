import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_elevation.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// One choice in a [KhushuSegmentedPicker].
class KhushuSegment<T> {
  const KhushuSegment({required this.value, required this.label, this.swatch});

  final T value;
  final String label;

  /// Optional colour dot, such as the appearance preview swatch.
  final Color? swatch;
}

/// A compact pill-track picker for a small set of exclusive choices.
///
/// The mockup draws a 36 px track; here each segment is 40 px tall inside a
/// 4 px track padding so the whole control meets the 48 px touch target.
class KhushuSegmentedPicker<T> extends StatelessWidget {
  const KhushuSegmentedPicker({
    super.key,
    required this.label,
    required this.segments,
    required this.value,
    required this.onChanged,
    this.expand = false,
  });

  /// What the group chooses, for screen readers.
  final String label;
  final List<KhushuSegment<T>> segments;
  final T value;
  final ValueChanged<T>? onChanged;

  /// Fill the available width, sharing it equally between segments.
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = reduceMotion ? Duration.zero : KhushuMotion.state;

    Widget segment(KhushuSegment<T> option) {
      final selected = option.value == value;
      return Semantics(
        button: true,
        selected: selected,
        inMutuallyExclusiveGroup: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onChanged == null ? null : () => onChanged!(option.value),
            child: AnimatedContainer(
              duration: duration,
              curve: KhushuMotion.curve,
              constraints: const BoxConstraints(
                minHeight: KhushuSpacing.touchMin - 2 * KhushuSpacing.xSmall,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 13),
              decoration: BoxDecoration(
                color: selected ? colors.surface : Colors.transparent,
                borderRadius: KhushuRadii.chip,
                boxShadow: selected ? context.khushuElevation.selectedChip : [],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (option.swatch != null) ...[
                    Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        color: option.swatch,
                        shape: BoxShape.circle,
                        // textSupport, not the faint divider, so a swatch
                        // close to the chip colour (Night on Night) stays
                        // visible.
                        border: Border.all(color: colors.textSupport),
                      ),
                    ),
                    const SizedBox(width: KhushuSpacing.small),
                  ],
                  Flexible(
                    child: Text(
                      option.label,
                      textAlign: TextAlign.center,
                      style: type.label.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? colors.textPrimary
                            : colors.textSupport,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(KhushuSpacing.xSmall),
        decoration: BoxDecoration(
          color: colors.surface.withValues(alpha: .68),
          borderRadius: KhushuRadii.chip,
          border: Border.all(color: colors.divider),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final option in segments)
              expand
                  ? Expanded(child: segment(option))
                  : Flexible(child: segment(option)),
          ],
        ),
      ),
    );
  }
}
