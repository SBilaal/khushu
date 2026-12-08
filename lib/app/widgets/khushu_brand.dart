import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// How the `khushu'` wordmark is set.
enum KhushuWordmarkVariant {
  /// The name followed by an emphasis-coloured middle dot.
  lockup,

  /// A small primary-action dot before the name, used in the Today top bar.
  dot,

  /// The name alone.
  plain,
}

/// Which surface a brand element sits on.
enum KhushuBrandTone { standard, arrival }

/// The brand mark: `khushu'` set in Literata. There is no separate logo.
class KhushuWordmark extends StatelessWidget {
  const KhushuWordmark({
    super.key,
    this.variant = KhushuWordmarkVariant.lockup,
    this.tone = KhushuBrandTone.standard,
  });

  final KhushuWordmarkVariant variant;
  final KhushuBrandTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final style = context.khushuType.wordmark.copyWith(
      color: tone == KhushuBrandTone.arrival
          ? colors.arrivalText
          : colors.textPrimary,
    );
    final name = switch (variant) {
      KhushuWordmarkVariant.lockup => Text.rich(
        TextSpan(
          text: "khushu'",
          children: [
            TextSpan(
              text: '·',
              style: TextStyle(color: colors.textEmphasis),
            ),
          ],
        ),
        style: style,
      ),
      _ => Text("khushu'", style: style),
    };
    return Semantics(
      label: "khushu'",
      excludeSemantics: true,
      child: variant == KhushuWordmarkVariant.dot
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: KhushuSpacing.small,
                  height: KhushuSpacing.small,
                  decoration: BoxDecoration(
                    color: colors.actionPrimary,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: KhushuSpacing.small),
                Flexible(child: name),
              ],
            )
          : name,
    );
  }
}

/// Sparse concentric sage rings, cropped by their container. Used only on
/// the next-prayer card and the arrival surface; purely decorative.
class KhushuOrbit extends StatelessWidget {
  const KhushuOrbit({
    super.key,
    this.size = 225,
    this.tone = KhushuBrandTone.standard,
  });

  final double size;
  final KhushuBrandTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final arrival = tone == KhushuBrandTone.arrival;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _OrbitPainter(
            outer: arrival
                ? colors.arrivalOrbit
                : colors.accentOnFocus.withValues(alpha: .55),
            inner: arrival
                ? colors.arrivalOrbitInner
                : colors.accentOnFocus.withValues(alpha: .40),
            // Arrival rings scale with the composition; the card's are fixed.
            insets: arrival ? [size * .12, size * .20] : const [21, 26],
          ),
        ),
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  const _OrbitPainter({
    required this.outer,
    required this.inner,
    required this.insets,
  });

  final Color outer;
  final Color inner;
  final List<double> insets;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = KhushuSpacing.hairline;
    canvas.drawCircle(center, radius - .5, stroke..color = outer);
    for (final inset in insets) {
      canvas.drawCircle(center, radius - inset - .5, stroke..color = inner);
    }
  }

  @override
  bool shouldRepaint(_OrbitPainter old) =>
      old.outer != outer || old.inner != inner || old.insets != insets;
}
