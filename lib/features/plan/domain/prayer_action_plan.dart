import 'package:meta/meta.dart';

import '../../schedule/domain/calculation_settings.dart';

/// The five daily prayers a plan can include. Sunrise is a calculated time
/// but not a prayer, so it is not here.
enum Prayer {
  fajr(DailyTime.fajr),
  dhuhr(DailyTime.dhuhr),
  asr(DailyTime.asr),
  maghrib(DailyTime.maghrib),
  isha(DailyTime.isha);

  const Prayer(this.time);

  /// The calculated time this prayer starts at.
  final DailyTime time;

  String get label => time.label;

  /// The calculated time that ends this prayer's tracking window on the same
  /// local date, or null for Isha, which ends at the next day's Fajr.
  DailyTime? get windowEndSameDay => switch (this) {
    fajr => DailyTime.sunrise,
    dhuhr => DailyTime.asr,
    asr => DailyTime.maghrib,
    maghrib => DailyTime.isha,
    isha => null,
  };
}

/// When the user wants to act for one prayer: relative to its calculated
/// start, or at a fixed local time they chose. Never changes the calculated
/// schedule itself.
@immutable
sealed class PrayerCustomRule {
  const PrayerCustomRule();

  factory PrayerCustomRule.fromJson(Map<String, Object?> json) =>
      switch (json['type']) {
        'offset' => OffsetRule(json['minutes'] as int),
        'fixed' => FixedTimeRule(json['hour'] as int, json['minute'] as int),
        final type => throw FormatException('Unknown rule type: $type'),
      };

  Map<String, Object?> toJson();
}

/// Act [minutes] after the calculated start (before it, when negative).
final class OffsetRule extends PrayerCustomRule {
  const OffsetRule(this.minutes)
    : assert(minutes >= minMinutes && minutes <= maxMinutes);

  static const minMinutes = -30;
  static const maxMinutes = 120;

  final int minutes;

  @override
  Map<String, Object?> toJson() => {'type': 'offset', 'minutes': minutes};

  @override
  bool operator ==(Object other) =>
      other is OffsetRule && other.minutes == minutes;

  @override
  int get hashCode => minutes.hashCode;
}

/// Act at [hour]:[minute] local time on the prayer's date, whatever the
/// calculated start is that day.
final class FixedTimeRule extends PrayerCustomRule {
  const FixedTimeRule(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24 && minute >= 0 && minute < 60);

  final int hour;
  final int minute;

  @override
  Map<String, Object?> toJson() => {
    'type': 'fixed',
    'hour': hour,
    'minute': minute,
  };

  @override
  bool operator ==(Object other) =>
      other is FixedTimeRule && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);
}

/// How long an armed plan lasts.
enum ArmingPeriod {
  /// Only the first selected prayer after arming.
  nextPrayer('Next prayer only'),

  /// Selected prayers for the rest of the day it was armed.
  today('Today only'),

  /// Selected prayers every day until turned off.
  recurring('Every day');

  const ArmingPeriod(this.label);

  final String label;
}

/// How strongly the app intervenes.
enum InterventionTier {
  /// A standard notification.
  gentle('Gentle'),

  /// Android: the arrival takes over the screen where allowed, else a
  /// high-priority notification. iPhone: a standard notification.
  focused('Focused'),

  /// Android only: Focused, and the phone locks at the action time through
  /// Device Admin. Arms only while every `StrictRequirement` is met.
  strict('Strict');

  const InterventionTier(this.label);

  final String label;
}

/// The single active plan on this device: which prayers to act on, when,
/// and for how long.
@immutable
final class PrayerActionPlan {
  PrayerActionPlan({
    required Map<Prayer, PrayerCustomRule> rules,
    required this.arming,
    required this.armedAt,
    this.tier = InterventionTier.gentle,
    this.completionDelayMinutes = defaultCompletionDelayMinutes,
    this.revision = 1,
  }) : rules = Map.unmodifiable(rules) {
    if (rules.isEmpty) {
      throw ArgumentError.value(rules, 'rules', 'select at least one prayer');
    }
    if (!armedAt.isUtc) {
      throw ArgumentError.value(armedAt, 'armedAt', 'must be UTC');
    }
    if (!completionDelayChoices.contains(completionDelayMinutes)) {
      throw ArgumentError.value(
        completionDelayMinutes,
        'completionDelayMinutes',
      );
    }
  }

  factory PrayerActionPlan.fromJson(Map<String, Object?> json) {
    final version = json['schemaVersion'];
    if (version != schemaVersion) {
      throw FormatException('Unsupported plan schema version: $version');
    }
    final rules = (json['rules'] as Map).cast<String, Object?>();
    return PrayerActionPlan(
      rules: {
        for (final entry in rules.entries)
          Prayer.values.byName(entry.key): PrayerCustomRule.fromJson(
            (entry.value as Map).cast<String, Object?>(),
          ),
      },
      arming: ArmingPeriod.values.byName(json['arming'] as String),
      armedAt: DateTime.parse(json['armedAt'] as String),
      tier: InterventionTier.values.byName(json['tier'] as String),
      completionDelayMinutes: json['completionDelayMinutes'] as int,
      revision: json['revision'] as int,
    );
  }

  static const schemaVersion = 1;
  static const defaultCompletionDelayMinutes = 15;
  static const completionDelayChoices = [5, 10, 15, 20, 30, 45, 60];

  /// Selected prayers and the rule for each. A prayer is selected when it
  /// has a rule.
  final Map<Prayer, PrayerCustomRule> rules;
  final ArmingPeriod arming;

  /// When the plan was last armed, as UTC. "Next prayer" and "today" are
  /// measured from here.
  final DateTime armedAt;
  final InterventionTier tier;

  /// Used by the arrival flow: how long after `Begin preparation` to ask
  /// whether the user prayed.
  final int completionDelayMinutes;

  /// Increases on every save, so reminders from an older plan never share
  /// an identifier with the current one.
  final int revision;

  Iterable<Prayer> get selected =>
      Prayer.values.where((prayer) => rules.containsKey(prayer));

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'rules': {
      for (final prayer in selected) prayer.name: rules[prayer]!.toJson(),
    },
    'arming': arming.name,
    'armedAt': armedAt.toIso8601String(),
    'tier': tier.name,
    'completionDelayMinutes': completionDelayMinutes,
    'revision': revision,
  };

  @override
  bool operator ==(Object other) =>
      other is PrayerActionPlan &&
      other.arming == arming &&
      other.armedAt == armedAt &&
      other.tier == tier &&
      other.completionDelayMinutes == completionDelayMinutes &&
      other.revision == revision &&
      other.rules.length == rules.length &&
      rules.entries.every((e) => other.rules[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    arming,
    armedAt,
    tier,
    completionDelayMinutes,
    revision,
    Object.hashAll(selected.map((p) => rules[p])),
  );
}
