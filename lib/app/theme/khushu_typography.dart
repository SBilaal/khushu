import 'package:flutter/material.dart';

/// Named styles from the current design bundle. Height is line-height / size.
@immutable
class KhushuTypography extends ThemeExtension<KhushuTypography> {
  const KhushuTypography({
    required this.displayArrival,
    required this.displayArrivalLarge,
    required this.displayWelcome,
    required this.displayPrayer,
    required this.titleSection,
    required this.bodyLarge,
    required this.body,
    required this.label,
    required this.meta,
    required this.eyebrow,
    required this.wordmark,
  });

  final TextStyle displayArrival;
  final TextStyle displayArrivalLarge;
  final TextStyle displayWelcome;
  final TextStyle displayPrayer;
  final TextStyle titleSection;
  final TextStyle bodyLarge;
  final TextStyle body;
  final TextStyle label;
  final TextStyle meta;
  final TextStyle eyebrow;
  final TextStyle wordmark;

  static const standard = KhushuTypography(
    displayArrival: TextStyle(
      fontFamily: 'Literata',
      fontSize: 40,
      height: 44 / 40,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.035 * 40,
    ),
    displayArrivalLarge: TextStyle(
      fontFamily: 'Literata',
      fontSize: 48,
      height: 52 / 48,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.035 * 48,
    ),
    displayWelcome: TextStyle(
      fontFamily: 'Literata',
      fontSize: 32,
      height: 36 / 32,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.035 * 32,
    ),
    displayPrayer: TextStyle(
      fontFamily: 'Literata',
      fontSize: 30,
      height: 34 / 30,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.035 * 30,
    ),
    titleSection: TextStyle(
      fontFamily: 'Literata',
      fontSize: 22,
      height: 26 / 22,
      fontWeight: FontWeight.w500,
      letterSpacing: -0.03 * 22,
    ),
    bodyLarge: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      // The sans lacks ʿ (U+02BF), as in Shafiʿi; Literata has it.
      fontFamilyFallback: ['Literata'],
      fontSize: 16,
      height: 24 / 16,
      fontWeight: FontWeight.w400,
      letterSpacing: 0 * 16,
    ),
    body: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      // The sans lacks ʿ (U+02BF), as in Shafiʿi; Literata has it.
      fontFamilyFallback: ['Literata'],
      fontSize: 14,
      height: 20 / 14,
      fontWeight: FontWeight.w400,
      letterSpacing: 0 * 14,
    ),
    label: TextStyle(
      fontFamily: 'Plus Jakarta Sans',
      // The sans lacks ʿ (U+02BF), as in Shafiʿi; Literata has it.
      fontFamilyFallback: ['Literata'],
      fontSize: 12,
      height: 16 / 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0 * 12,
    ),
    meta: TextStyle(
      fontFamily: 'DM Mono',
      fontFamilyFallback: ['Literata'],
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0 * 11,
    ),
    eyebrow: TextStyle(
      fontFamily: 'DM Mono',
      fontFamilyFallback: ['Literata'],
      fontSize: 11,
      height: 16 / 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.07 * 11,
    ),
    wordmark: TextStyle(
      fontFamily: 'Literata',
      fontSize: 20,
      height: 24 / 20,
      fontWeight: FontWeight.w600,
      letterSpacing: -0.06 * 20,
    ),
  );

  TextTheme get materialTextTheme => TextTheme(
    displayLarge: displayArrivalLarge,
    displayMedium: displayArrival,
    displaySmall: displayWelcome,
    headlineLarge: displayWelcome,
    headlineMedium: displayPrayer,
    headlineSmall: titleSection,
    titleLarge: titleSection,
    titleMedium: bodyLarge.copyWith(fontWeight: FontWeight.w600),
    titleSmall: body.copyWith(fontWeight: FontWeight.w600),
    bodyLarge: bodyLarge,
    bodyMedium: body,
    bodySmall: body,
    labelLarge: label,
    labelMedium: label,
    labelSmall: meta,
  );

  @override
  KhushuTypography copyWith({
    TextStyle? displayArrival,
    TextStyle? displayArrivalLarge,
    TextStyle? displayWelcome,
    TextStyle? displayPrayer,
    TextStyle? titleSection,
    TextStyle? bodyLarge,
    TextStyle? body,
    TextStyle? label,
    TextStyle? meta,
    TextStyle? eyebrow,
    TextStyle? wordmark,
  }) => KhushuTypography(
    displayArrival: displayArrival ?? this.displayArrival,
    displayArrivalLarge: displayArrivalLarge ?? this.displayArrivalLarge,
    displayWelcome: displayWelcome ?? this.displayWelcome,
    displayPrayer: displayPrayer ?? this.displayPrayer,
    titleSection: titleSection ?? this.titleSection,
    bodyLarge: bodyLarge ?? this.bodyLarge,
    body: body ?? this.body,
    label: label ?? this.label,
    meta: meta ?? this.meta,
    eyebrow: eyebrow ?? this.eyebrow,
    wordmark: wordmark ?? this.wordmark,
  );

  @override
  KhushuTypography lerp(covariant KhushuTypography? other, double t) {
    if (other == null) return this;
    return KhushuTypography(
      displayArrival: TextStyle.lerp(displayArrival, other.displayArrival, t)!,
      displayArrivalLarge: TextStyle.lerp(
        displayArrivalLarge,
        other.displayArrivalLarge,
        t,
      )!,
      displayWelcome: TextStyle.lerp(displayWelcome, other.displayWelcome, t)!,
      displayPrayer: TextStyle.lerp(displayPrayer, other.displayPrayer, t)!,
      titleSection: TextStyle.lerp(titleSection, other.titleSection, t)!,
      bodyLarge: TextStyle.lerp(bodyLarge, other.bodyLarge, t)!,
      body: TextStyle.lerp(body, other.body, t)!,
      label: TextStyle.lerp(label, other.label, t)!,
      meta: TextStyle.lerp(meta, other.meta, t)!,
      eyebrow: TextStyle.lerp(eyebrow, other.eyebrow, t)!,
      wordmark: TextStyle.lerp(wordmark, other.wordmark, t)!,
    );
  }
}

extension KhushuTypographyContext on BuildContext {
  KhushuTypography get khushuType =>
      Theme.of(this).extension<KhushuTypography>()!;
}
