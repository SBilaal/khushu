import 'dart:math' as math;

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
        final padding = MediaQuery.paddingOf(context);
        final nubX = hole == null
            ? cardWidth / 2
            : (hole.center.dx - cardLeft).clamp(
                KhushuSpacing.xLarge,
                cardWidth - KhushuSpacing.xLarge,
              );
        final card = Material(
          color: colors.surface,
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: KhushuRadii.container,
            side: BorderSide(color: colors.divider),
          ),
          clipBehavior: Clip.antiAlias,
          // Scrolls only if the card is taller than the screen.
          child: SingleChildScrollView(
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
              Positioned.fill(
                child: CustomMultiChildLayout(
                  delegate: _CardPlacement(
                    hole: hole,
                    padding: padding,
                    cardWidth: cardWidth,
                    nubX: nubX,
                  ),
                  children: [
                    LayoutId(id: _Part.card, child: card),
                    LayoutId(
                      id: _Part.nubUp,
                      child: CustomPaint(
                        painter: _NubPainter(color: colors.surface, up: true),
                      ),
                    ),
                    LayoutId(
                      id: _Part.nubDown,
                      child: CustomPaint(
                        painter: _NubPainter(color: colors.surface, up: false),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

const _nubWidth = 20.0;
const _nubHeight = 10.0;

enum _Part { card, nubUp, nubDown }

/// Measures the card, then puts it on whichever side of the control has
/// more room, pointing at it. If neither side holds it whole, it sits at the
/// bottom of the screen over the control, with no pointer, so the tip and
/// its buttons are never pushed out of view.
class _CardPlacement extends MultiChildLayoutDelegate {
  _CardPlacement({
    required this.hole,
    required this.padding,
    required this.cardWidth,
    required this.nubX,
  });

  final Rect hole;
  final EdgeInsets padding;
  final double cardWidth;
  final double nubX;

  static const _gap = KhushuSpacing.xSmall;

  @override
  void performLayout(Size size) {
    final maxHeight = math.max(
      0.0,
      size.height - padding.vertical - 2 * KhushuSpacing.pageInset,
    );
    final card = layoutChild(
      _Part.card,
      BoxConstraints(
        minWidth: cardWidth,
        maxWidth: cardWidth,
        maxHeight: maxHeight,
      ),
    );
    const nub = BoxConstraints.tightFor(width: _nubWidth, height: _nubHeight);
    layoutChild(_Part.nubUp, nub);
    layoutChild(_Part.nubDown, nub);
    final left = (size.width - cardWidth) / 2;
    final nubLeft = left + nubX - _nubWidth / 2;
    const hidden = Offset(-1000, -1000);
    final needed = card.height + _nubHeight + _gap;
    final roomAbove = hole.top - padding.top;
    final roomBelow = size.height - padding.bottom - hole.bottom;
    final fitsBelow = needed <= roomBelow;
    final fitsAbove = needed <= roomAbove;
    if (fitsBelow && (roomBelow >= roomAbove || !fitsAbove)) {
      final top = hole.bottom + _gap;
      positionChild(_Part.nubUp, Offset(nubLeft, top));
      positionChild(_Part.nubDown, hidden);
      positionChild(_Part.card, Offset(left, top + _nubHeight));
    } else if (fitsAbove) {
      final bottom = hole.top - _gap;
      positionChild(_Part.nubDown, Offset(nubLeft, bottom - _nubHeight));
      positionChild(_Part.nubUp, hidden);
      positionChild(
        _Part.card,
        Offset(left, bottom - _nubHeight - card.height),
      );
    } else {
      positionChild(_Part.nubUp, hidden);
      positionChild(_Part.nubDown, hidden);
      positionChild(
        _Part.card,
        Offset(
          left,
          math.max(
            padding.top + KhushuSpacing.pageInset,
            size.height -
                padding.bottom -
                KhushuSpacing.pageInset -
                card.height,
          ),
        ),
      );
    }
  }

  @override
  bool shouldRelayout(_CardPlacement old) =>
      hole != old.hole ||
      padding != old.padding ||
      cardWidth != old.cardWidth ||
      nubX != old.nubX;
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
