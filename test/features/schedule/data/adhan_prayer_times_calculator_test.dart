import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/data/iana_zone_converter.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

void main() {
  const calculator = AdhanPrayerTimesCalculator();
  final zones = IanaZoneConverter();

  PrayerTimesProfile profile({
    required double latitude,
    required double longitude,
    required String timeZone,
    required CalculationSettings settings,
  }) => PrayerTimesProfile(
    location: ScheduleLocation(
      sourceCityId: 1,
      label: 'Test',
      latitude: latitude,
      longitude: longitude,
    ),
    timeZone: timeZone,
    settings: settings,
    resolved: calculator.resolve(settings),
    engine: calculator.engine,
  );

  Map<DailyTime, String> wallTimes(DailySchedule schedule) => {
    for (final time in DailyTime.values)
      time: _hhmm(zones.wallClock(schedule.timeZone, schedule[time])),
  };

  // Reference values from the upstream Adhan project's shared test data
  // (batoulapps/adhan-js, Shared/Times), which this engine is ported from.
  test('matches upstream reference times for Makkah, Umm al-Qura', () {
    final makkah = profile(
      latitude: 21.427009,
      longitude: 39.828685,
      timeZone: 'Asia/Riyadh',
      settings: CalculationSettings(
        method: CalculationMethodId.ummAlQura,
        madhhab: AsrMadhhab.standard,
        highLatitude: HighLatitudeMethod.middleOfTheNight,
        rounding: TimeRounding.nearest,
      ),
    );

    final schedule = calculator.calculate(makkah, const LocalDate(2016, 1, 5));

    expect(wallTimes(schedule), {
      DailyTime.fajr: '05:38',
      DailyTime.sunrise: '07:00',
      DailyTime.dhuhr: '12:26',
      DailyTime.asr: '15:31',
      DailyTime.maghrib: '17:52',
      DailyTime.isha: '19:22',
    });
  });

  test('matches upstream reference times for Doha, Qatar', () {
    final doha = profile(
      latitude: 25.283897,
      longitude: 51.52877,
      timeZone: 'Asia/Riyadh',
      settings: CalculationSettings(
        method: CalculationMethodId.qatar,
        madhhab: AsrMadhhab.standard,
        highLatitude: HighLatitudeMethod.middleOfTheNight,
        rounding: TimeRounding.nearest,
      ),
    );

    final schedule = calculator.calculate(doha, const LocalDate(2016, 1, 1));

    expect(wallTimes(schedule), {
      DailyTime.fajr: '04:58',
      DailyTime.sunrise: '06:19',
      DailyTime.dhuhr: '11:37',
      DailyTime.asr: '14:35',
      DailyTime.maghrib: '16:55',
      DailyTime.isha: '18:25',
    });
  });

  group('London in midsummer, where Fajr needs a high-latitude rule', () {
    final defaults = CalculationSettings.defaultsFor(51.50853);
    PrayerTimesProfile london(CalculationSettings settings) => profile(
      latitude: 51.50853,
      longitude: -0.12574,
      timeZone: 'Europe/London',
      settings: settings,
    );
    const midsummer = LocalDate(2026, 6, 21);

    test(
      'defaults to Muslim World League and the seventh-of-the-night rule',
      () {
        expect(defaults.method, CalculationMethodId.muslimWorldLeague);
        expect(defaults.highLatitude, HighLatitudeMethod.seventhOfTheNight);
        final schedule = calculator.calculate(london(defaults), midsummer);
        for (final time in DailyTime.values) {
          expect(schedule[time].isUtc, isTrue);
        }
        expect(
          schedule[DailyTime.fajr].isBefore(schedule[DailyTime.sunrise]),
          isTrue,
        );
        expect(
          schedule[DailyTime.isha].isAfter(schedule[DailyTime.maghrib]),
          isTrue,
        );
      },
    );

    test('the Hanafi madhhab moves only Asr, later', () {
      final standard = calculator.calculate(london(defaults), midsummer);
      final hanafi = calculator.calculate(
        london(defaults.copyWith(madhhab: AsrMadhhab.hanafi)),
        midsummer,
      );
      expect(hanafi[DailyTime.asr].isAfter(standard[DailyTime.asr]), isTrue);
      expect(hanafi[DailyTime.dhuhr], standard[DailyTime.dhuhr]);
      expect(hanafi[DailyTime.maghrib], standard[DailyTime.maghrib]);
    });

    test('an offset shifts only its own time by that many minutes', () {
      final base = calculator.calculate(london(defaults), midsummer);
      final shifted = calculator.calculate(
        london(defaults.withOffset(DailyTime.maghrib, 3)),
        midsummer,
      );
      expect(
        shifted[DailyTime.maghrib].difference(base[DailyTime.maghrib]),
        const Duration(minutes: 3),
      );
      expect(shifted[DailyTime.isha], base[DailyTime.isha]);
    });

    test('exact rounding keeps seconds; nearest rounds to the minute', () {
      final nearest = calculator.calculate(london(defaults), midsummer);
      final exact = calculator.calculate(
        london(defaults.copyWith(rounding: TimeRounding.none)),
        midsummer,
      );
      for (final time in DailyTime.values) {
        expect(nearest[time].second, 0, reason: '$time');
      }
      expect(DailyTime.values.any((time) => exact[time].second != 0), isTrue);
    });
  });

  test(
    'calculation uses the stored resolved angles, not the method preset',
    () {
      final settings = CalculationSettings.defaultsFor(24.8608);
      final stored = profile(
        latitude: 24.8608,
        longitude: 67.0104,
        timeZone: 'Asia/Karachi',
        settings: settings,
      );
      final changedPreset = PrayerTimesProfile(
        location: stored.location,
        timeZone: stored.timeZone,
        settings: stored.settings,
        engine: stored.engine,
        resolved: ResolvedCalculationParameters(
          fajrAngle: 15,
          ishaAngle: stored.resolved.ishaAngle,
          ishaIntervalMinutes: stored.resolved.ishaIntervalMinutes,
          maghribAngle: stored.resolved.maghribAngle,
          polarResolution: stored.resolved.polarResolution,
        ),
      );
      const day = LocalDate(2026, 1, 15);

      expect(
        calculator
            .calculate(changedPreset, day)[DailyTime.fajr]
            .isAfter(calculator.calculate(stored, day)[DailyTime.fajr]),
        isTrue,
      );
    },
  );

  test('resolves Muslim World League to 18° Fajr and 17° Isha', () {
    final resolved = calculator.resolve(CalculationSettings.defaultsFor(0));
    expect(resolved.fajrAngle, 18);
    expect(resolved.ishaAngle, 17);
    expect(resolved.ishaIntervalMinutes, 0);
    // The engine's preset adds a minute to Dhuhr; it is stored, not hidden.
    expect(resolved.methodAdjustmentMinutes[DailyTime.dhuhr], 1);
  });

  test('every offered method resolves and calculates', () {
    for (final method in CalculationMethodId.values) {
      final settings = CalculationSettings.defaultsFor(
        24.8608,
      ).copyWith(method: method);
      final schedule = calculator.calculate(
        profile(
          latitude: 24.8608,
          longitude: 67.0104,
          timeZone: 'Asia/Karachi',
          settings: settings,
        ),
        const LocalDate(2026, 3, 1),
      );
      expect(schedule.times, hasLength(DailyTime.values.length));
    }
  });

  test('the reported engine version matches the locked adhan_dart version', () {
    final lock = File('pubspec.lock').readAsStringSync();
    final match = RegExp(
      r'  adhan_dart:\n(?:    .*\n)*?    version: "([^"]+)"',
    ).firstMatch(lock);
    expect(match?.group(1), AdhanPrayerTimesCalculator.engineVersion);
  });
}

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
