import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/prayer_schedule_service.dart';
import '../data/adhan_prayer_times_calculator.dart';
import '../data/bundled_city_directory.dart';
import '../data/iana_zone_converter.dart';
import '../domain/ports.dart';

/// Wiring only: adapters are chosen here and overridden in tests. Rules
/// live in the domain and application layers.
const cityDirectoryAsset = 'assets/data/cities15000.tsv';

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final zoneConverterProvider = Provider<ZoneConverter>(
  (ref) => IanaZoneConverter(),
);

final calculatorProvider = Provider<PrayerTimesCalculator>(
  (ref) => const AdhanPrayerTimesCalculator(),
);

final cityDirectoryProvider = Provider<CityDirectory>(
  (ref) =>
      BundledCityDirectory(() => rootBundle.loadString(cityDirectoryAsset)),
);

/// Overridden at startup with the encrypted database repository.
final profileRepositoryProvider = Provider<PrayerTimesProfileRepository>(
  (ref) => throw StateError(
    'profileRepositoryProvider must be overridden when the app starts.',
  ),
);

final scheduleServiceProvider = Provider<PrayerScheduleService>(
  (ref) => PrayerScheduleService(
    calculator: ref.watch(calculatorProvider),
    repository: ref.watch(profileRepositoryProvider),
    zones: ref.watch(zoneConverterProvider),
    clock: ref.watch(clockProvider),
  ),
);

/// The saved profile with today's schedule, or null before setup.
final todayScheduleProvider = FutureProvider<TodaySchedule?>(
  (ref) => ref.watch(scheduleServiceProvider).loadToday(),
  retry: (retryCount, error) => null,
);
