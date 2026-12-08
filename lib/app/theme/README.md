# Khushu theme system

The current visual reference is the design-system bundle and HTML mockups in `/Users/user/Documents/Khushu'`. These supersede the older repository guideline.

## How values reach a screen

`KhushuPalette` → `KhushuColors` → `ThemeData` / theme extensions → widgets.

The palette names raw pigments, such as forest or sage. Semantic roles name their job, such as primary action or focus surface. A screen uses the job, so changing appearance changes its colours without branching inside that screen.

```dart
final colors = context.khushuColors;
final type = context.khushuType;

Container(
  padding: const EdgeInsets.all(KhushuSpacing.xLarge),
  decoration: BoxDecoration(
    color: colors.focusSurface,
    borderRadius: KhushuRadii.focus,
  ),
  child: Text(
    'A pause with purpose.',
    style: type.displayPrayer.copyWith(color: colors.textOnFocus),
  ),
);
```

Import the corresponding theme files to use those context extensions. Ordinary widgets need less code: a `Scaffold` inherits its background; `FilledButton` inherits the primary colour pair, label styling, shape and minimum touch size.

## Responsibilities

| File | Responsibility |
| --- | --- |
| `khushu_palette.dart` | Raw brand anchors and tonal extensions |
| `khushu_colors.dart` | Semantic Earthbound/Night values, including shared arrival roles |
| `khushu_typography.dart` | Named display/body/label/metadata styles and Material type mapping |
| `khushu_layout.dart` | Shared spacing, insets, radii and motion timings |
| `khushu_elevation.dart` | Optional, immutable focus/sheet/chip shadows |
| `khushu_theme.dart` | Builds Material themes and registers extensions/component defaults |
| `khushu_font_licenses.dart` | Adds bundled font licences to Flutter's licence registry |

## ThemeData and ThemeExtension

Use ThemeData for roles Flutter already understands: primary/onPrimary, surface/onSurface, TextTheme, buttons, dividers, inputs and app bars. Use a ThemeExtension for Khushu roles Material does not name, such as focus surfaces, arrival tones, displayPrayer or sheet shadows. `copyWith` returns a modified value without mutating the original. `lerp` interpolates values during a theme transition. Context convenience getters retrieve the extensions installed by KhushuApp; they require a descendant context.

Spacing and radii are constants because they remain the same in both appearances. Shadows use an extension because Night has a different sheet treatment. Ordinary lists remain flat; opt into `context.khushuElevation.focus` only when attention warrants it.

## Typography and fonts

Literata carries expressive titles, Plus Jakarta Sans carries ordinary UI and actions, and DM Mono carries factual metadata. Flutter's `TextStyle.height` is a multiplier: a 16 px font with 24 px line height uses `24 / 16`. CSS tracking in em becomes logical pixels: `-.035 * fontSize`. Styles preserve system text scaling; scrollable surfaces reflow at larger sizes.

All fonts and OFL licences are local assets. `assets/fonts/README.md` records the upstream revision and checksums. Variable files are registered at each used weight, including Literata italics. This changes appearance without adding runtime network requests or a font package.

## Appearance and accessibility

KhushuApp defaults to Earthbound; the preview's selection changes the app's in-memory ThemeMode. Night is explicitly mapped, not computed by inverting light. Preference persistence is outside this foundation ticket. The app listens for accessibility-setting changes and disables theme/button transitions when reduced motion is requested.

The bundle's moss secondary text measures about 3.11:1 on paper, below 4.5:1 for small text. The token is retained for explicit uses that satisfy contrast requirements, but standard Material labels use pine. Custom widgets use `textSupport` for small supporting text: pine in Earthbound and sage-pale in Night.

## Shared widgets

`lib/app/widgets/` translates the Design System primitives (wordmark, orbit, status mark, next-prayer card, prayer row, section heading, settings row, segmented picker, eyebrow). Import `widgets.dart`. They take plain values and semantic roles only, so screens map domain state, such as a check-in status, to their inputs. Every interactive primitive keeps a 48 px touch target and reflows at large text sizes. Primary text and action pairs exceed 4.5:1. Material's semantic error roles remain the fallback because the source danger token is explicitly provisional; never use brand green for errors.

## Verification

`flutter test` checks both appearances, real button rendering, font/style mappings, interpolation, shadow immutability, default appearance, reduced motion, navigation, and a scrolling preview at 2× text size. `flutter analyze` and `flutter build web` check the implementation and asset packaging. In the running app, use the palette icon to open the specimen and switch Earthbound/Night. Native-device visual validation remains a separate final check.
