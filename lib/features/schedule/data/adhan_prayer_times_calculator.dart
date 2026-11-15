import 'package:adhan_dart/adhan_dart.dart' as adhan;

import '../domain/calculation_settings.dart';
import '../domain/daily_schedule.dart';
import '../domain/ports.dart';
import '../domain/prayer_times_profile.dart';

/// Offline calculation backed by a pinned `adhan_dart` release.
final class AdhanPrayerTimesCalculator implements PrayerTimesCalculator {
  const AdhanPrayerTimesCalculator();

  /// Must match the exact `adhan_dart` version pinned in `pubspec.yaml`;
  /// a test enforces this.
  static const engineVersion = '2.0.1';

  /// Days without sunrise or sunset borrow the nearest day that has both.
  static const _polarResolution = adhan.PolarCircleResolution.aqrabYaum;

  @override
  CalculationEngine get engine =>
      const CalculationEngine(name: 'adhan_dart', version: engineVersion);

  @override
  ResolvedCalculationParameters resolve(CalculationSettings settings) {
    final preset = _preset(settings.method);
    return ResolvedCalculationParameters(
      fajrAngle: preset.fajrAngle,
      ishaAngle: preset.ishaAngle,
      ishaIntervalMinutes: preset.ishaInterval ?? 0,
      maghribAngle: preset.maghribAngle,
      polarResolution: _polarResolution.name,
      methodAdjustmentMinutes: {
        for (final time in DailyTime.values)
          time: preset.methodAdjustments[_prayer(time)] ?? 0,
      },
    );
  }

  @override
  DailySchedule calculate(PrayerTimesProfile profile, LocalDate date) {
    final settings = profile.settings;
    final resolved = profile.resolved;
    final parameters = adhan.CalculationParameters(
      method: adhan.CalculationMethod.values.byName(settings.method.name),
      fajrAngle: resolved.fajrAngle,
      ishaAngle: resolved.ishaAngle,
      ishaInterval: resolved.ishaIntervalMinutes,
      maghribAngle: resolved.maghribAngle,
      madhab: switch (settings.madhhab) {
        AsrMadhhab.standard => adhan.Madhab.shafi,
        AsrMadhhab.hanafi => adhan.Madhab.hanafi,
      },
      highLatitudeRule: adhan.HighLatitudeRule.values.byName(
        settings.highLatitude.name,
      ),
      rounding: adhan.Rounding.values.byName(settings.rounding.name),
      polarCircleResolution: adhan.PolarCircleResolution.values.byName(
        resolved.polarResolution,
      ),
      adjustments: {
        for (final time in DailyTime.values)
          _prayer(time): settings.offsetMinutes[time]!,
      },
      methodAdjustments: {
        for (final time in DailyTime.values)
          _prayer(time): resolved.methodAdjustmentMinutes[time]!,
      },
    );
    final times = adhan.PrayerTimes(
      coordinates: adhan.Coordinates(
        profile.location.latitude,
        profile.location.longitude,
      ),
      date: DateTime.utc(date.year, date.month, date.day),
      calculationParameters: parameters,
      precision: settings.rounding == TimeRounding.none,
    );
    return DailySchedule(
      date: date,
      timeZone: profile.timeZone,
      times: {
        DailyTime.fajr: times.fajr.toUtc(),
        DailyTime.sunrise: times.sunrise.toUtc(),
        DailyTime.dhuhr: times.dhuhr.toUtc(),
        DailyTime.asr: times.asr.toUtc(),
        DailyTime.maghrib: times.maghrib.toUtc(),
        DailyTime.isha: times.isha.toUtc(),
      },
    );
  }

  static adhan.Prayer _prayer(DailyTime time) =>
      adhan.Prayer.values.byName(time.name);

  static adhan.CalculationParameters _preset(
    CalculationMethodId method,
  ) => switch (method) {
    CalculationMethodId.muslimWorldLeague =>
      adhan.CalculationMethodParameters.muslimWorldLeague(),
    CalculationMethodId.northAmerica =>
      adhan.CalculationMethodParameters.northAmerica(),
    CalculationMethodId.egyptian =>
      adhan.CalculationMethodParameters.egyptian(),
    CalculationMethodId.ummAlQura =>
      adhan.CalculationMethodParameters.ummAlQura(),
    CalculationMethodId.karachi => adhan.CalculationMethodParameters.karachi(),
    CalculationMethodId.dubai => adhan.CalculationMethodParameters.dubai(),
    CalculationMethodId.kuwait => adhan.CalculationMethodParameters.kuwait(),
    CalculationMethodId.qatar => adhan.CalculationMethodParameters.qatar(),
    CalculationMethodId.gulfRegion =>
      adhan.CalculationMethodParameters.gulfRegion(),
    CalculationMethodId.singapore =>
      adhan.CalculationMethodParameters.singapore(),
    CalculationMethodId.indonesian =>
      adhan.CalculationMethodParameters.indonesian(),
    CalculationMethodId.turkiye => adhan.CalculationMethodParameters.turkiye(),
    CalculationMethodId.tehran => adhan.CalculationMethodParameters.tehran(),
    CalculationMethodId.jafari => adhan.CalculationMethodParameters.jafari(),
    CalculationMethodId.moonsightingCommittee =>
      adhan.CalculationMethodParameters.moonsightingCommittee(),
    CalculationMethodId.jordan => adhan.CalculationMethodParameters.jordan(),
    CalculationMethodId.france => adhan.CalculationMethodParameters.france(),
    CalculationMethodId.russia => adhan.CalculationMethodParameters.russia(),
    CalculationMethodId.morocco => adhan.CalculationMethodParameters.morocco(),
    CalculationMethodId.portugal =>
      adhan.CalculationMethodParameters.portugal(),
    CalculationMethodId.tunisia => adhan.CalculationMethodParameters.tunisia(),
    CalculationMethodId.algerian =>
      adhan.CalculationMethodParameters.algerian(),
  };
}
