import '../domain/calculation_settings.dart';
import '../domain/daily_schedule.dart';
import '../domain/ports.dart';
import '../domain/prayer_times_profile.dart';
import '../domain/schedule_location.dart';

/// A saved profile together with the schedule for its current local day.
typedef TodaySchedule = ({PrayerTimesProfile profile, DailySchedule schedule});

/// Application flow from a chosen place and settings to a saved profile and
/// today's schedule. Plain Dart: no Flutter, storage or engine details.
final class PrayerScheduleService {
  PrayerScheduleService({
    required PrayerTimesCalculator calculator,
    required PrayerTimesProfileRepository repository,
    required ZoneConverter zones,
    required DateTime Function() clock,
  }) : _calculator = calculator,
       _repository = repository,
       _zones = zones,
       _clock = clock;

  final PrayerTimesCalculator _calculator;
  final PrayerTimesProfileRepository _repository;
  final ZoneConverter _zones;
  final DateTime Function() _clock;

  /// A profile capturing every calculation input, including the numeric
  /// values [settings] resolve to today and the engine version.
  PrayerTimesProfile buildProfile({
    required ScheduleLocation location,
    required String timeZone,
    required CalculationSettings settings,
  }) => PrayerTimesProfile(
    location: location,
    timeZone: timeZone,
    settings: settings,
    resolved: _calculator.resolve(settings),
    engine: _calculator.engine,
  );

  /// [profile] with new settings; location and time zone are unchanged.
  PrayerTimesProfile withSettings(
    PrayerTimesProfile profile,
    CalculationSettings settings,
  ) => buildProfile(
    location: profile.location,
    timeZone: profile.timeZone,
    settings: settings,
  );

  Future<TodaySchedule> save(PrayerTimesProfile profile) async {
    await _repository.save(profile);
    return (profile: profile, schedule: scheduleForToday(profile));
  }

  /// The saved profile and today's schedule, or null before setup.
  Future<TodaySchedule?> loadToday() async {
    final profile = await _repository.load();
    if (profile == null) return null;
    return (profile: profile, schedule: scheduleForToday(profile));
  }

  DailySchedule scheduleForToday(PrayerTimesProfile profile) => _calculator
      .calculate(profile, _zones.localDate(profile.timeZone, _clock()));
}
