import 'package:meta/meta.dart';

import '../../schedule/domain/daily_schedule.dart';
import 'occurrence.dart';
import 'prayer_action_plan.dart';
import 'strict_lock.dart';

/// Voluntary actions a user can record for an occurrence.
enum CheckInEventType { preparing, prayed }

/// Factual current state of an occurrence; never a moral or validity claim.
enum PrayerStatus {
  unresolved('Unresolved'),
  preparing('Preparing'),
  prayed('Prayed');

  const PrayerStatus(this.label);

  final String label;
}

/// Factual timing classification against the occurrence's saved calculated
/// tracking window `[windowStart, windowEnd)`.
enum PrayerTiming {
  beforeWindow('Recorded before calculated window'),
  withinWindow('Recorded within calculated window'),
  afterWindow('Recorded after calculated window');

  const PrayerTiming(this.label);

  final String label;

  /// [label] mid-sentence, as in `Isha · recorded after calculated window`.
  String get phrase => label[0].toLowerCase() + label.substring(1);

  /// Classifies [recordedAt] against the half-open window
  /// `[windowStart, windowEnd)`. All instants must be UTC.
  static PrayerTiming classify({
    required DateTime recordedAt,
    required DateTime windowStart,
    required DateTime windowEnd,
  }) {
    if (!recordedAt.isUtc) {
      throw ArgumentError.value(recordedAt, 'recordedAt', 'must be UTC');
    }
    if (!windowStart.isUtc) {
      throw ArgumentError.value(windowStart, 'windowStart', 'must be UTC');
    }
    if (!windowEnd.isUtc) {
      throw ArgumentError.value(windowEnd, 'windowEnd', 'must be UTC');
    }
    if (recordedAt.isBefore(windowStart)) return beforeWindow;
    if (recordedAt.isBefore(windowEnd)) return withinWindow;
    return afterWindow;
  }
}

/// Factual timing of an action relative to the user's own `PrayerCustomRule`
/// target time.
enum PlanAdherence {
  beforePlannedTime('Before planned time'),
  atPlannedTime('At planned time'),
  afterPlannedTime('After planned time');

  const PlanAdherence(this.label);

  final String label;

  /// Classifies [recordedAt] relative to [plannedAt], treating the planned
  /// minute `[plannedAt, plannedAt + 1m)` as at the planned time.
  static PlanAdherence classify({
    required DateTime recordedAt,
    required DateTime plannedAt,
  }) {
    if (!recordedAt.isUtc) {
      throw ArgumentError.value(recordedAt, 'recordedAt', 'must be UTC');
    }
    if (!plannedAt.isUtc) {
      throw ArgumentError.value(plannedAt, 'plannedAt', 'must be UTC');
    }
    if (recordedAt.isBefore(plannedAt)) return beforePlannedTime;
    if (recordedAt.isBefore(plannedAt.add(const Duration(minutes: 1)))) {
      return atPlannedTime;
    }
    return afterPlannedTime;
  }
}

/// One immutable, voluntary check-in event persisted with source-derived
/// factual timing and adherence labels.
@immutable
final class CheckInEvent {
  CheckInEvent({
    required this.id,
    required this.occurrenceId,
    required this.prayer,
    required this.localDate,
    required this.timeZone,
    required this.type,
    required this.recordedAt,
    required this.idempotencyKey,
    required this.timing,
    required this.planAdherence,
  }) {
    if (!recordedAt.isUtc) {
      throw ArgumentError.value(recordedAt, 'recordedAt', 'must be UTC');
    }
    if (type == CheckInEventType.prayed && timing == null) {
      throw ArgumentError.value(
        timing,
        'timing',
        'prayed event requires a timing classification',
      );
    }
    if (type == CheckInEventType.preparing && timing != null) {
      throw ArgumentError.value(
        timing,
        'timing',
        'preparing event must not carry a prayer timing classification',
      );
    }
  }

