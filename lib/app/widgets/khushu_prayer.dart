import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_elevation.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/widgets/khushu_brand.dart';
import 'package:khushu/app/widgets/khushu_layout_widgets.dart';

/// The factual states a prayer row can show. `later` is a prayer whose time
/// has not yet come. None of these is a judgement.
enum KhushuStatus {
  prayed('Prayed'),
  preparing('Preparing'),
  unresolved('Unresolved'),
  later('Later');

  const KhushuStatus(this.label);

  final String label;
}

/// The small circular marker beside a prayer. Decorative: the status is
/// always also given in text, so the mark is hidden from screen readers.
class KhushuStatusMark extends StatelessWidget {
  const KhushuStatusMark({super.key, required this.status, this.size = 15});

  final KhushuStatus status;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final Widget mark = switch (status) {
      KhushuStatus.prayed => Container(
        decoration: BoxDecoration(
          color: colors.complete,
          shape: BoxShape.circle,
        ),
        child: Icon(Icons.check, size: size * .66, color: colors.surface),
      ),
      KhushuStatus.preparing => CustomPaint(
        painter: _DashedRingPainter(colors.textEmphasis),
      ),
      KhushuStatus.unresolved || KhushuStatus.later => DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: colors.divider),
        ),
      ),
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        key: ValueKey('status-mark-${status.name}'),
        dimension: size,
        child: mark,
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  const _DashedRingPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const dashes = 10;
    const sweep = math.pi / dashes;
    final rect = (Offset.zero & size).deflate(.5);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = KhushuSpacing.hairline
      ..color = color;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * 2 * sweep, sweep, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter old) => old.color != color;
}

/// One prayer in a schedule or history list: status mark, name, a trailing
/// mono time column and the status in words. Rows sit on the page separated
/// by their own bottom hairline, never individually carded.
class KhushuPrayerRow extends StatelessWidget {
  const KhushuPrayerRow({
    super.key,
    required this.name,
    required this.time,
    this.status = KhushuStatus.later,
    this.stateLabel,
    this.onTap,
  });

  final String name;
  final String time;
  final KhushuStatus status;

  /// Overrides the status word, for factual context such as "Prayed · late".
  final String? stateLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    final state = stateLabel ?? status.label;
    final emphasised =
        status == KhushuStatus.prayed || status == KhushuStatus.preparing;
    final row = Container(
      constraints: const BoxConstraints(minHeight: KhushuSpacing.touchMin),
      padding: const EdgeInsets.symmetric(vertical: KhushuSpacing.small),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.divider)),
      ),
      child: Row(
        children: [
          KhushuStatusMark(status: status),
          const SizedBox(width: 7),
          // At ordinary sizes name and the trailing columns share one line;
          // with large text the time and status wrap beneath the name
          // instead of overflowing.
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: KhushuSpacing.small,
              runSpacing: 2,
              children: [
                Text(
                  name,
                  style: type.label.copyWith(color: colors.textPrimary),
                ),
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: KhushuSpacing.large,
                  children: [
                    Text(
                      time,
                      style: type.meta.copyWith(color: colors.textSupport),
                    ),
                    ConstrainedBox(
                      constraints: const BoxConstraints(minWidth: 72),
                      child: Text(
                        state,
                        textAlign: TextAlign.end,
                        style: type.meta.copyWith(
                          color: emphasised
                              ? colors.textEmphasis
                              : colors.textSupport,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
    return Semantics(
      label: '$name, $time, $state',
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      child: onTap == null ? row : InkWell(onTap: onTap, child: row),
    );
  }
}

/// The one focus surface on Today: the next prayer, its time, a short
/// factual detail and a quiet forward link.
class KhushuNextPrayerCard extends StatelessWidget {
  const KhushuNextPrayerCard({
    super.key,
    this.eyebrow = 'Next prayer',
    required this.prayer,
    required this.time,
    this.detail,
    this.actionLabel = 'View plan',
    this.onAction,
    this.actionKey,
    this.elevated = false,
  });

  final String eyebrow;
  final String prayer;
  final String time;
  final String? detail;
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Lets a first-use tour point at the action.
  final Key? actionKey;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final type = context.khushuType;
    final colors = context.khushuColors;
    return Container(
      constraints: const BoxConstraints(minHeight: 150),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colors.focusSurface,
        borderRadius: KhushuRadii.focus,
        boxShadow: elevated ? context.khushuElevation.focus : null,
      ),
      child: Stack(
        children: [
          const Positioned(right: -50, top: -81, child: KhushuOrbit()),
          Padding(
            padding: const EdgeInsets.all(KhushuSpacing.xLarge),
            child: _CardLayout(
              // Beside the text normally; beneath it once enlarged text
              // would squeeze the prayer name.
              stacked: MediaQuery.textScalerOf(context).scale(10) > 13,
              content: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KhushuEyebrow(eyebrow, tone: KhushuEyebrowTone.focus),
                  const SizedBox(height: 10),
                  Text.rich(
                    TextSpan(
                      text: '$prayer ',
                      children: [
                        TextSpan(
                          text: time,
                          style: TextStyle(color: colors.accentOnFocus),
                        ),
                      ],
                    ),
                    style: type.displayPrayer.copyWith(
                      color: colors.textOnFocus,
                    ),
                  ),
                  if (detail != null) ...[
                    const SizedBox(height: KhushuSpacing.small),
                    Text(
                      detail!,
                      style: type.label.copyWith(
                        fontWeight: FontWeight.w400,
                        color: colors.textOnFocusMuted,
                      ),
                    ),
                  ],
                ],
              ),
              action: actionLabel == null
                  ? null
                  : TextButton(
                      key: actionKey,
                      onPressed: onAction,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.textOnFocus,
                        padding: const EdgeInsets.symmetric(
                          horizontal: KhushuSpacing.small,
                        ),
                      ),
                      child: Text.rich(
                        TextSpan(
                          text: '$actionLabel ',
                          children: [
                            TextSpan(
                              text: '→',
                              style: TextStyle(color: colors.accentOnFocus),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Places the card's action beside its text, or beneath it and end-aligned.
class _CardLayout extends StatelessWidget {
  const _CardLayout({
    required this.stacked,
    required this.content,
    required this.action,
  });

  final bool stacked;
  final Widget content;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final action = this.action;
    return LayoutBuilder(
      builder: (context, box) {
        // Also beneath it when the card is too narrow for both side by side.
        final narrow =
            box.maxWidth < 230 * MediaQuery.textScalerOf(context).scale(1);
        return _layout(stacked || narrow, action);
      },
    );
  }

  Widget _layout(bool stacked, Widget? action) {
    if (stacked) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          content,
          if (action != null)
            Align(alignment: AlignmentDirectional.centerEnd, child: action),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: content),
        ?action,
      ],
    );
  }
}
