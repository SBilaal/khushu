import 'package:meta/meta.dart';

import 'prayer_action_plan.dart';

/// How much Do Not Disturb lets through while Khushu' holds the phone
/// quiet. Total silence, which also blocks alarms, is never used.
enum SilenceLevel {
  /// The person's own Do Not Disturb exceptions still come through.
  priority('Priority only'),

  /// Only alarms come through.
  alarms('Alarms only');

  const SilenceLevel(this.label);

  final String label;
}

/// Which prayers silence the phone, for how long, and at what level. Kept
/// on this phone only: it is never synced.
@immutable
final class SilenceSettings {
  SilenceSettings({
    Map<Prayer, int> minutes = const {},
    this.level = SilenceLevel.priority,
  }) : minutes = Map.unmodifiable(minutes) {
    for (final m in minutes.values) {
      if (m < minMinutes || m > maxMinutes || m % stepMinutes != 0) {
        throw ArgumentError.value(m, 'minutes', 'out of range');
      }
    }
  }

  factory SilenceSettings.fromJson(Map<String, Object?> json) =>
      SilenceSettings(
        minutes: {
          for (final MapEntry(:key, :value)
              in (json['minutes'] as Map? ?? const {}).entries)
            Prayer.values.byName(key as String): value as int,
        },
        level:
            SilenceLevel.values
                .where((l) => l.name == json['level'])
                .firstOrNull ??
            SilenceLevel.priority,
      );

  static const defaultMinutes = 20;
  static const minMinutes = 5;
  static const maxMinutes = 120;
  static const stepMinutes = 5;

  /// Minutes of silence for each prayer that has silence on.
  final Map<Prayer, int> minutes;
  final SilenceLevel level;

  bool get any => minutes.isNotEmpty;

  /// A copy with [prayer]'s silence set to [minutes], or off when null.
  SilenceSettings withPrayer(Prayer prayer, int? minutes) => SilenceSettings(
    minutes: {
      for (final e in this.minutes.entries)
        if (e.key != prayer) e.key: e.value,
      if (minutes != null) prayer: minutes,
    },
    level: level,
  );

  SilenceSettings withLevel(SilenceLevel level) =>
      SilenceSettings(minutes: minutes, level: level);

  Map<String, Object?> toJson() => {
    'minutes': {for (final e in minutes.entries) e.key.name: e.value},
    'level': level.name,
  };

  @override
  bool operator ==(Object other) =>
      other is SilenceSettings &&
      other.level == level &&
      other.minutes.length == minutes.length &&
      minutes.entries.every((e) => other.minutes[e.key] == e.value);

  @override
  int get hashCode => Object.hash(
    level,
    Object.hashAllUnordered(minutes.entries.map((e) => (e.key, e.value))),
  );
}

/// What the phone observed for one silence window. Only these are ever
/// reported; nothing else is claimed.
enum SilenceOutcome {
  /// Planned with the phone; nothing has happened yet.
  requested,

  /// Do Not Disturb was set, and read back as set.
  applied,

  /// Nothing was changed: the phone was already as quiet or quieter, or
  /// access was missing at the time.
  skipped,

  /// Khushu' tried and the phone did not confirm it.
  failed,

  /// The setting from before the window was put back.
  restored,

  /// The person changed Do Not Disturb during the window, so it was left
  /// as they set it.
  leftAlone,
}

/// One step the phone reported: the start or the end of a window.
@immutable
final class SilenceStep {
  SilenceStep({required this.at, required this.outcome, this.reason}) {
    if (!at.isUtc) throw ArgumentError.value(at, 'at', 'must be UTC');
  }

  final DateTime at;
  final SilenceOutcome outcome;

  /// Why it was skipped or failed, in the phone's words.
  final String? reason;

  @override
  bool operator ==(Object other) =>
      other is SilenceStep &&
      other.at == at &&
      other.outcome == outcome &&
      other.reason == reason;

  @override
  int get hashCode => Object.hash(at, outcome, reason);
}

/// A silence window Khushu' planned for an occurrence, and what the phone
/// reported at its start and end.
@immutable
final class SilenceWindowRecord {
  SilenceWindowRecord({
    required this.id,
    required this.occurrenceId,
    required this.startAt,
    required this.endAt,
    required this.level,
    this.start,
    this.end,
  }) {
    if (!startAt.isUtc || !endAt.isUtc) {
      throw ArgumentError('silence window times must be UTC');
    }
  }

  final int id;
  final String occurrenceId;
  final DateTime startAt;
  final DateTime endAt;
  final SilenceLevel level;

  /// Null while only requested.
  final SilenceStep? start;

  /// Null until the window ends, or when the start changed nothing.
  final SilenceStep? end;

  factory SilenceWindowRecord.fromJson(Map<String, Object?> json) {
    SilenceStep? step(Object? raw) => switch (raw) {
      {'at': final String at, 'outcome': final String outcome} => SilenceStep(
        at: DateTime.parse(at),
        outcome: SilenceOutcome.values.byName(outcome),
        reason: (raw as Map)['reason'] as String?,
      ),
      _ => null,
    };
    return SilenceWindowRecord(
      id: json['id'] as int,
      occurrenceId: json['occurrenceId'] as String,
      startAt: DateTime.parse(json['startAt'] as String),
      endAt: DateTime.parse(json['endAt'] as String),
      level: SilenceLevel.values.byName(json['level'] as String),
      start: step(json['start']),
      end: step(json['end']),
    );
  }

  Map<String, Object?> toJson() {
    Map<String, Object?>? step(SilenceStep? s) => s == null
        ? null
        : {
            'at': s.at.toIso8601String(),
            'outcome': s.outcome.name,
            if (s.reason != null) 'reason': s.reason,
          };
    return {
      'id': id,
      'occurrenceId': occurrenceId,
      'startAt': startAt.toIso8601String(),
      'endAt': endAt.toIso8601String(),
      'level': level.name,
      if (start != null) 'start': step(start),
      if (end != null) 'end': step(end),
    };
  }

  SilenceOutcome get outcome =>
      end?.outcome ?? start?.outcome ?? SilenceOutcome.requested;

  SilenceWindowRecord withStep(String phase, SilenceStep step) =>
      SilenceWindowRecord(
        id: id,
        occurrenceId: occurrenceId,
        startAt: startAt,
        endAt: endAt,
        level: level,
        start: phase == 'start' ? step : start,
        end: phase == 'end' ? step : end,
      );

  @override
  bool operator ==(Object other) =>
      other is SilenceWindowRecord &&
      other.id == id &&
      other.occurrenceId == occurrenceId &&
      other.startAt == startAt &&
      other.endAt == endAt &&
      other.level == level &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode =>
      Object.hash(id, occurrenceId, startAt, endAt, level, start, end);
}

/// A window the phone should hold quiet, from [startAt] to [endAt].
@immutable
final class SilenceWindowRequest {
  const SilenceWindowRequest({
    required this.id,
    required this.startAt,
    required this.endAt,
    required this.level,
  });

  final int id;
  final DateTime startAt;
  final DateTime endAt;
  final SilenceLevel level;

  @override
  bool operator ==(Object other) =>
      other is SilenceWindowRequest &&
      other.id == id &&
      other.startAt == startAt &&
      other.endAt == endAt &&
      other.level == level;

  @override
  int get hashCode => Object.hash(id, startAt, endAt, level);
}

/// A window the phone is holding quiet right now.
typedef ActiveSilence = ({int id, DateTime endAt, SilenceLevel level});

/// The phone's report for window [id]: its `start` or `end` [phase].
typedef SilenceReport = ({int id, String phase, SilenceStep step});