  factory CheckInEvent.fromJson(Map<String, Object?> json) {
    final version = json['schemaVersion'];
    if (version != schemaVersion) {
      throw FormatException('Unsupported check-in schema version: $version');
    }
    final rawTiming = json['timing'] as String?;
    return CheckInEvent(
      id: json['id'] as String,
      occurrenceId: json['occurrenceId'] as String,
      prayer: Prayer.values.byName(json['prayer'] as String),
      localDate: LocalDate.parse(json['localDate'] as String),
      timeZone: json['timeZone'] as String,
      type: CheckInEventType.values.byName(json['type'] as String),
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      idempotencyKey: json['idempotencyKey'] as String,
      timing: rawTiming == null ? null : PrayerTiming.values.byName(rawTiming),
      planAdherence: PlanAdherence.values.byName(
        json['planAdherence'] as String,
      ),
    );
  }

  static const schemaVersion = 1;

  final String id;
  final String occurrenceId;
  final Prayer prayer;
  final LocalDate localDate;
  final String timeZone;
  final CheckInEventType type;
  final DateTime recordedAt;
  final String idempotencyKey;

  /// Non-null only when [type] is [CheckInEventType.prayed].
  final PrayerTiming? timing;
  final PlanAdherence planAdherence;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'occurrenceId': occurrenceId,
    'prayer': prayer.name,
    'localDate': localDate.toString(),
    'timeZone': timeZone,
    'type': type.name,
    'recordedAt': recordedAt.toIso8601String(),
    'idempotencyKey': idempotencyKey,
    'timing': timing?.name,
    'planAdherence': planAdherence.name,
  };

  @override
  bool operator ==(Object other) =>
      other is CheckInEvent &&
      other.id == id &&
      other.occurrenceId == occurrenceId &&
      other.prayer == prayer &&
      other.localDate == localDate &&
      other.timeZone == timeZone &&
      other.type == type &&
      other.recordedAt == recordedAt &&
      other.idempotencyKey == idempotencyKey &&
      other.timing == timing &&
      other.planAdherence == planAdherence;

  @override
  int get hashCode => Object.hash(
    id,
    occurrenceId,
    prayer,
    localDate,
    timeZone,
    type,
    recordedAt,
    idempotencyKey,
    timing,
    planAdherence,
  );
}

/// Time range filter options for grouping factual habit history.
enum HistoryPeriod {
  all('All'),
  thisWeek('This week'),
  thisMonth('This month');

  const HistoryPeriod(this.label);

  final String label;

  /// Whether [date] belongs to this period relative to [referenceDate].
  bool includes(LocalDate date, LocalDate referenceDate) => switch (this) {
    all => true,
    thisWeek => () {
      final weekday = DateTime.utc(
        referenceDate.year,
        referenceDate.month,
        referenceDate.day,
      ).weekday;
      final weekStart = referenceDate.addDays(-(weekday - 1));
      final weekEnd = weekStart.addDays(6);
      return date.compareTo(weekStart) >= 0 && date.compareTo(weekEnd) <= 0;
    }(),
    thisMonth =>
      date.year == referenceDate.year && date.month == referenceDate.month,
  };
}

/// One occurrence snapshot projected with its voluntary check-in facts.
@immutable
final class HabitOccurrenceEntry {
  const HabitOccurrenceEntry({
    required this.snapshot,
    required this.status,
    required this.timing,
    required this.preparingEvent,
    required this.prayedEvent,
    required this.followUpUsed,
    this.strictLock,
  });

  /// Derives status, timing, and stage from [events] for [snapshot].
  factory HabitOccurrenceEntry.fromSnapshot({
    required OccurrenceSnapshot snapshot,
    required Iterable<CheckInEvent> events,
    required bool followUpUsed,
    StrictLockRecord? strictLock,
  }) {
    CheckInEvent? preparingEvent;
    CheckInEvent? prayedEvent;
    for (final event in events) {
      if (event.occurrenceId != snapshot.id) continue;
      switch (event.type) {
        case CheckInEventType.preparing:
          preparingEvent ??= event;
        case CheckInEventType.prayed:
          prayedEvent ??= event;
      }
    }
    final status = prayedEvent != null
        ? PrayerStatus.prayed
        : preparingEvent != null
        ? PrayerStatus.preparing
        : PrayerStatus.unresolved;
    return HabitOccurrenceEntry(
      snapshot: snapshot,
      status: status,
      timing: prayedEvent?.timing,
      preparingEvent: preparingEvent,
      prayedEvent: prayedEvent,
      followUpUsed: followUpUsed,
      strictLock: strictLock,
    );
  }

