import 'package:flutter/material.dart';

/// Appearance-independent dimensions, in Flutter logical pixels.
abstract final class KhushuSpacing {
  static const xSmall = 4.0;
  static const small = 8.0;
  static const medium = 12.0;
  static const large = 16.0;
  static const xLarge = 24.0;
  static const xxLarge = 32.0;
  static const chapter = 48.0;
  static const spacious = 64.0;

  /// The page inset on a regular phone. Read [KhushuInsets.pageInset]
  /// instead: it drops to [compactInset] on a narrow phone.
  static const regularInset = 20.0;
  static const compactInset = 16.0;
  static const largeInset = 24.0;
  static const relatedGap = 16.0;
  static const sectionGap = 24.0;
  static const chapterGap = 48.0;
  static const touchMin = 48.0;
  static const hairline = 1.0;

  /// The widest a page's content column gets, insets included.
  static const maxContentWidth = 640.0;

  /// Extra side room on a wide screen, added to the safe-area padding so
  /// every page centres its content in a column of at most
  /// [maxContentWidth], while backgrounds still reach the edges. From 600
  /// px it is at least 8, so the page inset becomes 28 (the 24–32 tablet
  /// range).
  static double wideGutter(double width) {
    if (width < 600) return 0;
    final centred = (width - maxContentWidth) / 2;
    return centred > small ? centred : small;
  }
}

/// Width-aware insets, read from the screen size.
extension KhushuInsets on BuildContext {
  /// A page's side inset: [KhushuSpacing.compactInset] (16) on a phone
  /// narrower than 360, otherwise [KhushuSpacing.regularInset] (20). On a
  /// wide screen the safe-area padding adds the gutter, so the inset there
  /// is 28 or more.
  double get pageInset => MediaQuery.sizeOf(this).width < 360
      ? KhushuSpacing.compactInset
      : KhushuSpacing.regularInset;
}

abstract final class KhushuRadii {
  static const button = BorderRadius.all(Radius.circular(8));
  static const focus = BorderRadius.all(Radius.circular(12));
  static const container = BorderRadius.all(Radius.circular(16));
  static const chip = BorderRadius.all(Radius.circular(999));
}

abstract final class KhushuMotion {
  static const state = Duration(milliseconds: 180);
  static const arrival = Duration(milliseconds: 260);
  static const appearance = Duration(milliseconds: 420);
  static const curve = Curves.ease;

  static Duration appearanceDuration({required bool reduceMotion}) =>
      reduceMotion ? Duration.zero : appearance;
}
