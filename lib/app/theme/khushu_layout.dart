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

  static const pageInset = 20.0;
  static const compactInset = 16.0;
  static const largeInset = 24.0;
  static const relatedGap = 16.0;
  static const sectionGap = 24.0;
  static const chapterGap = 48.0;
  static const touchMin = 48.0;
  static const hairline = 1.0;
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