  final OccurrenceSnapshot snapshot;
  final PrayerStatus status;
  final PrayerTiming? timing;
  final CheckInEvent? preparingEvent;
  final CheckInEvent? prayedEvent;
  final bool followUpUsed;

  /// The Strict lock asked for at this occurrence, and what the phone saw,
  /// if Strict was armed for it.
  final StrictLockRecord? strictLock;

  bool get canRespond => status != PrayerStatus.prayed;

  /// The timing an `I prayed` check-in recorded at [at] would carry, so a
  /// late check-in can say what it will record before it is saved.
  PrayerTiming timingIfPrayedAt(DateTime at) => PrayerTiming.classify(
    recordedAt: at,
    windowStart: snapshot.occurrence.calculatedStart,
    windowEnd: snapshot.occurrence.windowEnd,
  );

  /// The first recorded adherence against the user's `PrayerCustomRule`
  /// (`preparing` when recorded, otherwise `prayed`).
  PlanAdherence? get routineStartAdherence =>
      preparingEvent?.planAdherence ?? prayedEvent?.planAdherence;

  DeliveryTrigger get currentArrivalStage {
    if (preparingEvent != null) return DeliveryTrigger.completionPrompt;
    if (followUpUsed) return DeliveryTrigger.followUp;
    return DeliveryTrigger.arrival;
  }
}

/// Factual counts across projected occurrences.
@immutable
final class HabitSummary {
  const HabitSummary({
    required this.total,
    required this.prayedBeforeWindow,
    required this.prayedWithinWindow,
    required this.prayedAfterWindow,
    required this.preparing,
    required this.preparationStartedCount,
    required this.unresolved,
    required this.adherenceBeforePlanned,
    required this.adherenceAtPlanned,
    required this.adherenceAfterPlanned,
  });

  factory HabitSummary.fromEntries(Iterable<HabitOccurrenceEntry> entries) {
    var total = 0;
    var prayedBeforeWindow = 0;
    var prayedWithinWindow = 0;
    var prayedAfterWindow = 0;
    var preparing = 0;
    var preparationStartedCount = 0;
    var unresolved = 0;
    var adherenceBeforePlanned = 0;
    var adherenceAtPlanned = 0;
    var adherenceAfterPlanned = 0;

    for (final entry in entries) {
      total++;
      if (entry.preparingEvent != null) {
        preparationStartedCount++;
      }
      switch (entry.routineStartAdherence) {
        case PlanAdherence.beforePlannedTime:
          adherenceBeforePlanned++;
        case PlanAdherence.atPlannedTime:
          adherenceAtPlanned++;
        case PlanAdherence.afterPlannedTime:
          adherenceAfterPlanned++;
        case null:
          break;
      }
      switch (entry.status) {
        case PrayerStatus.prayed:
          switch (entry.timing) {
            case PrayerTiming.beforeWindow:
              prayedBeforeWindow++;
            case PrayerTiming.withinWindow:
              prayedWithinWindow++;
            case PrayerTiming.afterWindow:
              prayedAfterWindow++;
            case null:
              break;
          }
        case PrayerStatus.preparing:
          preparing++;
        case PrayerStatus.unresolved:
          unresolved++;
      }
    }

    return HabitSummary(
      total: total,
      prayedBeforeWindow: prayedBeforeWindow,
      prayedWithinWindow: prayedWithinWindow,
      prayedAfterWindow: prayedAfterWindow,
      preparing: preparing,
      preparationStartedCount: preparationStartedCount,
      unresolved: unresolved,
      adherenceBeforePlanned: adherenceBeforePlanned,
      adherenceAtPlanned: adherenceAtPlanned,
      adherenceAfterPlanned: adherenceAfterPlanned,
    );
  }

