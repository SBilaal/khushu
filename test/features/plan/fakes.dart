import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';

final class InMemoryPlanStore implements ActionPlanRepository, OccurrenceStore {
  PrayerActionPlan? plan;
  final Map<String, OccurrenceSnapshot> snapshotsById = {};
  final Map<int, ScheduledDelivery> deliveriesById = {};

  @override
  Future<PrayerActionPlan?> loadPlan() async => plan;

  @override
  Future<void> savePlan(PrayerActionPlan plan) async => this.plan = plan;

  @override
  Future<void> clearPlan() async => plan = null;

  @override
  Future<List<OccurrenceSnapshot>> snapshots() async =>
      snapshotsById.values.toList();

  @override
  Future<List<ScheduledDelivery>> deliveries() async =>
      deliveriesById.values.toList();

  @override
  Future<void> apply({
    List<OccurrenceSnapshot> addSnapshots = const [],
    List<String> removeSnapshotIds = const [],
    List<ScheduledDelivery> addDeliveries = const [],
    List<int> removeDeliveryIds = const [],
  }) async {
    removeSnapshotIds.forEach(snapshotsById.remove);
    removeDeliveryIds.forEach(deliveriesById.remove);
    for (final s in addSnapshots) {
      snapshotsById[s.id] = s;
    }
    for (final d in addDeliveries) {
      deliveriesById[d.id] = d;
    }
  }
}

/// Behaves like the OS: one pending notification per id.
final class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({this.allowed = true, this.grantOnRequest = true});

  bool allowed;
  bool grantOnRequest;
  var permissionRequests = 0;
  final Map<int, ReminderRequest> pending = {};

  @override
  Future<void> schedule(ReminderRequest request) async =>
      pending[request.id] = request;

  @override
  Future<void> cancel(int id) async => pending.remove(id);

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grantOnRequest) allowed = true;
    return allowed;
  }
}
