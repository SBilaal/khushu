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
    final target = _target;
    final last = _index == widget.tips.length - 1;
    return LayoutBuilder(
      builder: (context, constraints) {
        final hole = target?.inflate(KhushuSpacing.small);
        final below =
            hole == null || hole.center.dy < constraints.maxHeight / 2;
        final card = Material(
          color: colors.surface,
          elevation: 6,
          borderRadius: KhushuRadii.container,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              KhushuSpacing.large,
              KhushuSpacing.large,
              KhushuSpacing.small,
              KhushuSpacing.small,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  liveRegion: true,
                  child: Text(
                    widget.tips[_index].text,
                    key: const Key('tour-tip'),
                    style: type.bodyLarge,
                  ),
                ),
                const SizedBox(height: KhushuSpacing.small),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${_index + 1} / ${widget.tips.length}',
                      style: type.meta.copyWith(color: colors.textSupport),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!last)
                          TextButton(
                            key: const Key('tour-skip'),
                            onPressed: widget.onDone,
                            child: const Text('Skip tour'),
                          ),
                        TextButton(
                          key: const Key('tour-next'),
                          onPressed: _next,
                          child: Text(last ? 'Done' : 'Next'),
                        ),
                      ],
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
                    color: Colors.black.withValues(alpha: .45),
                  ),
                ),
              ),
            ),
            if (hole != null)
              Positioned(
                left: KhushuSpacing.pageInset,
                right: KhushuSpacing.pageInset,
                top: below ? hole.bottom + KhushuSpacing.medium : null,
                bottom: below
                    ? null
                    : constraints.maxHeight - hole.top + KhushuSpacing.medium,
                child: SafeArea(
                  top: !below,
                  bottom: below,
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: card,
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ScrimPainter extends CustomPainter {
  const _ScrimPainter({required this.hole, required this.color});

  final Rect? hole;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scrim = Path()..addRect(Offset.zero & size);
    final hole = this.hole;
    final path = hole == null
        ? scrim
        : Path.combine(
            PathOperation.difference,
            scrim,
            Path()..addRRect(
              RRect.fromRectAndRadius(hole, const Radius.circular(12)),
            ),
          );
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_ScrimPainter old) =>
      old.hole != hole || old.color != color;
}
