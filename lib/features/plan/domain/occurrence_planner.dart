import '../../schedule/domain/daily_schedule.dart';
import '../../schedule/domain/ports.dart';
import '../../schedule/domain/prayer_times_profile.dart';
import 'occurrence.dart';
import 'prayer_action_plan.dart';

/// Works out which future occurrences an armed plan covers.
final class OccurrencePlanner {
  const OccurrencePlanner({
    required PrayerTimesCalculator calculator,
    required ZoneConverter zones,
    this.recurringDays = 7,
  }) : _calculator = calculator,
       _zones = zones;

  final PrayerTimesCalculator _calculator;
  final ZoneConverter _zones;

  /// How many local days ahead a recurring plan schedules, starting today.
  /// Rebuilding on app start, resume, day change and notification actions
  /// keeps the window moving; a week covers a phone that restarts and is not
  /// opened for days. Five prayers a day stays well under iOS's limit of 64
  /// pending notifications.
  final int recurringDays;

  /// Occurrences of [plan] whose action time is after [now], soonest first.
  List<PlannedOccurrence> upcoming({
    required PrayerTimesProfile profile,
    required PrayerActionPlan plan,
    required DateTime now,
  }) {
    final armedDate = _zones.localDate(profile.timeZone, plan.armedAt);
    final today = _zones.localDate(profile.timeZone, now);
    final List<PlannedOccurrence> candidates;
    switch (plan.arming) {
      case ArmingPeriod.recurring:
        candidates = [
          for (var day = 0; day < recurringDays; day++)
            ..._forDate(profile, plan, today.addDays(day)),
        ];
      case ArmingPeriod.today:
        candidates = _forDate(profile, plan, armedDate);
      case ArmingPeriod.nextPrayer:
        final next = [
          ..._forDate(profile, plan, armedDate),
          ..._forDate(profile, plan, armedDate.addDays(1)),
        ].where((o) => o.actionAt.isAfter(plan.armedAt));
        candidates = next.isEmpty ? const [] : [next.first];
    }
    return candidates.where((o) => o.actionAt.isAfter(now)).toList()
      ..sort((a, b) => a.actionAt.compareTo(b.actionAt));
  }

  List<PlannedOccurrence> _forDate(
    PrayerTimesProfile profile,
    PrayerActionPlan plan,
    LocalDate date,
  ) {
    final day = _calculator.calculate(profile, date);
    DailySchedule? nextDay;
    final occurrences = [
      for (final prayer in plan.selected)
        PlannedOccurrence(
          prayer: prayer,
          localDate: date,
          timeZone: profile.timeZone,
          calculatedStart: day[prayer.time],
          windowEnd: switch (prayer.windowEndSameDay) {
            final end? => day[end],
            null => (nextDay ??= _calculator.calculate(
              profile,
              date.addDays(1),
            ))[Prayer.fajr.time],
          },
          actionAt: _actionAt(
            plan.rules[prayer]!,
            day[prayer.time],
            profile.timeZone,
            date,
          ),
          rule: plan.rules[prayer]!,
        ),
    ];
    return occurrences..sort((a, b) => a.actionAt.compareTo(b.actionAt));
  }

  DateTime _actionAt(
    PrayerCustomRule rule,
    DateTime calculatedStart,
    String timeZone,
    LocalDate date,
  ) => switch (rule) {
    OffsetRule(:final minutes) => calculatedStart.add(
      Duration(minutes: minutes),
    ),
    FixedTimeRule(:final hour, :final minute) => _zones.instantAt(
      timeZone,
      date,
      hour,
      minute,
    ),
  };
}
