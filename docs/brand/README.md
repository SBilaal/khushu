# khushu' icon kit — "The five · sujūd"

Five points as one person in sujūd, bowing toward the name: toes, knees and forehead on one
ground line, hips highest. Only the head carries colour: the one point you arrive at.

## Colours
| Use | Figure | Head | Background |
|---|---|---|---|
| On light | Pine #344E41 | Moss #588157 | Paper #DAD7CD |
| On dark (default app icon) | Paper #DAD7CD | Sage #A3B18A | Night #1F342D |
| Monochrome | one colour | same | — |

Moss is used for the head on light grounds because Forest #3A5A40 is too close to Pine to read as a separate colour.

## What's here (docs/brand)
- `svg/symbol/` master symbol (on light, on dark, mono pine/paper/white) and the *extended* master
  with the faint spine and ground lines, for large editorial use only (never in icons).
- `svg/lockup/`, `png/lockup/` symbol + `khushu'` in Literata 500, outlined. The figure's ground sits on the text baseline.
- `svg/app-icon/`, `google-play/` full-square icon art; Play icon 512 × 512 (dark default, `-light` alternate).
- `splash/`, `svg/splash/` Android 12+ splash icon art (288 dp canvas, inside the 192 dp circle).
- `svg/android-adaptive/`, `svg/notification/` reference SVGs for the shipped Android layers.
- `preview-contact-sheet.png` everything at a glance.

## Where it's wired in the app
- Android launcher: `res/mipmap-anydpi-v26/ic_launcher.xml` (background colour, `drawable/ic_launcher_foreground.xml`,
  `drawable/ic_launcher_monochrome.xml`), legacy `mipmap-*/ic_launcher*.png`.
- Android splash: `values-v31` / `values-night-v31` LaunchTheme (`windowSplashScreenAnimatedIcon` = `drawable/splash_icon`,
  background `@color/splash_background`), and `drawable-v23/launch_background.xml` for older versions.
- Notifications: `drawable/ic_stat_khushu.xml`, set in `local_notification_scheduler.dart`; kept from resource
  shrinking by `res/raw/keep.xml`.
- iOS: `ios/Runner/Assets.xcassets/AppIcon.appiconset` (all sizes from the 1024 art, no alpha).

## Rules
- No text on the icon. Clear space around the symbol: at least the head's diameter.
- Don't add a sixth point, outlines, gradients or shadows; don't recolour the body points.
- Minimum size: 16 px for the symbol, 24 dp for the notification glyph.

Wordmark font: Literata (SIL Open Font License).
