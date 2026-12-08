import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/schedule/application/prayer_schedule_service.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/city_record.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/ports.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

import '../fakes.dart';

void main() {
  const karachi = CityRecord(
    id: 1174872,
    name: 'Karachi',
    asciiName: 'Karachi',
    region: 'Sindh',
    country: 'Pakistan',
    countryCode: 'PK',
    latitude: 24.8608,
    longitude: 67.0104,
    timeZone: 'Asia/Karachi',
    population: 11624219,
  );

  late InMemoryProfileRepository repository;
  late RecordingCalculator calculator;
  // 23:30 UTC on 1 June is already 2 June in Karachi (UTC+5).
  final now = DateTime.utc(2026, 6, 1, 23, 30);

  PrayerScheduleService service() => PrayerScheduleService(
    calculator: calculator,
    repository: repository,
    zones: const FixedOffsetZones({'Asia/Karachi': Duration(hours: 5)}),
    clock: () => now,
  );

  setUp(() {
    repository = InMemoryProfileRepository();
    calculator = RecordingCalculator();
  });

  test('a new guest has no saved schedule', () async {
    expect(await service().loadToday(), isNull);
  });

  test('choosing a city saves a complete profile and returns the city-local '
      'day\'s schedule', () async {
    final settings = CalculationSettings.defaultsFor(karachi.latitude);
    final profile = service().buildProfile(
      location: ScheduleLocation.fromCity(karachi),
      timeZone: karachi.timeZone,
      settings: settings,
    );

    final today = await service().save(profile);

    expect(repository.saved, profile);
    expect(profile.location.label, 'Karachi, Sindh, Pakistan');
    expect(profile.timeZone, 'Asia/Karachi');
    expect(profile.resolved, calculator.resolve(settings));
    expect(profile.engine, calculator.engine);
    expect(today.profile, profile);
    expect(today.schedule.date, const LocalDate(2026, 6, 2));
  });

  test('a relaunch reads the saved profile without recalculating its '
      'parameters', () async {
    final profile = service().buildProfile(
      location: ScheduleLocation.fromCity(karachi),
      timeZone: karachi.timeZone,
      settings: CalculationSettings.defaultsFor(karachi.latitude),
    );
    await service().save(profile);

    calculator.resolveCalls = 0;
    final relaunched = await service().loadToday();

    expect(relaunched!.profile, profile);
    expect(relaunched.schedule.date, const LocalDate(2026, 6, 2));
    expect(calculator.resolveCalls, 0);
    expect(calculator.calculatedWith.last, same(relaunched.profile));
  });

  test('changing settings keeps the location and re-resolves parameters', () {
    final original = service().buildProfile(
      location: ScheduleLocation.fromCity(karachi),
      timeZone: karachi.timeZone,
      settings: CalculationSettings.defaultsFor(karachi.latitude),
    );

    final changed = service().withSettings(
      original,
      original.settings.copyWith(
        method: CalculationMethodId.karachi,
        madhhab: AsrMadhhab.hanafi,
      ),
    );

    expect(changed.location, original.location);
    expect(changed.timeZone, original.timeZone);
    expect(changed.settings.method, CalculationMethodId.karachi);
    expect(changed.resolved, calculator.resolve(changed.settings));
    expect(changed.resolved, isNot(original.resolved));
  });
}

/// Keeps a reference to every profile it calculated for, so tests can
/// assert which inputs were used.
final class RecordingCalculator implements PrayerTimesCalculator {
  int resolveCalls = 0;
  final calculatedWith = <PrayerTimesProfile>[];

  @override
  CalculationEngine get engine =>
      const CalculationEngine(name: 'fake', version: '0.0.1');

  @override
  ResolvedCalculationParameters resolve(CalculationSettings settings) {
    resolveCalls++;
    return ResolvedCalculationParameters(
      fajrAngle: settings.method.index + 10.0,
      ishaAngle: 17,
      ishaIntervalMinutes: 0,
      maghribAngle: null,
      polarResolution: 'fake',
    );
  }

  @override
  DailySchedule calculate(PrayerTimesProfile profile, LocalDate date) {
    calculatedWith.add(profile);
    final base = DateTime.utc(date.year, date.month, date.day);
    return DailySchedule(
      date: date,
      timeZone: profile.timeZone,
      times: {
        for (final time in DailyTime.values)
          time: base.add(Duration(hours: time.index + 4)),
      },
    );
  }
}
