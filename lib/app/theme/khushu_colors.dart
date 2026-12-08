import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_palette.dart';

/// Semantic colour roles shared by every Khushu screen.
@immutable
class KhushuColors extends ThemeExtension<KhushuColors> {
  const KhushuColors({
    required this.background,
    required this.softBackground,
    required this.surface,
    required this.focusSurface,
    required this.accentSurface,
    required this.textPrimary,
    required this.textSecondary,
    required this.textSupport,
    required this.textEmphasis,
    required this.textOnFocus,
    required this.textOnFocusMuted,
    required this.accentOnFocus,
    required this.actionPrimary,
    required this.actionPrimaryText,
    required this.selected,
    required this.complete,
    required this.divider,
    required this.focusRing,
    required this.arrivalBackground,
    required this.arrivalText,
    required this.arrivalTextMuted,
    required this.arrivalAction,
    required this.arrivalActionText,
    required this.arrivalSecondaryBorder,
    required this.arrivalDivider,
    required this.arrivalOrbit,
    required this.arrivalOrbitInner,
  });

  final Color background;
  final Color softBackground;
  final Color surface;
  final Color focusSurface;
  final Color accentSurface;
  final Color textPrimary;
  final Color textSecondary;

  /// Secondary text that stays WCAG AA-readable at small sizes. Earthbound
  /// uses pine because moss on paper measures about 3.11:1; Night keeps its
  /// sage-pale secondary tone, which already passes.
  final Color textSupport;
  final Color textEmphasis;
  final Color textOnFocus;
  final Color textOnFocusMuted;
  final Color accentOnFocus;
  final Color actionPrimary;
  final Color actionPrimaryText;
  final Color selected;
  final Color complete;
  final Color divider;
  final Color focusRing;
  final Color arrivalBackground;
  final Color arrivalText;
  final Color arrivalTextMuted;
  final Color arrivalAction;
  final Color arrivalActionText;
  final Color arrivalSecondaryBorder;
  final Color arrivalDivider;
  final Color arrivalOrbit;
  final Color arrivalOrbitInner;

  static final earthbound = KhushuColors(
    background: KhushuPalette.paper,
    softBackground: KhushuPalette.paperSoft,
    surface: KhushuPalette.paperSurface,
    focusSurface: KhushuPalette.pine,
    accentSurface: KhushuPalette.sageSoft,
    textPrimary: KhushuPalette.pine,
    textSecondary: KhushuPalette.moss,
    textSupport: KhushuPalette.pine,
    textEmphasis: KhushuPalette.forest,
    textOnFocus: KhushuPalette.paper,
    textOnFocusMuted: KhushuPalette.paper.withValues(alpha: .62),
    accentOnFocus: KhushuPalette.sage,
    actionPrimary: KhushuPalette.forest,
    actionPrimaryText: KhushuPalette.white,
    selected: KhushuPalette.forest,
    complete: KhushuPalette.forest,
    divider: KhushuPalette.pine.withValues(alpha: .18),
    focusRing: KhushuPalette.sage,
    arrivalBackground: KhushuPalette.nightDeep,
    arrivalText: KhushuPalette.paper,
    arrivalTextMuted: KhushuPalette.sagePale,
    arrivalAction: KhushuPalette.sage,
    arrivalActionText: KhushuPalette.nightBackground,
    arrivalSecondaryBorder: KhushuPalette.paper.withValues(alpha: .34),
    arrivalDivider: KhushuPalette.paper.withValues(alpha: .24),
    arrivalOrbit: KhushuPalette.sage.withValues(alpha: .43),
    arrivalOrbitInner: KhushuPalette.sage.withValues(alpha: .28),
  );

  static final night = KhushuColors(
    background: KhushuPalette.nightBackground,
    softBackground: KhushuPalette.nightSoft,
    surface: KhushuPalette.nightSurface,
    focusSurface: KhushuPalette.nightDeep,
    accentSurface: KhushuPalette.nightSageSoft,
    textPrimary: KhushuPalette.paper,
    textSecondary: KhushuPalette.sagePale,
    textSupport: KhushuPalette.sagePale,
    textEmphasis: KhushuPalette.sage,
    textOnFocus: KhushuPalette.paper,
    textOnFocusMuted: KhushuPalette.paper.withValues(alpha: .62),
    accentOnFocus: KhushuPalette.sage,
    actionPrimary: KhushuPalette.sage,
    actionPrimaryText: KhushuPalette.nightBackground,
    selected: KhushuPalette.sage,
    complete: KhushuPalette.sage,
    divider: KhushuPalette.paper.withValues(alpha: .16),
    focusRing: KhushuPalette.sage,
    arrivalBackground: KhushuPalette.nightDeep,
    arrivalText: KhushuPalette.paper,
    arrivalTextMuted: KhushuPalette.sagePale,
    arrivalAction: KhushuPalette.sage,
    arrivalActionText: KhushuPalette.nightBackground,
    arrivalSecondaryBorder: KhushuPalette.paper.withValues(alpha: .34),
    arrivalDivider: KhushuPalette.paper.withValues(alpha: .24),
    arrivalOrbit: KhushuPalette.sage.withValues(alpha: .43),
    arrivalOrbitInner: KhushuPalette.sage.withValues(alpha: .28),
  );

