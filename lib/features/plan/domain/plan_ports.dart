import 'occurrence.dart';
import 'prayer_action_plan.dart';

/// Persists the single active plan on this device.
abstract interface class ActionPlanRepository {
  Future<PrayerActionPlan?> loadPlan();

  Future<void> savePlan(PrayerActionPlan plan);

  Future<void> clearPlan();
}

/// Persists occurrence snapshots and the deliveries scheduled for them.
abstract interface class OccurrenceStore {
  Future<List<OccurrenceSnapshot>> snapshots();

  Future<List<ScheduledDelivery>> deliveries();

  /// Applies every change in one transaction.
  Future<void> apply({
    List<OccurrenceSnapshot> addSnapshots = const [],
    List<String> removeSnapshotIds = const [],
    List<ScheduledDelivery> addDeliveries = const [],
    List<int> removeDeliveryIds = const [],
  });
}

/// A notification the OS should show at [at].
final class ReminderRequest {
  const ReminderRequest({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime at;
  final String title;
  final String body;
}

/// The OS notification system. Scheduling an existing [ReminderRequest.id]
/// replaces it.
abstract interface class ReminderScheduler {
  Future<void> schedule(ReminderRequest request);

  Future<void> cancel(int id);

  /// Whether the user currently allows this app's notifications.
  Future<bool> notificationsAllowed();

  /// Asks the user, where the platform allows asking; returns the result.
  Future<bool> requestPermission();
}