  final int total;
  final int prayedBeforeWindow;
  final int prayedWithinWindow;
  final int prayedAfterWindow;
  final int preparing;

  /// Count of occurrences where `Begin preparation` was recorded, regardless
  /// of whether a later `I prayed` check-in followed.
  final int preparationStartedCount;
  final int unresolved;
  final int adherenceBeforePlanned;
  final int adherenceAtPlanned;
  final int adherenceAfterPlanned;

  int get prayed => prayedBeforeWindow + prayedWithinWindow + prayedAfterWindow;

  int get startedByPlannedTime => adherenceBeforePlanned + adherenceAtPlanned;
}

/// Factual habit history projected from immutable occurrence snapshots and
/// voluntary check-in events.
@immutable
final class HabitHistory {
  HabitHistory({
    required List<HabitOccurrenceEntry> entries,
    required this.summary,
    this.referenceDate,
  }) : entries = List.unmodifiable(entries);

  factory HabitHistory.project({
    required List<OccurrenceSnapshot> snapshots,
    required List<CheckInEvent> events,
    required Set<String> followUpUsedIds,
    required DateTime now,
    LocalDate? referenceDate,
    List<StrictLockRecord> strictLocks = const [],
  }) {
    if (!now.isUtc) {
      throw ArgumentError.value(now, 'now', 'must be UTC');
    }
    final eventsByOccurrence = <String, List<CheckInEvent>>{};
    for (final event in events) {
      (eventsByOccurrence[event.occurrenceId] ??= []).add(event);
    }

    // The latest lock asked for each occurrence.
    final lockByOccurrence = <String, StrictLockRecord>{};
    for (final lock in strictLocks) {
      final current = lockByOccurrence[lock.occurrenceId];
      if (current == null || lock.at.isAfter(current.at)) {
        lockByOccurrence[lock.occurrenceId] = lock;
      }
    }

    final projected = <HabitOccurrenceEntry>[];
    for (final snapshot in snapshots) {
      final occurrenceEvents = eventsByOccurrence[snapshot.id] ?? const [];
      if (snapshot.actionAt.isAfter(now) && occurrenceEvents.isEmpty) {
        continue;
      }
      projected.add(
        HabitOccurrenceEntry.fromSnapshot(
          snapshot: snapshot,
          events: occurrenceEvents,
          followUpUsed: followUpUsedIds.contains(snapshot.id),
          strictLock: lockByOccurrence[snapshot.id],
        ),
      );
    }

    projected.sort((a, b) {
      final byAction = b.snapshot.actionAt.compareTo(a.snapshot.actionAt);
      if (byAction != 0) return byAction;
      final byDate = b.snapshot.localDate.compareTo(a.snapshot.localDate);
      if (byDate != 0) return byDate;
      return b.snapshot.prayer.index.compareTo(a.snapshot.prayer.index);
    });

    return HabitHistory(
      entries: projected,
      summary: HabitSummary.fromEntries(projected),
      referenceDate: referenceDate ?? LocalDate(now.year, now.month, now.day),
    );
  }

  final List<HabitOccurrenceEntry> entries;
  final HabitSummary summary;
  final LocalDate? referenceDate;

  List<HabitOccurrenceEntry> filter({
    Prayer? prayer,
    HistoryPeriod period = HistoryPeriod.all,
    LocalDate? referenceDate,
  }) => [
    for (final entry in entries)
      if ((prayer == null || entry.snapshot.prayer == prayer) &&
          (referenceDate == null ||
              period.includes(entry.snapshot.localDate, referenceDate)))
        entry,
  ];

  List<HabitOccurrenceEntry> byPrayer(Prayer prayer) => filter(prayer: prayer);

  HabitSummary summaryFor(
    Prayer? prayer, {
    HistoryPeriod period = HistoryPeriod.all,
    LocalDate? referenceDate,
  }) => HabitSummary.fromEntries(
    filter(prayer: prayer, period: period, referenceDate: referenceDate),
  );
}
