import 'dart:convert';

import 'package:meta/meta.dart';

import 'arrival.dart';
import 'check_in.dart';
import 'occurrence.dart';
import 'prayer_action_plan.dart';

/// Persists the single active plan on this device.
abstract interface class ActionPlanRepository {
  Future<PrayerActionPlan?> loadPlan();

  Future<void> savePlan(PrayerActionPlan plan);

  Future<void> clearPlan();
}

/// Persists occurrence snapshots, deliveries, voluntary check-in events, and
/// one-time follow-up markers.
abstract interface class OccurrenceStore {
  Future<List<OccurrenceSnapshot>> snapshots();

  Future<List<ScheduledDelivery>> deliveries();

  Future<List<CheckInEvent>> events();

  Future<Set<String>> followUpOccurrenceIds();

  /// Applies every change in one transaction.
  Future<void> apply({
    List<OccurrenceSnapshot> addSnapshots = const [],
    List<String> removeSnapshotIds = const [],
    List<ScheduledDelivery> addDeliveries = const [],
    List<int> removeDeliveryIds = const [],
    List<CheckInEvent> addEvents = const [],
    List<String> markFollowUpOccurrenceIds = const [],
  });
}

/// Structured payload attached to an OS reminder so taps and actions resolve
/// deterministically to an occurrence and stage.
@immutable
final class ReminderPayload {
  const ReminderPayload({
    required this.occurrenceId,
    required this.trigger,
    required this.deliveryId,
  });

  final String occurrenceId;
  final DeliveryTrigger trigger;
  final int deliveryId;

  String encode() => jsonEncode({
    'occurrenceId': occurrenceId,
    'trigger': trigger.name,
    'deliveryId': deliveryId,
  });

  String idempotencyKeyFor(ArrivalAction action) =>
      'notification:$deliveryId:${action.id}';

  static ReminderPayload? tryDecode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final occurrenceId = decoded['occurrenceId'];
      final triggerName = decoded['trigger'];
      final deliveryId = decoded['deliveryId'];
      if (occurrenceId is! String ||
          triggerName is! String ||
          deliveryId is! int) {
        return null;
      }
      final trigger = DeliveryTrigger.values.byName(triggerName);
      return ReminderPayload(
        occurrenceId: occurrenceId,
        trigger: trigger,
        deliveryId: deliveryId,
      );
    } on Object {
      return null;
    }
  }

  @override
  bool operator ==(Object other) =>
      other is ReminderPayload &&
      other.occurrenceId == occurrenceId &&
      other.trigger == trigger &&
      other.deliveryId == deliveryId;

  @override
  int get hashCode => Object.hash(occurrenceId, trigger, deliveryId);
}

/// A notification response delivered from the OS (body tap or action button).
@immutable
final class ReminderResponse {
  const ReminderResponse({required this.payload, this.action});

  final ReminderPayload payload;

  /// Null when the user tapped the notification body itself.
  final ArrivalAction? action;
}

/// A notification the OS should show at [at].
final class ReminderRequest {
  const ReminderRequest({
    required this.id,
    required this.occurrenceId,
    required this.trigger,
    required this.at,
    required this.title,
    required this.body,
    required this.actions,
  });

  final int id;
  final String occurrenceId;
  final DeliveryTrigger trigger;
  final DateTime at;
  final String title;
  final String body;
  final List<ArrivalAction> actions;

  ReminderPayload get payload => ReminderPayload(
    occurrenceId: occurrenceId,
    trigger: trigger,
    deliveryId: id,
  );
}

/// The OS notification system. Scheduling an existing [ReminderRequest.id]
/// replaces it.
abstract interface class ReminderScheduler {
  Stream<ReminderResponse> get responses;

  Future<ReminderResponse?> launchResponse();

  Future<void> schedule(ReminderRequest request);

  Future<void> cancel(int id);

  /// Whether the user currently allows this app's notifications.
  Future<bool> notificationsAllowed();

  /// Asks the user, where the platform allows asking; returns the result.
  Future<bool> requestPermission();

  /// Opens this app's notification settings, for when asking again is no
  /// longer allowed (Android after a second refusal, iOS after the first).
  Future<void> openNotificationSettings();

  /// Whether reminders are scheduled to the minute. Android needs "Alarms &
  /// reminders" access for that; without it they can arrive up to about an
  /// hour late. Read live, since the user can change it at any time.
  Future<bool> exactTimingAllowed();

  /// Opens the setting that grants exact timing.
  Future<void> openExactTimingSettings();
}
