import 'calculation_settings.dart';
import 'city_record.dart';
import 'daily_schedule.dart';
import 'prayer_times_profile.dart';

/// Searches the offline city directory.
abstract interface class CityDirectory {
  /// Cities matching [query], most relevant first. An empty query returns
  /// nothing.
  Future<List<CityRecord>> search(String query, {int limit = 20});
}

/// Wraps the offline calculation engine.
abstract interface class PrayerTimesCalculator {
  CalculationEngine get engine;

  /// The numeric parameters [settings] currently resolve to.
  ResolvedCalculationParameters resolve(CalculationSettings settings);

  /// Times for [date] in the profile's location, using only the values
  /// stored in [profile].
  DailySchedule calculate(PrayerTimesProfile profile, LocalDate date);
}

/// Persists the single active profile on this device.
abstract interface class PrayerTimesProfileRepository {
  Future<PrayerTimesProfile?> load();

  Future<void> save(PrayerTimesProfile profile);
}

/// Converts instants into wall-clock values for IANA time zones.
abstract interface class ZoneConverter {
  /// The calendar date at [instant] in [timeZone].
  LocalDate localDate(String timeZone, DateTime instant);

  /// The wall-clock reading of [instant] in [timeZone]. The result's own
  /// time-zone field is not meaningful; read only its date and time parts.
  DateTime wallClock(String timeZone, DateTime instant);

  /// The UTC instant when clocks in [timeZone] read [hour]:[minute] on
  /// [date]. A time skipped by a daylight-saving change moves later by the
  /// length of the gap (01:30 in a 01:00–02:00 gap becomes 02:30).
  DateTime instantAt(String timeZone, LocalDate date, int hour, int minute);
}
