import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_elevation.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// A small preview dot split diagonally into two colours, such as an
/// appearance's background and its accent.
class KhushuSwatch {
  const KhushuSwatch(this.base, this.accent);

  final Color base;
  final Color accent;
}

/// One choice in a [KhushuSegmentedPicker].
class KhushuSegment<T> {
  const KhushuSegment({required this.value, required this.label, this.swatch});

  final T value;
  final String label;

  /// Optional preview dot, such as the appearance swatch.
  final KhushuSwatch? swatch;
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
                  if (option.swatch case final swatch?) ...[
                    SizedBox.square(
                      dimension: 12,
                      child: CustomPaint(painter: _SwatchPainter(swatch)),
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

class _SwatchPainter extends CustomPainter {
  const _SwatchPainter(this.swatch);

  final KhushuSwatch swatch;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.clipPath(Path()..addOval(rect));
    canvas.drawRect(rect, Paint()..color = swatch.base);
    // Accent fills the lower-right half, split along the 45° diagonal.
    canvas.drawPath(
      Path()
        ..moveTo(size.width, 0)
        ..lineTo(size.width, size.height)
        ..lineTo(0, size.height)
        ..close(),
      Paint()..color = swatch.accent,
    );
  }

  @override
  bool shouldRepaint(_SwatchPainter old) =>
      old.swatch.base != swatch.base || old.swatch.accent != swatch.accent;
}
