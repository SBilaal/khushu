import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_palette.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/widgets/widgets.dart';

/// The deep-pine panel at the top of each intro page, the same surface as the
/// next-prayer card and Arrival. Its art is drawn from the brand's own parts
/// (orbit, symbol, status marks) and nothing else.
class IntroPanel extends StatelessWidget {
  const IntroPanel({super.key, required this.child, this.round = false});

  final Widget child;

  /// A circle as large as the space allows, centred, instead of a card.
  final bool round;

  @override
  Widget build(BuildContext context) {
    final fill = ColoredBox(
      color: context.khushuColors.focusSurface,
      child: SizedBox.expand(child: child),
    );
    if (round) {
      return Center(
        child: AspectRatio(aspectRatio: 1, child: ClipOval(child: fill)),
      );
    }
    return ClipRRect(borderRadius: KhushuRadii.container, child: fill);
  }
}

/// Page 1: the orbit with the symbol at its centre, inside a round
/// [IntroPanel] so every ring is whole. Decorative.
class IntroArrivalArt extends StatelessWidget {
  const IntroArrivalArt({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        return Stack(
          alignment: Alignment.center,
          children: [
            KhushuOrbit(size: side * .86, tone: KhushuBrandTone.arrival),
            KhushuSymbol(width: side * .40, tone: KhushuBrandTone.arrival),
          ],
        );
      },
    );
  }
}

/// One way of being called, as a small phone and its caption.
typedef IntroTier = ({String name, String caption});

/// Page 2: Gentle, Focused and (on Android) Strict side by side, each a
/// small phone over its name and what it does. The names and captions are
/// read out; the phones are decorative.
class IntroTiersArt extends StatelessWidget {
  const IntroTiersArt({super.key, required this.tiers});

  final List<IntroTier> tiers;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        KhushuSpacing.medium,
        KhushuSpacing.large,
        KhushuSpacing.medium,
        KhushuSpacing.medium,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          for (final (i, tier) in tiers.indexed)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: KhushuSpacing.xSmall,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      // Grows to fill the panel, up to about 1.7× its size.
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 100),
                        child: AspectRatio(
                          aspectRatio: 58 / 100,
                          child: FittedBox(child: _MiniPhone(kind: i)),
                        ),
                      ),
                    ),
                    const SizedBox(height: KhushuSpacing.medium),
                    Text(
                      tier.name,
                      textAlign: TextAlign.center,
                      style: type.label.copyWith(
                        fontSize: 13,
                        color: colors.textOnFocus,
                      ),
                    ),
                    const SizedBox(height: KhushuSpacing.xSmall),
                    Text(
                      tier.caption,
                      textAlign: TextAlign.center,
                      style: type.label.copyWith(
                        fontWeight: FontWeight.w400,
                        color: colors.textOnFocusMuted,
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

  /// The tiers on this platform, in the approved wording.
  static List<IntroTier> get forPlatform => [
    (name: 'Gentle', caption: 'A notification.'),
    (
      name: 'Focused',
      caption: 'A full screen that asks you to stop and get ready.',
    ),
    if (defaultTargetPlatform == TargetPlatform.android)
      (name: 'Strict', caption: 'The same, and the screen locks once.'),
  ];
}

/// 0: a notification at the top of a quiet screen. 1: a full screen with
/// the orbit and one action. 2: the same, locked.
class _MiniPhone extends StatelessWidget {
  const _MiniPhone({required this.kind});

  final int kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final paper = colors.textOnFocus;
    final full = kind > 0;
    return ExcludeSemantics(
      child: Container(
        width: 58,
        height: 100,
        decoration: BoxDecoration(
          color: full ? KhushuPalette.nightDeep : paper.withValues(alpha: .07),
          borderRadius: const BorderRadius.all(Radius.circular(10)),
          border: Border.all(color: colors.arrivalSecondaryBorder),
        ),
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.hardEdge,
          children: [
            if (!full)
              Positioned(
                top: 6,
                left: 5,
                right: 5,
                child: Container(
                  height: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: paper.withValues(alpha: .9),
                    borderRadius: const BorderRadius.all(Radius.circular(4)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: colors.accentOnFocus,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Container(
                          height: 3,
                          color: KhushuPalette.pine.withValues(alpha: .45),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              const Positioned(
                top: 14,
                child: KhushuOrbit(size: 40, tone: KhushuBrandTone.arrival),
              ),
              Positioned(
                bottom: 10,
                left: 8,
                right: 8,
                child: Container(
                  height: 9,
                  decoration: BoxDecoration(
                    color: colors.arrivalAction,
                    borderRadius: const BorderRadius.all(Radius.circular(3)),
                  ),
                ),
              ),
              if (kind == 2)
                Positioned(
                  top: 27,
                  child: Icon(Icons.lock_outline, size: 14, color: paper),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Page 3: a week as History shows it, five prayers by seven days, in the
/// same factual marks. No counts, no lines joining days. Decorative.
class IntroWeekArt extends StatelessWidget {
  const IntroWeekArt({super.key});

  // p prayed, h preparing (half), u unresolved, l later today, n no record.
  static const _week = [
    ('Fajr', 'ppupp  '),
    ('Dhuhr', 'ppppp  '),
    ('Asr', 'phppp  '),
    ('Maghrib', 'ppppl  '),
    ('Isha', 'pppul  '),
  ];
  static const _days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final type = context.khushuType;
    final meta = type.meta.copyWith(color: colors.textOnFocusMuted);
    const cell = 24.0;
    const name = 64.0;
    Widget row(Widget label, List<Widget> cells) => SizedBox(
      height: cell,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(width: name, child: label),
          for (final c in cells) SizedBox.square(dimension: cell, child: c),
        ],
      ),
    );
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.all(KhushuSpacing.xLarge),
        child: FittedBox(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              row(const SizedBox(), [
                for (final d in _days) Center(child: Text(d, style: meta)),
              ]),
              const SizedBox(height: KhushuSpacing.xSmall),
              for (final (prayer, marks) in _week)
                row(Text(prayer, style: meta), [
                  for (final m in marks.split(''))
                    Center(child: _WeekMark(mark: m)),
                ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekMark extends StatelessWidget {
  const _WeekMark({required this.mark});

  final String mark;

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final sage = colors.accentOnFocus;
    final faint = colors.textOnFocus.withValues(alpha: .22);
    const size = 10.0;
    final decoration = switch (mark) {
      'p' => BoxDecoration(color: sage, shape: BoxShape.circle),
      'h' => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: sage),
        gradient: LinearGradient(
          colors: [
            sage,
            sage,
            sage.withValues(alpha: 0),
            sage.withValues(alpha: 0),
          ],
          stops: const [0, .5, .5, 1],
        ),
      ),
      'u' => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: colors.textOnFocusMuted),
      ),
      'l' => BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: faint),
      ),
      _ => BoxDecoration(color: faint, shape: BoxShape.circle),
    };
    final dimension = mark == ' ' ? 4.0 : size;
    return SizedBox.square(
      dimension: dimension,
      child: DecoratedBox(decoration: decoration),
    );
  }
}
