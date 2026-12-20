import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_palette.dart';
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

/// The khushu' symbol, "The five · sujūd": five points as one person in
/// sujūd, with only the head in colour (docs/brand). Drawn, not loaded, so
/// it stays sharp at any size and follows the appearance.
class KhushuSymbol extends StatelessWidget {
  const KhushuSymbol({
    super.key,
    this.width = 84,
    this.tone = KhushuBrandTone.standard,
  });

  /// The symbol keeps its 84 × 48 proportions.
  final double width;

  /// On the arrival (deep pine) surface the body is paper and the head sage
  /// in both appearances.
  final KhushuBrandTone tone;

  @override
  Widget build(BuildContext context) {
    final night =
        tone == KhushuBrandTone.arrival ||
        Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: width * 48 / 84,
        child: CustomPaint(
          painter: _SymbolPainter(
            body: night ? KhushuPalette.paper : KhushuPalette.pine,
            head: night ? KhushuPalette.sage : KhushuPalette.moss,
          ),
        ),
      ),
    );
  }
}

class _SymbolPainter extends CustomPainter {
  const _SymbolPainter({required this.body, required this.head});

  final Color body;
  final Color head;

  // Centre and radius in the master SVG's viewBox (8 26 84 48).
  static const _body = [
    (16.0, 66.5, 5.5),
    (36.0, 65.5, 6.5),
    (42.0, 36.0, 8.0),
    (62.0, 48.0, 8.0),
  ];
  static const _head = (80.0, 62.0, 10.0);

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 84;
    void dot((double, double, double) c, Color color) => canvas.drawCircle(
      Offset((c.$1 - 8) * scale, (c.$2 - 26) * scale),
      c.$3 * scale,
      Paint()..color = color,
    );
    for (final c in _body) {
      dot(c, body);
    }
    dot(_head, head);
  }

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.body != body || old.head != head;
}
