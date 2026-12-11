import 'package:meta/meta.dart';

import '../../schedule/domain/daily_schedule.dart';
import '../../schedule/domain/prayer_times_profile.dart';
import 'prayer_action_plan.dart';

/// One prayer on one local date, as planned from a profile and a rule.
/// Derived on demand; nothing here is stored.
@immutable
final class PlannedOccurrence {
  const PlannedOccurrence({
    required this.prayer,
    required this.localDate,
    required this.timeZone,
    required this.calculatedStart,
    required this.windowEnd,
    required this.actionAt,
    required this.rule,
  });

  final Prayer prayer;
  final LocalDate localDate;
  final String timeZone;

  /// Calculated start and end of the app's tracking window, UTC.
  final DateTime calculatedStart;
  final DateTime windowEnd;

  /// When the user asked to be reminded, UTC.
  final DateTime actionAt;
  final PrayerCustomRule rule;
}

/// The stored record of an occurrence once work is scheduled for it. It keeps
/// the full profile and rule in force at the time, so later history can be
/// explained after the user changes settings.
@immutable
final class OccurrenceSnapshot {
  OccurrenceSnapshot({
    required this.id,
    required this.occurrence,
    required this.profile,
    required this.createdAt,
  }) {
    if (!createdAt.isUtc) {
      throw ArgumentError.value(createdAt, 'createdAt', 'must be UTC');
    }
  }

  factory OccurrenceSnapshot.fromJson(Map<String, Object?> json) {
    final version = json['schemaVersion'];
    if (version != schemaVersion) {
      throw FormatException('Unsupported snapshot schema version: $version');
    }
    return OccurrenceSnapshot(
      id: json['id'] as String,
      occurrence: PlannedOccurrence(
        prayer: Prayer.values.byName(json['prayer'] as String),
        localDate: LocalDate.parse(json['localDate'] as String),
        timeZone: json['timeZone'] as String,
        calculatedStart: DateTime.parse(json['calculatedStart'] as String),
        windowEnd: DateTime.parse(json['windowEnd'] as String),
        actionAt: DateTime.parse(json['actionAt'] as String),
        rule: PrayerCustomRule.fromJson(
          (json['rule'] as Map).cast<String, Object?>(),
        ),
      ),
      profile: PrayerTimesProfile.fromJson(
        (json['profile'] as Map).cast<String, Object?>(),
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  static const schemaVersion = 1;

  /// Random and opaque; never derived from place, time or settings.
  final String id;
  final PlannedOccurrence occurrence;
  final PrayerTimesProfile profile;
  final DateTime createdAt;

  Prayer get prayer => occurrence.prayer;
  LocalDate get localDate => occurrence.localDate;
  DateTime get actionAt => occurrence.actionAt;

  /// Whether this snapshot already describes [planned] under [current], so
  /// it can be reused instead of replaced.
  bool matches(PlannedOccurrence planned, PrayerTimesProfile current) =>
      planned.prayer == prayer &&
      planned.localDate == localDate &&
      planned.timeZone == occurrence.timeZone &&
      planned.calculatedStart == occurrence.calculatedStart &&
      planned.windowEnd == occurrence.windowEnd &&
      planned.actionAt == actionAt &&
      planned.rule == occurrence.rule &&
      current == profile;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'prayer': prayer.name,
    'localDate': localDate.toString(),
    'timeZone': occurrence.timeZone,
    'calculatedStart': occurrence.calculatedStart.toIso8601String(),
    'windowEnd': occurrence.windowEnd.toIso8601String(),
    'actionAt': actionAt.toIso8601String(),
    'rule': occurrence.rule.toJson(),
    'profile': profile.toJson(),
    'createdAt': createdAt.toIso8601String(),
  };
}

/// What a scheduled delivery is for.
enum DeliveryTrigger { arrival, followUp, completionPrompt }

/// Local bookkeeping for one piece of OS work, so it can be cancelled or
/// rebuilt later.
@immutable
final class ScheduledDelivery {
  const ScheduledDelivery({
    required this.id,
    required this.occurrenceId,
    required this.trigger,
    required this.at,
  });

  /// Deterministic for an occurrence, plan revision and trigger, so a
  /// rebuild replaces work instead of duplicating it.
  final int id;
  final String occurrenceId;
  final DeliveryTrigger trigger;
  final DateTime at;

  static int idFor({
    required String occurrenceId,
    required int planRevision,
    required DeliveryTrigger trigger,
  }) => _fnv1a31('$occurrenceId|$planRevision|${trigger.name}');

  /// One silence window per occurrence, whatever the plan revision, so
  /// re-arming never silences the same prayer twice.
  static int silenceIdFor(String occurrenceId) =>
      _fnv1a31('$occurrenceId|silence');

  @override
  bool operator ==(Object other) =>
      other is ScheduledDelivery &&
      other.id == id &&
      other.occurrenceId == occurrenceId &&
      other.trigger == trigger &&
      other.at == at;

  @override
  int get hashCode => Object.hash(id, occurrenceId, trigger, at);
}

/// 32-bit FNV-1a, masked to a positive 31-bit value because Android
/// notification identifiers are Java ints.
int _fnv1a31(String value) {
  var hash = 0x811c9dc5;
  for (final unit in value.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
