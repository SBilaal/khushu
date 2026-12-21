import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_elevation.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_typography.dart';

abstract final class KhushuTheme {
  static final earthboundTheme = _build(
    Brightness.light,
    KhushuColors.earthbound,
  );
  static final nightTheme = _build(Brightness.dark, KhushuColors.night);

  /// Disable component transitions as well as the app's appearance animation.
  static ThemeData withReducedMotion(ThemeData theme) => theme.copyWith(
    filledButtonTheme: FilledButtonThemeData(
      style: theme.filledButtonTheme.style!.copyWith(
        animationDuration: Duration.zero,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: theme.outlinedButtonTheme.style!.copyWith(
        animationDuration: Duration.zero,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: theme.textButtonTheme.style!.copyWith(
        animationDuration: Duration.zero,
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: theme.segmentedButtonTheme.style!.copyWith(
        animationDuration: Duration.zero,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: theme.iconButtonTheme.style!.copyWith(
        animationDuration: Duration.zero,
      ),
    ),
  );

  static ThemeData _build(Brightness brightness, KhushuColors colors) {
    const type = KhushuTypography.standard;
    final scheme = ColorScheme.fromSeed(
      seedColor: colors.actionPrimary,
      brightness: brightness,
      primary: colors.actionPrimary,
      onPrimary: colors.actionPrimaryText,
      primaryContainer: colors.accentSurface,
      onPrimaryContainer: colors.textPrimary,
      secondary: colors.textEmphasis,
      onSecondary: colors.actionPrimaryText,
      secondaryContainer: colors.accentSurface,
      onSecondaryContainer: colors.textPrimary,
      tertiary: colors.textEmphasis,
      onTertiary: colors.actionPrimaryText,
      tertiaryContainer: colors.accentSurface,
      onTertiaryContainer: colors.textPrimary,
      surface: colors.surface,
      onSurface: colors.textPrimary,
      // Small Material labels need a readable tone. The source's moss role
      // remains explicitly available as textSecondary in KhushuColors.
      onSurfaceVariant: colors.textPrimary,
      surfaceDim: colors.softBackground,
      surfaceBright: colors.surface,
      surfaceContainerLowest: colors.background,
      surfaceContainerLow: colors.surface,
      surfaceContainer: colors.surface,
      surfaceContainerHigh: colors.surface,
      surfaceContainerHighest: colors.accentSurface,
      inverseSurface: colors.focusSurface,
      onInverseSurface: colors.textOnFocus,
      inversePrimary: colors.accentOnFocus,
      outline: colors.textSecondary,
      outlineVariant: colors.divider,
      surfaceTint: Colors.transparent,
    );
    final textTheme = type.materialTextTheme.apply(
      bodyColor: colors.textPrimary,
      displayColor: colors.textPrimary,
    );
    const shape = RoundedRectangleBorder(borderRadius: KhushuRadii.button);
    final actionStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(
        Size(KhushuSpacing.touchMin, KhushuSpacing.touchMin),
      ),
      shape: const WidgetStatePropertyAll(shape),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(
          horizontal: KhushuSpacing.regularInset,
          vertical: KhushuSpacing.medium,
        ),
      ),
      textStyle: WidgetStatePropertyAll(
        type.label.copyWith(fontWeight: FontWeight.w700),
      ),
      animationDuration: KhushuMotion.state,
      tapTargetSize: MaterialTapTargetSize.padded,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: colors.background,
      textTheme: textTheme,
      dividerColor: colors.divider,
      focusColor: colors.focusRing.withValues(alpha: .20),
      extensions: [
        colors,
        type,
        brightness == Brightness.dark
            ? KhushuElevation.night
            : KhushuElevation.earthbound,
      ],
      appBarTheme: AppBarTheme(
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: type.wordmark.copyWith(color: colors.textPrimary),
      ),
      filledButtonTheme: FilledButtonThemeData(style: actionStyle),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: actionStyle.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? colors.textPrimary.withValues(alpha: .38)
                : colors.textPrimary,
          ),
          side: WidgetStatePropertyAll(BorderSide(color: colors.divider)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: actionStyle),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(
            Size(KhushuSpacing.touchMin, KhushuSpacing.touchMin),
          ),
          foregroundColor: WidgetStatePropertyAll(colors.textPrimary),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colors.divider,
        thickness: KhushuSpacing.hairline,
        space: KhushuSpacing.hairline,
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(borderRadius: KhushuRadii.focus),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: KhushuRadii.container,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: const RoundedRectangleBorder(
          borderRadius: KhushuRadii.container,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface,
        contentPadding: const EdgeInsets.all(KhushuSpacing.large),
        border: const OutlineInputBorder(borderRadius: KhushuRadii.button),
        enabledBorder: OutlineInputBorder(
          borderRadius: KhushuRadii.button,
          borderSide: BorderSide(color: colors.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: KhushuRadii.button,
          borderSide: BorderSide(color: colors.textEmphasis, width: 2),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: actionStyle.copyWith(
          padding: const WidgetStatePropertyAll(
            EdgeInsets.symmetric(
              horizontal: KhushuSpacing.small,
              vertical: KhushuSpacing.medium,
            ),
          ),
        ),
      ),
    );
  }
}
