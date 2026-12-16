import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/widgets/widgets.dart';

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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: KhushuSpacing.touchMin + KhushuSpacing.small,
              child: Align(
                alignment: Alignment.centerRight,
                child: last
                    ? null
                    : Padding(
                        padding: const EdgeInsets.only(
                          right: KhushuSpacing.small,
                        ),
                        child: TextButton(
                          key: const Key('intro-skip'),
                          onPressed: widget.onSkip,
                          child: const Text('Skip'),
                        ),
                      ),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (page) => setState(() => _page = page),
                children: [
                  const _IntroPage(
                    key: Key('intro-1'),
                    headline: 'Arrive at each prayer.',
                    body: [
                      _Para.rich([
                        _Run('Khushūʿ', italic: true),
                        _Run(
                          ' is stillness and presence in salah. Khushu\' '
                          'helps you set down what you\'re doing and come to '
                          'the prayer on time, ready.',
                        ),
                      ]),
                      _Para('The rest of the day, it stays quiet.'),
                    ],
                  ),
                  _IntroPage(
                    key: const Key('intro-2'),
                    headline: 'You choose the moment.',
                    body: [
                      const _Para(
                        'For each prayer, pick when you want to begin getting '
                        'ready: at its time, or a few minutes after. Then '
                        'choose how you\'re called:',
                      ),
                      const _Para.rich([
                        _Run('Gentle', bold: true),
                        _Run(': a notification.'),
                      ]),
                      const _Para.rich([
                        _Run('Focused', bold: true),
                        _Run(': a full screen that asks you to arrive.'),
                      ]),
                      if (_android) ...const [
                        _Para.rich([
                          _Run('Strict', bold: true),
                          _Run(': the same, and the screen locks once.'),
                        ]),
                        _Para(
                          'You can also silence the phone for the prayer; '
                          'it\'s always turned back on.',
                        ),
                      ],
                    ],
                  ),
                  const _IntroPage(
                    key: Key('intro-3'),
                    headline: 'No streaks. No scores.',
                    body: [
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
                          Container(
                            width: i == _page ? 20 : KhushuSpacing.small,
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
  const _IntroPage({super.key, required this.headline, required this.body});

  final String headline;
  final List<Widget> body;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: KhushuSpacing.pageInset,
        vertical: KhushuSpacing.xLarge,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const KhushuSymbol(width: 72),
              const SizedBox(height: KhushuSpacing.chapterGap),
              Semantics(
                header: true,
                child: Text(headline, style: context.khushuType.displayWelcome),
              ),
              const SizedBox(height: KhushuSpacing.sectionGap),
              for (final paragraph in body) ...[
                paragraph,
                const SizedBox(height: KhushuSpacing.medium),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A run of intro text, optionally bold or italic.
class _Run {
  const _Run(this.text, {this.bold = false, this.italic = false});

  final String text;
  final bool bold;
  final bool italic;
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
            TextSpan(
              text: run.text,
              style: TextStyle(
                fontWeight: run.bold ? FontWeight.w600 : null,
                fontStyle: run.italic ? FontStyle.italic : null,
              ),
            ),
        ],
      ),
      style: style,
    );
  }
}
