import 'package:meta/meta.dart';

import 'check_in.dart';
import 'occurrence.dart';

/// User actions available during the arrival state machine.
enum ArrivalAction {
  beginPreparation(
    'begin_preparation',
    'Begin preparation',
    'Begin preparation',
  ),
  prayed('prayed', 'I prayed', 'I prayed'),
  remindInFiveMinutes('remind_5m', 'Remind me in 5 minutes', 'Remind in 5 min');

  const ArrivalAction(this.id, this.label, this.notificationLabel);

  final String id;
  final String label;
  final String notificationLabel;

  static ArrivalAction? tryById(String? id) {
    if (id == null) return null;
    for (final action in values) {
      if (action.id == id) return action;
    }
    return null;
  }
}

/// Actions permitted at each delivery stage.
extension DeliveryTriggerActions on DeliveryTrigger {
  List<ArrivalAction> get actions => switch (this) {
    DeliveryTrigger.arrival => const [
      ArrivalAction.beginPreparation,
      ArrivalAction.prayed,
      ArrivalAction.remindInFiveMinutes,
    ],
    DeliveryTrigger.followUp => const [
      ArrivalAction.beginPreparation,
      ArrivalAction.prayed,
    ],
    DeliveryTrigger.completionPrompt => const [ArrivalAction.prayed],
  };
}

/// Snapshot and current arrival state for presenting an occurrence prompt.
@immutable
final class ArrivalPrompt {
  ArrivalPrompt({
    required this.snapshot,
    required this.stage,
    required this.status,
    this.canScheduleFollowUpWork = true,
    this.preparingEvent,
    this.prayedEvent,
  }) : availableActions = switch (status) {
         PrayerStatus.prayed => const [],
         PrayerStatus.preparing => const [ArrivalAction.prayed],
         PrayerStatus.unresolved =>
           canScheduleFollowUpWork
               ? stage.actions
               : const [ArrivalAction.prayed],
       };

  factory ArrivalPrompt.fromEntry(
    HabitOccurrenceEntry entry, {
    required bool canScheduleFollowUpWork,
  }) => ArrivalPrompt(
    snapshot: entry.snapshot,
    stage: entry.currentArrivalStage,
    status: entry.status,
    canScheduleFollowUpWork: canScheduleFollowUpWork,
    preparingEvent: entry.preparingEvent,
    prayedEvent: entry.prayedEvent,
  );

  final OccurrenceSnapshot snapshot;
  final DeliveryTrigger stage;
  final PrayerStatus status;
  final bool canScheduleFollowUpWork;
  final List<ArrivalAction> availableActions;
  final CheckInEvent? preparingEvent;
  final CheckInEvent? prayedEvent;
}

/// Outcome of handling an arrival action.
enum ArrivalActionOutcome {
  recorded,
  alreadyRecorded,
  followUpScheduled,
  followUpAlreadyUsed,
  alreadyTerminal,
  occurrenceNotFound,
}

/// Result returned by the coordinator after processing an arrival action.
@immutable
final class ArrivalActionResult {
  const ArrivalActionResult({
    required this.outcome,
    this.event,
    this.scheduledDelivery,
    this.cancelledDeliveryIds = const [],
  });

  final ArrivalActionOutcome outcome;
  final CheckInEvent? event;
  final ScheduledDelivery? scheduledDelivery;
  final List<int> cancelledDeliveryIds;
}
