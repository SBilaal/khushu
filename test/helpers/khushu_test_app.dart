import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/app/app.dart';
import 'package:khushu/app/appearance/appearance_repository.dart';
import 'package:khushu/features/onboarding/onboarding_repository.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/presentation/plan_providers.dart';
import 'package:khushu/features/schedule/domain/city_record.dart';
import 'package:khushu/features/schedule/domain/ports.dart';
import 'package:khushu/features/schedule/presentation/schedule_providers.dart';

import '../features/plan/fakes.dart';
import '../features/schedule/fakes.dart';

const testCities = [
  CityRecord(
    id: 2643743,
    name: 'London',
    asciiName: 'London',
    region: 'England',
    country: 'United Kingdom',
    countryCode: 'GB',
    latitude: 51.50853,
    longitude: -0.12574,
    timeZone: 'Europe/London',
    population: 8961989,
  ),
  CityRecord(
    id: 6058560,
    name: 'London',
    asciiName: 'London',
    region: 'Ontario',
    country: 'Canada',
    countryCode: 'CA',
    latitude: 42.98339,
    longitude: -81.23304,
    timeZone: 'America/Toronto',
    population: 422324,
  ),
];

/// Keeps the appearance choice in memory and records each save.
final class InMemoryAppearanceRepository implements AppearanceRepository {
  InMemoryAppearanceRepository([this.saved]);

  ThemeMode? saved;

  @override
  Future<ThemeMode?> load() async => saved;

  @override
  Future<void> save(ThemeMode mode) async => saved = mode;
}

/// Keeps the onboarding flags in memory. Seen by default, so tests that
/// aren't about onboarding start where they always have.
final class InMemoryOnboardingRepository implements OnboardingRepository {
  InMemoryOnboardingRepository({this.introSeen = true, this.tourSeen = true});

  bool introSeen;
  bool tourSeen;

  @override
  Future<OnboardingState> load() async =>
      (introSeen: introSeen, tourSeen: tourSeen);

  @override
  Future<void> markIntroSeen() async => introSeen = true;

  @override
  Future<void> setTourSeen(bool seen) async => tourSeen = seen;
}

/// A fixed instant: 09:00 UTC on Sunday 15 November 2026.
final testNow = DateTime.utc(2026, 11, 15, 9);

/// The app with local storage, the city list and the clock replaced by
/// controlled test versions. Calculation and time zones stay real.
Widget khushuTestApp({
  PrayerTimesProfileRepository? repository,
  CityDirectory? directory,
  InMemoryPlanStore? planStore,
  FakeReminderScheduler? reminders,
  FakeStrictLock? strictLock,
  FakeSilenceControl? silence,
  InMemorySilenceSettingsRepository? silenceSettings,
  AppearanceRepository? appearance,
  NotificationWordingRepository? wording,
  OnboardingRepository? onboarding,
  DateTime? now,
  DateTime Function()? clock,
  ThemeMode themeMode = ThemeMode.light,
}) {
  final plans = planStore ?? InMemoryPlanStore();
  return ProviderScope(
    overrides: [
      profileRepositoryProvider.overrideWithValue(
        repository ?? InMemoryProfileRepository(),
      ),
      cityDirectoryProvider.overrideWithValue(
        directory ?? const ListCityDirectory(testCities),
      ),
      clockProvider.overrideWithValue(clock ?? () => now ?? testNow),
      actionPlanRepositoryProvider.overrideWithValue(plans),
      occurrenceStoreProvider.overrideWithValue(plans),
      reminderSchedulerProvider.overrideWithValue(
        reminders ?? FakeReminderScheduler(),
      ),
      strictLockProvider.overrideWithValue(
        // A fresh phone: Khushu' is not a Device Admin until the user says so.
        strictLock ?? (FakeStrictLock()..adminActive = false),
      ),
      // A fresh phone: no Do Not Disturb access until the user gives it.
      silenceControlProvider.overrideWithValue(
        silence ?? (FakeSilenceControl()..access = false),
      ),
      silenceSettingsRepositoryProvider.overrideWithValue(
        silenceSettings ?? InMemorySilenceSettingsRepository(),
      ),
      appearanceRepositoryProvider.overrideWithValue(
        appearance ?? InMemoryAppearanceRepository(),
      ),
      notificationWordingRepositoryProvider.overrideWithValue(
        wording ?? InMemoryNotificationWordingRepository(),
      ),
      onboardingRepositoryProvider.overrideWithValue(
        onboarding ?? InMemoryOnboardingRepository(),
      ),
    ],
    child: KhushuApp(themeMode: themeMode),
  );
}

/// Pumps [khushuTestApp] and lets the saved schedule finish loading.
Future<void> pumpKhushu(
  WidgetTester tester, {
  PrayerTimesProfileRepository? repository,
  InMemoryPlanStore? planStore,
  FakeReminderScheduler? reminders,
  FakeStrictLock? strictLock,
  FakeSilenceControl? silence,
  InMemorySilenceSettingsRepository? silenceSettings,
  AppearanceRepository? appearance,
  NotificationWordingRepository? wording,
  OnboardingRepository? onboarding,
  DateTime? now,
  DateTime Function()? clock,
  ThemeMode themeMode = ThemeMode.light,
}) async {
  await tester.pumpWidget(
    khushuTestApp(
      repository: repository,
      planStore: planStore,
      reminders: reminders,
      strictLock: strictLock,
      silence: silence,
      silenceSettings: silenceSettings,
      appearance: appearance,
      wording: wording,
      onboarding: onboarding,
      now: now,
      clock: clock,
      themeMode: themeMode,
    ),
  );
  await tester.pump();
}
