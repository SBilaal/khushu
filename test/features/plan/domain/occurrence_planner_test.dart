import 'package:flutter_test/flutter_test.dart';
import 'package:khushu/features/plan/domain/occurrence_planner.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';
import 'package:khushu/features/schedule/data/adhan_prayer_times_calculator.dart';
import 'package:khushu/features/schedule/data/iana_zone_converter.dart';
import 'package:khushu/features/schedule/domain/calculation_settings.dart';
import 'package:khushu/features/schedule/domain/daily_schedule.dart';
import 'package:khushu/features/schedule/domain/prayer_times_profile.dart';
import 'package:khushu/features/schedule/domain/schedule_location.dart';

void main() {
  const calculator = AdhanPrayerTimesCalculator();
  final zones = IanaZoneConverter();
  final planner = OccurrencePlanner(calculator: calculator, zones: zones);
  final settings = CalculationSettings.defaultsFor(51.5);
  final profile = PrayerTimesProfile(
    location: const ScheduleLocation(
      label: 'London',
      latitude: 51.50853,
      longitude: -0.12574,
    ),
    timeZone: 'Europe/London',
    settings: settings,
    resolved: calculator.resolve(settings),
    engine: calculator.engine,
  );

  PrayerActionPlan plan(
    Map<Prayer, PrayerCustomRule> rules,
    DateTime armedAt, [
    ArmingPeriod arming = ArmingPeriod.recurring,
  ]) => PrayerActionPlan(rules: rules, arming: arming, armedAt: armedAt);

  test('a fixed local time follows the clocks across a daylight-saving '
      'change', () {
    // UK clocks go forward at 01:00 UTC on Sunday 29 March 2026.
    final armedAt = DateTime.utc(2026, 3, 28, 6);
    final upcoming = planner.upcoming(
      profile: profile,
      plan: plan({Prayer.dhuhr: const FixedTimeRule(13, 0)}, armedAt),
      now: armedAt,
    );

    expect(upcoming.take(3).map((o) => o.actionAt), [
      DateTime.utc(2026, 3, 28, 13),
      DateTime.utc(2026, 3, 29, 12),
      DateTime.utc(2026, 3, 30, 12),
    ]);
  });

  test('a time in the skipped hour moves later by the length of the gap', () {
    final armedAt = DateTime.utc(2026, 3, 28, 23);
    final [first, ...] = planner.upcoming(
      profile: profile,
      plan: plan({Prayer.fajr: const FixedTimeRule(1, 30)}, armedAt),
      now: armedAt,
    );
    expect(first.localDate, const LocalDate(2026, 3, 29));
    // 01:30 does not exist that night; 02:30 BST is 01:30 UTC.
    expect(first.actionAt, DateTime.utc(2026, 3, 29, 1, 30));
  });

  test('tracking windows end at the next calculated time, and Isha\'s at '
      'the next day\'s Fajr', () {
    final armedAt = DateTime.utc(2026, 11, 15, 1);
    final occurrences = planner.upcoming(
      profile: profile,
      plan: plan(
        {for (final p in Prayer.values) p: const OffsetRule(0)},
        armedAt,
        ArmingPeriod.today,
      ),
      now: armedAt,
    );
    const day = LocalDate(2026, 11, 15);
    final today = calculator.calculate(profile, day);
    final tomorrow = calculator.calculate(profile, day.addDays(1));

    expect(occurrences.map((o) => o.prayer), Prayer.values);
    expect(occurrences.map((o) => o.windowEnd), [
      today[DailyTime.sunrise],
      today[DailyTime.asr],
      today[DailyTime.maghrib],
      today[DailyTime.isha],
      tomorrow[DailyTime.fajr],
    ]);
  });

  test('a plan survives a JSON round trip', () {
    final original = PrayerActionPlan(
      rules: {
        Prayer.fajr: const FixedTimeRule(5, 45),
        Prayer.asr: const OffsetRule(-15),
      },
      arming: ArmingPeriod.nextPrayer,
      armedAt: DateTime.utc(2026, 11, 15, 9, 0, 0, 1, 2),
      completionDelayMinutes: 30,
      revision: 4,
    );
    expect(PrayerActionPlan.fromJson(original.toJson()), original);
  });
}
