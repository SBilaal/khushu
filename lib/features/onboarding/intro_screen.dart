import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/widgets/widgets.dart';
import 'package:khushu/features/onboarding/intro_art.dart';

/// The intro on first launch (launch readiness 03): what Khushu' is for,
/// in three pages on paper, before the setup steps. [onFinish] runs from
/// the last page's `Get started`; [onSkip] from `Skip` on the others.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onFinish, required this.onSkip});

  final VoidCallback onFinish;
  final VoidCallback onSkip;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> {
  final _pages = PageController();
  var _page = 0;

  static const _count = 3;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _count - 1) {
      widget.onFinish();
      return;
    }
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    _pages.animateToPage(
      _page + 1,
      duration: reduceMotion
          ? const Duration(milliseconds: 1)
          : KhushuMotion.state,
      curve: KhushuMotion.curve,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.khushuColors;
    final last = _page == _count - 1;
    // With enlarged text or a very short screen the panels give way to text,
    // so every word stays reachable without fighting the art for room.
    final compact =
        MediaQuery.textScalerOf(context).scale(10) >= 13 ||
        MediaQuery.sizeOf(context).height < 560;
    final tiers = IntroTiersArt.forPlatform;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KhushuSpacing.pageInset,
                KhushuSpacing.xSmall,
                KhushuSpacing.small,
                KhushuSpacing.xSmall,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: KhushuSpacing.touchMin,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: KhushuWordmark(),
                      ),
                    ),
                    if (!last)
                      TextButton(
                        key: const Key('intro-skip'),
                        onPressed: widget.onSkip,
                        style: TextButton.styleFrom(
                          foregroundColor: colors.textPrimary,
                          textStyle: context.khushuType.bodyLarge.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: KhushuSpacing.medium,
                          ),
                        ),
                        child: const Text('Skip'),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  _IntroPage(
                    key: const Key('intro-1'),
                    art: compact ? null : const IntroArrivalArt(),
                    roundArt: true,
                    headline: 'Come to each prayer ready.',
                    body: const [
                      _Para.rich([
                        _Run('Khushūʿ', term: true),
                        _Run(
                          ' is stillness and presence in salah. Khushu\' '
                          'helps you set down what you\'re doing in good '
                          'time, so you pray unhurried.',
                        ),
                      ]),
                      _Para('The rest of the day, it stays quiet.'),
                    ],
                  ),
                  _IntroPage(
                    key: const Key('intro-2'),
                    art: compact ? null : IntroTiersArt(tiers: tiers),
                    artMinHeight: 236,
                    headline: 'You choose the moment.',
                    body: [
                      _Para(
                        'For each prayer, pick when you want to begin getting '
                        'ready: at its time, or a few minutes after. Then '
                        'choose how you\'re reminded${compact ? ':' : '.'}',
                      ),
                      if (compact)
                        for (final tier in tiers)
                          _Para.rich([
                            _Run(tier.name, bold: true),
                            _Run(
                              ': ${tier.caption[0].toLowerCase()}'
                              '${tier.caption.substring(1)}',
                            ),
                          ]),
                      if (_android)
                        const _Para(
                          'You can also silence the phone for the prayer; '
                          'it\'s always turned back on.',
                        ),
                    ],
                  ),
                  _IntroPage(
                    key: const Key('intro-3'),
                    art: compact ? null : const IntroWeekArt(),
                    headline: 'No streaks. No scores.',
                    body: const [
                      _Para(
                        'Khushu\' only notes what happened, plainly, and '
                        'never judges your prayer. There\'s no score to keep, '
                        'only a record to look back on.',
                      ),
                      _Para(
                        'Everything stays on this phone. No account is '
                        'needed.',
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                KhushuSpacing.pageInset,
                KhushuSpacing.medium,
                KhushuSpacing.pageInset,
                KhushuSpacing.pageInset,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    label: 'Page ${_page + 1} of $_count',
                    excludeSemantics: true,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _count; i++)
                          AnimatedContainer(
                            duration: KhushuMotion.state,
                            width: i == _page ? 24 : KhushuSpacing.small,
                            height: KhushuSpacing.small,
                            margin: const EdgeInsets.symmetric(
                              horizontal: KhushuSpacing.xSmall,
                            ),
                            decoration: BoxDecoration(
                              color: i == _page
                                  ? colors.actionPrimary
                                  : colors.divider,
                              borderRadius: KhushuRadii.chip,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: KhushuSpacing.sectionGap),
                  FilledButton(
                    key: const Key('intro-next'),
                    onPressed: _next,
                    child: Text(last ? 'Get started' : 'Next'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool get _android => defaultTargetPlatform == TargetPlatform.android;
}

class _IntroPage extends StatelessWidget {
  const _IntroPage({
    super.key,
    required this.art,
    required this.headline,
    required this.body,
    this.artMinHeight = 0,
    this.roundArt = false,
  });

  final Widget? art;
  final bool roundArt;
  final double artMinHeight;
  final String headline;
  final List<Widget> body;

  @override
  Widget build(BuildContext context) {
    final art = this.art;
    return LayoutBuilder(
      builder: (context, box) {
        const padding = EdgeInsets.fromLTRB(
          KhushuSpacing.pageInset,
          KhushuSpacing.small,
          KhushuSpacing.pageInset,
          KhushuSpacing.large,
        );
        // The panel takes whatever height the words leave, down to a floor
        // that keeps its art legible; below that the page scrolls instead.
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
          child: SingleChildScrollView(
            padding: padding,
            // The width cap sits outside IntrinsicHeight, so the words are
            // measured at the width they are laid out at.
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 520,
                  minHeight: box.maxHeight - padding.vertical,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (art != null) ...[
                        Expanded(
                          child: Align(
                            child: ConstrainedBox(
                              // At most a square, centred in the space, so
                              // the card and the circle on page 1 match.
                              constraints: BoxConstraints(
                                minHeight: artMinHeight < 200
                                    ? 200
                                    : artMinHeight,
                                maxHeight: math.max(
                                  artMinHeight,
                                  math.min(box.maxWidth, 520) -
                                      padding.horizontal,
                                ),
                              ),
                              child: _NoIntrinsics(
                                height: artMinHeight < 200 ? 200 : artMinHeight,
                                child: IntroPanel(round: roundArt, child: art),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: KhushuSpacing.xLarge),
                      ] else
                        const Padding(
                          padding: EdgeInsets.only(
                            top: KhushuSpacing.large,
                            bottom: KhushuSpacing.xLarge,
                          ),
                          child: KhushuSymbol(width: 72),
                        ),
                      Semantics(
                        header: true,
                        child: Text(
                          headline,
                          style: context.khushuType.displayArrival,
                        ),
                      ),
                      const SizedBox(height: KhushuSpacing.large),
                      for (final paragraph in body) ...[
                        paragraph,
                        const SizedBox(height: KhushuSpacing.medium),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Reports a fixed intrinsic height (the art's floor) and no width, so
/// [IntrinsicHeight] above sizes the page by its words plus that floor and
/// never asks the art, which is built with [LayoutBuilder].
class _NoIntrinsics extends SingleChildRenderObjectWidget {
  const _NoIntrinsics({required this.height, super.child});

  /// The height to report: the art's floor.
  final double height;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderNoIntrinsics(height);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderNoIntrinsics renderObject,
  ) => renderObject.height = height;
}

class _RenderNoIntrinsics extends RenderProxyBox {
  _RenderNoIntrinsics(this._height);

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height;

  @override
  double computeMaxIntrinsicHeight(double width) => _height;

  @override
  double computeMinIntrinsicWidth(double height) => 0;

  @override
  double computeMaxIntrinsicWidth(double height) => 0;
}

/// A run of intro text, optionally bold or italic.
class _Run {
  const _Run(this.text, {this.bold = false, this.term = false});

  final String text;
  final bool bold;

  /// A transliterated term, set in Literata italic: the interface sans has
  /// no ʿ (U+02BF), and italics belong to Literata (visual guideline).
  final bool term;
}

/// [text] in Literata italic. Literata draws ʿ with wide side bearings, so
/// the letter before it and the ʿ itself are tightened to sit as one word.
TextSpan _term(String text, TextStyle base) {
  const term = TextStyle(
    fontFamily: 'Literata',
    fontStyle: FontStyle.italic,
    fontWeight: FontWeight.w500,
  );
  if (!text.endsWith('ʿ') || text.length < 2) {
    return TextSpan(text: text, style: term);
  }
  final tight = term.copyWith(letterSpacing: -.18 * (base.fontSize ?? 16));
  return TextSpan(
    style: term,
    children: [
      TextSpan(text: text.substring(0, text.length - 2)),
      TextSpan(text: text.substring(text.length - 2), style: tight),
    ],
  );
}

class _Para extends StatelessWidget {
  const _Para(String this.text) : runs = null;

  const _Para.rich(List<_Run> this.runs) : text = null;

  final String? text;
  final List<_Run>? runs;

  @override
  Widget build(BuildContext context) {
    final style = context.khushuType.bodyLarge;
    final runs = this.runs;
    if (runs == null) return Text(text!, style: style);
    return Text.rich(
      TextSpan(
        children: [
          for (final run in runs)
            if (run.term)
              _term(run.text, style)
            else
              TextSpan(
                text: run.text,
                style: TextStyle(fontWeight: run.bold ? FontWeight.w600 : null),
              ),
        ],
      ),
      style: style,
    );
  }
}
