import 'package:flutter/material.dart';
import 'package:khushu/app/theme/khushu_theme.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/screens/today_screen.dart';
import 'package:khushu/app/screens/theme_preview_screen.dart';
import 'package:khushu/features/schedule/presentation/city_search_screen.dart';

class KhushuApp extends StatefulWidget {
  const KhushuApp({super.key, this.themeMode = ThemeMode.light});

  final ThemeMode themeMode;

  @override
  State<KhushuApp> createState() => _KhushuAppState();
}

class _KhushuAppState extends State<KhushuApp> with WidgetsBindingObserver {
  late ThemeMode _themeMode = widget.themeMode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  void didUpdateWidget(covariant KhushuApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeMode != widget.themeMode) _themeMode = widget.themeMode;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ??
        WidgetsBinding
            .instance
            .platformDispatcher
            .accessibilityFeatures
            .disableAnimations;
    return MaterialApp(
      title: 'khushu\'',
      debugShowCheckedModeBanner: false,
      theme: reduceMotion
          ? KhushuTheme.withReducedMotion(KhushuTheme.earthboundTheme)
          : KhushuTheme.earthboundTheme,
      darkTheme: reduceMotion
          ? KhushuTheme.withReducedMotion(KhushuTheme.nightTheme)
          : KhushuTheme.nightTheme,
      themeMode: _themeMode,
      themeAnimationDuration: KhushuMotion.appearanceDuration(
        reduceMotion: reduceMotion,
      ),
      themeAnimationCurve: KhushuMotion.curve,
      initialRoute: '/',
      routes: {
        '/': (_) => const TodayScreen(),
        '/choose-city': (_) => const CitySearchScreen(),
        '/preview': (_) => ThemePreviewScreen(
          onThemeChanged: (mode) => setState(() => _themeMode = mode),
        ),
      },
    );
  }
}
