import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

/// One tip of the tour: the control it points at, and what it says.
typedef TourTip = ({GlobalKey target, String text});

/// The first-use tour on Today (launch readiness 03): short tips, one at a
/// time, each beside the real control it describes. The rest of the screen
/// is dimmed and can't be tapped until the tour ends. [onDone] runs once,
/// whether the person finished or skipped.
class TodayTour extends StatefulWidget {
  const TodayTour({super.key, required this.tips, required this.onDone});

  final List<TourTip> tips;
  final VoidCallback onDone;

  @override
  State<TodayTour> createState() => _TodayTourState();
}

class _TodayTourState extends State<TodayTour> {
  var _index = 0;
  Rect? _target;

  @override
  void initState() {
    super.initState();
    _show(0);
  }

  /// Scrolls the tip's control into view, then measures where it is.
  Future<void> _show(int index) async {
    setState(() {
      _index = index;
      _target = null;
    });
    await WidgetsBinding.instance.endOfFrame;
    final targetContext = widget.tips[index].target.currentContext;
    if (!mounted) return;
    if (targetContext == null) {
      // The control isn't on screen (for example, the plan changed): move on.
      _next();
      return;
    }
    if (!targetContext.mounted) return;
    await Scrollable.ensureVisible(
      targetContext,
      alignment: .3,
      duration: MediaQuery.of(context).disableAnimations
          ? Duration.zero
          : KhushuMotion.state,
    );
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted || !targetContext.mounted) return;
    final box = targetContext.findRenderObject() as RenderBox?;
    final layer = context.findRenderObject() as RenderBox?;
    if (box == null || layer == null || !box.attached) return;
    final topLeft = box.localToGlobal(Offset.zero, ancestor: layer);
    setState(() => _target = topLeft & box.size);
  }

  void _next() {
    if (_index + 1 >= widget.tips.length) {
      widget.onDone();
    } else {
      _show(_index + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    final night = Theme.of(context).brightness == Brightness.dark;
    final target = _target;
    final last = _index == widget.tips.length - 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final hole = target
            ?.inflate(KhushuSpacing.small)
            .intersect(Offset.zero & size);
        final cardWidth = (size.width - 2 * KhushuSpacing.pageInset).clamp(
          0.0,
          480.0,
        );
        final cardLeft = (size.width - cardWidth) / 2;
        // The card goes on whichever side of the control has more room.
        final roomAbove = hole?.top ?? 0;
        final roomBelow = hole == null ? 0 : size.height - hole.bottom;
        final below = roomBelow >= roomAbove;
        final nubX = hole == null
            ? cardWidth / 2
            : (hole.center.dx - cardLeft).clamp(
                KhushuSpacing.xLarge,
                cardWidth - KhushuSpacing.xLarge,
              );
        final nub = CustomPaint(
          size: const Size(_nubWidth, _nubHeight),
          painter: _NubPainter(color: colors.surface, up: below),
        );
        final card = Material(
          color: colors.surface,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: KhushuRadii.container,
            side: BorderSide(color: colors.divider),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              KhushuSpacing.large,
              KhushuSpacing.large,
              KhushuSpacing.medium,
              KhushuSpacing.medium,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${_index + 1} / ${widget.tips.length}',
                  style: type.eyebrow.copyWith(color: colors.textEmphasis),
                ),
                const SizedBox(height: KhushuSpacing.small),
                Padding(
                  padding: const EdgeInsets.only(right: KhushuSpacing.xSmall),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      widget.tips[_index].text,
                      key: const Key('tour-tip'),
                      style: type.bodyLarge.copyWith(color: colors.textPrimary),
                    ),
                  ),
                ),
                const SizedBox(height: KhushuSpacing.large),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: KhushuSpacing.small,
                  runSpacing: KhushuSpacing.small,
                  children: [
                    if (!last)
                      TextButton(
                        key: const Key('tour-skip'),
                        onPressed: widget.onDone,
                        style: TextButton.styleFrom(
                          foregroundColor: colors.textPrimary,
                        ),
                        child: const Text('Skip tour'),
                      ),
                    FilledButton(
                      key: const Key('tour-next'),
                      onPressed: _next,
                      child: Text(last ? 'Done' : 'Next'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
        final pointed = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (below)
              Padding(
                padding: EdgeInsets.only(left: nubX - _nubWidth / 2),
                child: nub,
              ),
            card,
            if (!below)
              Padding(
                padding: EdgeInsets.only(left: nubX - _nubWidth / 2),
                child: nub,
              ),
          ],
        );
        return Stack(
          children: [
            // Dims everything but the control, and keeps taps off the
            // screen behind until the tour ends.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: CustomPaint(
                  painter: _ScrimPainter(
                    hole: hole,
                    color: Colors.black.withValues(alpha: night ? .68 : .55),
                    ring: colors.focusRing,
                  ),
                ),
              ),
            ),
            if (hole != null)
              Positioned(
                left: cardLeft,
                width: cardWidth,
                top: below ? hole.bottom + KhushuSpacing.xSmall : 0,
                bottom: below
                    ? 0
                    : size.height - hole.top + KhushuSpacing.xSmall,
                child: SafeArea(
                  top: !below,
                  bottom: below,
                  child: Align(
                    alignment: below
                        ? Alignment.topCenter
                        : Alignment.bottomCenter,
                    child: SingleChildScrollView(
                      reverse: !below,
                      child: pointed,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  static const _nubWidth = 20.0;
  static const _nubHeight = 10.0;
}

/// The small triangle joining the card to the control it describes.
class _NubPainter extends CustomPainter {
  const _NubPainter({required this.color, required this.up});

  final Color color;
  final bool up;

  @override
  void paint(Canvas canvas, Size size) {
    final path = up
        ? (Path()
            ..moveTo(0, size.height)
            ..lineTo(size.width / 2, 0)
            ..lineTo(size.width, size.height))
        : (Path()
            ..moveTo(0, 0)
            ..lineTo(size.width / 2, size.height)
            ..lineTo(size.width, 0));
    canvas.drawPath(path..close(), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_NubPainter old) => old.color != color || old.up != up;
}

class _ScrimPainter extends CustomPainter {
  const _ScrimPainter({
    required this.hole,
    required this.color,
    required this.ring,
  });

  final Rect? hole;
  final Color color;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Path()..addRect(Offset.zero & size);
    final hole = this.hole;
    if (hole == null) {
      canvas.drawPath(scrim, Paint()..color = color);
      return;
    }
    final rounded = RRect.fromRectAndRadius(hole, const Radius.circular(12));
    canvas.drawPath(
      Path.combine(PathOperation.difference, scrim, Path()..addRRect(rounded)),
      Paint()..color = color,
    );
    canvas.drawRRect(
      rounded,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ring,
    );
  }

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      old.hole != hole || old.color != color || old.ring != ring;
}
