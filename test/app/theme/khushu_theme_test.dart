import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/theme/khushu_theme.dart';
import 'package:khushu/app/theme/khushu_colors.dart';
import 'package:khushu/app/theme/khushu_typography.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_elevation.dart';

void main() {
  for (final night in [false, true]) {
    final name = night ? 'Night' : 'Earthbound';
    test('$name exposes semantic surfaces, text and arrival roles', () {
      final theme = night
          ? KhushuTheme.nightTheme
          : KhushuTheme.earthboundTheme;
      final colors = theme.extension<KhushuColors>()!;
      expect(theme.brightness, night ? Brightness.dark : Brightness.light);
      expect(
        theme.scaffoldBackgroundColor,
        Color(night ? 0xFF1F342D : 0xFFDAD7CD),
      );
      expect(theme.colorScheme.surface, Color(night ? 0xFF2D473C : 0xFFE7E5DD));
      expect(colors.focusSurface, Color(night ? 0xFF172A24 : 0xFF344E41));
      expect(colors.textPrimary, Color(night ? 0xFFDAD7CD : 0xFF344E41));
      expect(colors.textSecondary, Color(night ? 0xFFBDC8AD : 0xFF588157));
      // Small supporting text must stay AA-readable: pine, not moss, on paper.
      expect(colors.textSupport, Color(night ? 0xFFBDC8AD : 0xFF344E41));
      expect(
        colors.divider,
        Color(
          night ? 0xFFDAD7CD : 0xFF344E41,
        ).withValues(alpha: night ? .16 : .18),
      );
      expect(colors.arrivalBackground, const Color(0xFF172A24));
      expect(colors.arrivalText, const Color(0xFFDAD7CD));
      expect(colors.arrivalAction, const Color(0xFFA3B18A));
      expect(colors.arrivalActionText, const Color(0xFF1F342D));
    });

    testWidgets(
      '$name primary actions inherit colours, radius and touch height',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: night ? KhushuTheme.nightTheme : KhushuTheme.earthboundTheme,
            home: Scaffold(
              body: FilledButton(
                onPressed: () {},
                child: const Text('Primary action'),
              ),
            ),
          ),
        );
        final surface = tester.widget<Material>(
          find.descendant(
            of: find.byType(FilledButton),
            matching: find.byType(Material),
          ),
        );
        expect(surface.color, Color(night ? 0xFFA3B18A : 0xFF3A5A40));
        expect(
          (surface.shape! as RoundedRectangleBorder).borderRadius,
          BorderRadius.circular(8),
        );
        expect(
          tester.getSize(find.byType(FilledButton)).height,
          greaterThanOrEqualTo(48),
        );
        final context = tester.element(find.text('Primary action'));
        expect(
          DefaultTextStyle.of(context).style.color,
          Color(night ? 0xFF1F342D : 0xFFFFFFFF),
        );
      },
    );
  }

  test('named typography preserves source families and line heights', () {
    final type = KhushuTheme.earthboundTheme.extension<KhushuTypography>()!;
    expect(type.displayWelcome.fontFamily, 'Literata');
    expect(type.displayWelcome.fontSize, 32);
    expect(type.displayWelcome.height, 36 / 32);
    expect(type.displayWelcome.letterSpacing, -0.035 * 32);
    expect(type.body.fontFamily, 'Plus Jakarta Sans');
    expect(type.body.fontSize, 14);
    expect(type.body.height, 20 / 14);
    expect(type.meta.fontFamily, 'DM Mono');
    expect(type.meta.fontSize, 11);
    expect(type.wordmark.fontWeight, FontWeight.w600);
  });

  test('theme extensions interpolate for appearance transitions', () {
    final light = KhushuTheme.earthboundTheme;
    final dark = KhushuTheme.nightTheme;
    final halfway = ThemeData.lerp(light, dark, .5);
    expect(
      halfway.extension<KhushuColors>()!.focusSurface,
      Color.lerp(const Color(0xFF344E41), const Color(0xFF172A24), .5),
    );
    final elevation = halfway.extension<KhushuElevation>()!;
    expect(
      elevation.sheet,
      BoxShadow.lerpList(
        light.extension<KhushuElevation>()!.sheet,
        dark.extension<KhushuElevation>()!.sheet,
        .5,
      ),
    );
    expect(halfway.extension<KhushuTypography>()!.body.fontSize, 14);
  });

  for (final (width, inset) in [(320.0, 16.0), (359.0, 16.0), (360.0, 20.0)]) {
    testWidgets('page inset is $inset at width $width', (tester) async {
      late double read;
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(width, 800)),
          child: Builder(
            builder: (context) {
              read = context.pageInset;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(read, inset);
    });
  }

  test('layout and reduced-motion values are reusable', () {
    expect(KhushuSpacing.regularInset, 20);
    expect(KhushuSpacing.sectionGap, 24);
    expect(KhushuRadii.focus, BorderRadius.circular(12));
    expect(KhushuMotion.appearanceDuration(reduceMotion: true), Duration.zero);
    expect(
      KhushuMotion.appearanceDuration(reduceMotion: false),
      const Duration(milliseconds: 420),
    );
  });
  test('shadow roles cannot be mutated by a consuming screen', () {
    final source = <BoxShadow>[const BoxShadow(blurRadius: 10)];
    final shadows = KhushuElevation(
      focus: source,
      sheet: const [],
      selectedChip: const [],
    );
    source.clear();
    expect(shadows.focus, hasLength(1));
    expect(() => shadows.focus.clear(), throwsUnsupportedError);
  });
}
