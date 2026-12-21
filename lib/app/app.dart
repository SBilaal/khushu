import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:khushu/app/appearance/appearance_repository.dart';
import 'package:khushu/app/screens/settings_screen.dart';
import 'package:khushu/app/screens/theme_preview_screen.dart';
import 'package:khushu/app/screens/today_screen.dart';
import 'package:khushu/app/theme/khushu_layout.dart';
import 'package:khushu/app/theme/khushu_theme.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/presentation/arrival_screen.dart';
import 'package:khushu/features/plan/presentation/history_screen.dart';
import 'package:khushu/features/plan/presentation/plan_providers.dart';
import 'package:khushu/features/plan/presentation/plan_screen.dart';
import 'package:khushu/features/schedule/presentation/city_search_screen.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';

class KhushuApp extends ConsumerStatefulWidget {
  const KhushuApp({super.key, this.themeMode = ThemeMode.light});

  final ThemeMode themeMode;

  @override
  ConsumerState<KhushuApp> createState() => _KhushuAppState();
}

class _KhushuAppState extends ConsumerState<KhushuApp>
    with WidgetsBindingObserver {
  final _navigatorKey = GlobalKey<NavigatorState>();
  late ThemeMode _themeMode = widget.themeMode;
  StreamSubscription<ReminderResponse>? _responsesSub;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _responsesSub = ref
        .read(reminderSchedulerProvider)
        .responses
        .listen(_handleReminderResponse);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkLaunchNotification();
    });
  }

  @override
  void dispose() {
    _responsesSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAccessibilityFeatures() => setState(() {});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The day, time zone or notification permission may have changed while
    // Khushu' was away; reloading Today rebuilds the reminders too.
    if (state == AppLifecycleState.resumed) {
      ref.invalidate(todayScheduleProvider);
      ref.invalidate(planStatusProvider);
      ref.invalidate(habitHistoryProvider);
    }
  }

  @override
  void didUpdateWidget(covariant KhushuApp oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.themeMode != widget.themeMode) _themeMode = widget.themeMode;
  }

  Future<void> _checkLaunchNotification() async {
    final response = await ref.read(reminderSchedulerProvider).launchResponse();
    if (!mounted || response == null) return;
    await _handleReminderResponse(response);
  }

  Future<void> _handleReminderResponse(ReminderResponse response) async {
    final action = response.action;
    if (action == null) {
      _navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ArrivalScreen(occurrenceId: response.payload.occurrenceId),
        ),
      );
      return;
    }
    await ref
        .read(planCoordinatorProvider)
        .handleArrivalAction(
          occurrenceId: response.payload.occurrenceId,
          action: action,
          idempotencyKey: response.payload.idempotencyKeyFor(action),
        );
    if (!mounted) return;
    invalidatePlanAndHistory(ref, response.payload.occurrenceId);
  }

  /// Applies a new appearance now and remembers it for the next launch. If
  /// saving fails the choice still holds for this session.
  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    ref.read(appearanceRepositoryProvider).save(mode).catchError((Object _) {});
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
      navigatorKey: _navigatorKey,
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
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final gutter = KhushuSpacing.wideGutter(media.size.width);
        if (gutter == 0) return child!;
        EdgeInsets widen(EdgeInsets insets) => insets.copyWith(
          left: insets.left + gutter,
          right: insets.right + gutter,
        );
        return MediaQuery(
          data: media.copyWith(
            padding: widen(media.padding),
            viewPadding: widen(media.viewPadding),
          ),
          child: child!,
        );
      },
      initialRoute: '/',
      routes: {
        '/': (_) => const TodayScreen(),
        '/choose-city': (_) => const CitySearchScreen(),
        '/setup': (_) => CitySearchScreen(
          nextStep: (today) => PlanScreen(today: today, onboarding: true),
        ),
        '/history': (_) => const HistoryScreen(),
        '/settings': (_) => SettingsScreen(onThemeChanged: _setThemeMode),
        '/preview': (_) => ThemePreviewScreen(onThemeChanged: _setThemeMode),
      },
    );
  }
}
