import 'package:flutter/material.dart';

import '../theme/khushu_colors.dart';
import '../theme/khushu_layout.dart';
import '../theme/khushu_typography.dart';
import 'khushu_brand.dart';

/// The top of a setup page: the wordmark (first step) or a back arrow, the
/// step count such as `1 / 3`, and the five-prayer orbit cropped at the
/// top-right corner. Put the page content in [child]; the orbit sits behind
/// and scrolls away with the page's main list.
class KhushuSetupFrame extends StatefulWidget {
  const KhushuSetupFrame({
    super.key,
    required this.child,
    this.step,
    this.stepCount = 3,
    this.showWordmark = false,
  });

  final Widget child;

  /// The one-based step, or null outside first setup (no count is shown).
  final int? step;
  final int stepCount;

  /// The first step shows the wordmark; later ones show a back arrow.
  final bool showWordmark;

  @override
  State<KhushuSetupFrame> createState() => _KhushuSetupFrameState();
}

class _KhushuSetupFrameState extends State<KhushuSetupFrame> {
  final _scrolled = ValueNotifier<double>(0);

  @override
  void dispose() {
    _scrolled.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical) {
      _scrolled.value = n.metrics.pixels.clamp(0, double.infinity);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final step = widget.step;
    return Stack(
      children: [
        ValueListenableBuilder<double>(
          valueListenable: _scrolled,
          builder: (context, offset, orbit) =>
              Positioned(top: -40 - offset, right: -130, child: orbit!),
          child: const KhushuPrayerOrbit(size: 380),
        ),
        SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  KhushuSpacing.small,
                  KhushuSpacing.small,
                  KhushuSpacing.pageInset,
                  0,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: KhushuSpacing.touchMin,
                  ),
                  child: Row(
                    children: [
                      if (widget.showWordmark)
                        const Flexible(
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: KhushuSpacing.medium,
                              end: KhushuSpacing.medium,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: KhushuWordmark(
                                variant: KhushuWordmarkVariant.dot,
                              ),
                            ),
                          ),
                        )
                      else
                        const BackButton(),
                      const Spacer(),
                      if (step != null)
                        Semantics(
                          label: 'Step $step of ${widget.stepCount}',
                          excludeSemantics: true,
                          child: Text(
                            '$step / ${widget.stepCount}',
                            style: type.meta.copyWith(
                              color: colors.textSupport,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: NotificationListener<ScrollNotification>(
                  onNotification: _onScroll,
                  child: widget.child,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// The space a setup page leaves above its eyebrow for the orbit, reduced
/// when text is enlarged so the inputs stay on screen.
double khushuSetupTopSpace(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(10) > 13 ? 24 : 120;

/// Concentric sage rings with the five prayers marked on one arc: the
/// first and last hollow, the current one dark with a halo. Decorative.
class KhushuPrayerOrbit extends StatelessWidget {
  const KhushuPrayerOrbit({super.key, this.size = 380});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _PrayerOrbitPainter(
            ring: colors.accentOnFocus.withValues(alpha: .45),
            marker: colors.accentOnFocus,
            current: colors.textEmphasis,
            background: colors.background,
          ),
        ),
      ),
    );
  }
}

class _PrayerOrbitPainter extends CustomPainter {
  const _PrayerOrbitPainter({
    required this.ring,
    required this.marker,
    required this.current,
    required this.background,
  });

  final Color ring;
  final Color marker;
  final Color current;
  final Color background;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final outer = size.shortestSide / 2;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = KhushuSpacing.hairline
      ..color = ring;
    for (final share in const [1.0, .75, .5, .25]) {
      canvas.drawCircle(center, outer * share - .5, stroke);
    }

    // Five markers on the half-radius ring, Fajr at the top of the arc.
    final pathRadius = outer * .5;
    const degrees = [220.0, 200.0, 180.0, 160.0, 140.0];
    Offset at(double deg) {
      final rad = deg * 3.141592653589793 / 180;
      return center + Offset.fromDirection(rad, pathRadius);
    }

    final fill = Paint()..style = PaintingStyle.fill;
    for (final (i, deg) in degrees.indexed) {
      final point = at(deg);
      if (i == 0 || i == degrees.length - 1) {
        canvas.drawCircle(point, 5, fill..color = background);
        canvas.drawCircle(point, 5, stroke..color = marker);
      } else if (i == 1) {
        canvas.drawCircle(point, 13, fill..color = background);
        canvas.drawCircle(point, 13, stroke..color = marker);
        canvas.drawCircle(point, 7, fill..color = current);
      } else {
        canvas.drawCircle(point, 5, fill..color = marker);
      }
    }
  }

  @override
  bool shouldRepaint(_PrayerOrbitPainter old) =>
      old.ring != ring ||
      old.marker != marker ||
      old.current != current ||
      old.background != background;
}