  @override
  KhushuColors copyWith({
    Color? background,
    Color? softBackground,
    Color? surface,
    Color? focusSurface,
    Color? accentSurface,
    Color? textPrimary,
    Color? textSecondary,
    Color? textSupport,
    Color? textEmphasis,
    Color? textOnFocus,
    Color? textOnFocusMuted,
    Color? accentOnFocus,
    Color? actionPrimary,
    Color? actionPrimaryText,
    Color? selected,
    Color? complete,
    Color? divider,
    Color? focusRing,
    Color? arrivalBackground,
    Color? arrivalText,
    Color? arrivalTextMuted,
    Color? arrivalAction,
    Color? arrivalActionText,
    Color? arrivalSecondaryBorder,
    Color? arrivalDivider,
    Color? arrivalOrbit,
    Color? arrivalOrbitInner,
  }) => KhushuColors(
    background: background ?? this.background,
    softBackground: softBackground ?? this.softBackground,
    surface: surface ?? this.surface,
    focusSurface: focusSurface ?? this.focusSurface,
    accentSurface: accentSurface ?? this.accentSurface,
    textPrimary: textPrimary ?? this.textPrimary,
    textSecondary: textSecondary ?? this.textSecondary,
    textSupport: textSupport ?? this.textSupport,
    textEmphasis: textEmphasis ?? this.textEmphasis,
    textOnFocus: textOnFocus ?? this.textOnFocus,
    textOnFocusMuted: textOnFocusMuted ?? this.textOnFocusMuted,
    accentOnFocus: accentOnFocus ?? this.accentOnFocus,
    actionPrimary: actionPrimary ?? this.actionPrimary,
    actionPrimaryText: actionPrimaryText ?? this.actionPrimaryText,
    selected: selected ?? this.selected,
    complete: complete ?? this.complete,
    divider: divider ?? this.divider,
    focusRing: focusRing ?? this.focusRing,
    arrivalBackground: arrivalBackground ?? this.arrivalBackground,
    arrivalText: arrivalText ?? this.arrivalText,
    arrivalTextMuted: arrivalTextMuted ?? this.arrivalTextMuted,
    arrivalAction: arrivalAction ?? this.arrivalAction,
    arrivalActionText: arrivalActionText ?? this.arrivalActionText,
    arrivalSecondaryBorder:
        arrivalSecondaryBorder ?? this.arrivalSecondaryBorder,
    arrivalDivider: arrivalDivider ?? this.arrivalDivider,
    arrivalOrbit: arrivalOrbit ?? this.arrivalOrbit,
    arrivalOrbitInner: arrivalOrbitInner ?? this.arrivalOrbitInner,
  );

  @override
  KhushuColors lerp(covariant KhushuColors? other, double t) {
    if (other == null) return this;
    return KhushuColors(
      background: Color.lerp(background, other.background, t)!,
      softBackground: Color.lerp(softBackground, other.softBackground, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      focusSurface: Color.lerp(focusSurface, other.focusSurface, t)!,
      accentSurface: Color.lerp(accentSurface, other.accentSurface, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textSupport: Color.lerp(textSupport, other.textSupport, t)!,
      textEmphasis: Color.lerp(textEmphasis, other.textEmphasis, t)!,
      textOnFocus: Color.lerp(textOnFocus, other.textOnFocus, t)!,
      textOnFocusMuted: Color.lerp(
        textOnFocusMuted,
        other.textOnFocusMuted,
        t,
      )!,
      accentOnFocus: Color.lerp(accentOnFocus, other.accentOnFocus, t)!,
      actionPrimary: Color.lerp(actionPrimary, other.actionPrimary, t)!,
      actionPrimaryText: Color.lerp(
        actionPrimaryText,
        other.actionPrimaryText,
        t,
      )!,
      selected: Color.lerp(selected, other.selected, t)!,
      complete: Color.lerp(complete, other.complete, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      arrivalBackground: Color.lerp(
        arrivalBackground,
        other.arrivalBackground,
        t,
      )!,
      arrivalText: Color.lerp(arrivalText, other.arrivalText, t)!,
      arrivalTextMuted: Color.lerp(
        arrivalTextMuted,
        other.arrivalTextMuted,
        t,
      )!,
      arrivalAction: Color.lerp(arrivalAction, other.arrivalAction, t)!,
      arrivalActionText: Color.lerp(
        arrivalActionText,
        other.arrivalActionText,
        t,
      )!,
      arrivalSecondaryBorder: Color.lerp(
        arrivalSecondaryBorder,
        other.arrivalSecondaryBorder,
        t,
      )!,
      arrivalDivider: Color.lerp(arrivalDivider, other.arrivalDivider, t)!,
      arrivalOrbit: Color.lerp(arrivalOrbit, other.arrivalOrbit, t)!,
      arrivalOrbitInner: Color.lerp(
        arrivalOrbitInner,
        other.arrivalOrbitInner,
        t,
      )!,
    );
  }
}

extension KhushuColorsContext on BuildContext {
  KhushuColors get khushuColors => Theme.of(this).extension<KhushuColors>()!;
}
