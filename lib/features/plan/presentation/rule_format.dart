import '../domain/prayer_action_plan.dart';

/// For example `At the calculated start` or `10 min after the start`.
String describeOffsetRule(int minutes) => switch (minutes) {
  0 => 'At the calculated start',
  > 0 => '$minutes min after the start',
  _ => '${-minutes} min before the start',
};

/// Formats a [FixedTimeRule] as `HH:mm`, or delegates to [describeOffsetRule].
String describeFixedRule(PrayerCustomRule rule) => switch (rule) {
  FixedTimeRule(:final hour, :final minute) =>
    '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}',
  OffsetRule(:final minutes) => describeOffsetRule(minutes),
};

/// Human-readable description of a [PrayerCustomRule].
String describePrayerRule(PrayerCustomRule rule) => switch (rule) {
  OffsetRule(:final minutes) => describeOffsetRule(minutes),
  FixedTimeRule() => 'At ${describeFixedRule(rule)}',
};

/// The compact form for a plan row: `At start`, `+15 min`, `−5 min` or a
/// fixed `HH:mm`.
String shortPrayerRule(PrayerCustomRule rule) => switch (rule) {
  OffsetRule(minutes: 0) => 'At start',
  OffsetRule(:final minutes) when minutes > 0 => '+$minutes min',
  OffsetRule(:final minutes) => '−${-minutes} min',
  FixedTimeRule() => describeFixedRule(rule),
};

/// The caption under the action time in `1i`.
String captionPrayerRule(PrayerCustomRule rule) => switch (rule) {
  OffsetRule(minutes: 0) => 'at calculated start',
  OffsetRule(:final minutes) when minutes > 0 =>
    '+$minutes min after calculated start',
  OffsetRule(:final minutes) => '${-minutes} min before calculated start',
  FixedTimeRule() => 'same clock time every day',
};
