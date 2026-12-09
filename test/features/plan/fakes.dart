import 'dart:async';

import 'package:khushu/features/plan/domain/check_in.dart';
import 'package:khushu/features/plan/domain/notification_wording.dart';
import 'package:khushu/features/plan/domain/occurrence.dart';
import 'package:khushu/features/plan/domain/plan_ports.dart';
import 'package:khushu/features/plan/domain/prayer_action_plan.dart';

final class InMemoryPlanStore implements ActionPlanRepository, OccurrenceStore {
  PrayerActionPlan? plan;
  final Map<String, OccurrenceSnapshot> snapshotsById = {};
  final Map<int, ScheduledDelivery> deliveriesById = {};
  final Map<String, CheckInEvent> eventsById = {};
  final Set<String> followUpIds = {};

  /// Runs before each write, to stand in for another process (such as the
  /// background notification isolate) writing between a read and a write.
  Future<void> Function()? beforeApply;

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
  Future<List<CheckInEvent>> events() async => eventsById.values.toList();

  @override
  Future<Set<String>> followUpOccurrenceIds() async => Set.of(followUpIds);

  @override
  Future<void> apply({
    List<OccurrenceSnapshot> addSnapshots = const [],
    List<String> removeSnapshotIds = const [],
    List<ScheduledDelivery> addDeliveries = const [],
    List<int> removeDeliveryIds = const [],
    List<CheckInEvent> addEvents = const [],
    List<String> markFollowUpOccurrenceIds = const [],
  }) async {
    final hook = beforeApply;
    beforeApply = null;
    await hook?.call();
    removeSnapshotIds.forEach(snapshotsById.remove);
    removeDeliveryIds.forEach(deliveriesById.remove);
    for (final s in addSnapshots) {
      snapshotsById[s.id] = s;
    }
    for (final d in addDeliveries) {
      deliveriesById[d.id] = d;
    }
    for (final e in addEvents) {
      final duplicate = eventsById.values.any(
        (existing) =>
            existing.idempotencyKey == e.idempotencyKey ||
            (existing.occurrenceId == e.occurrenceId &&
                (existing.type == e.type ||
                    // Like the database: no preparation after "I prayed".
                    existing.type == CheckInEventType.prayed)),
      );
      if (!duplicate) {
        eventsById[e.id] = e;
      }
    }
    followUpIds.addAll(markFollowUpOccurrenceIds);
  }
}

/// Behaves like the OS: one pending notification per id.
final class FakeReminderScheduler implements ReminderScheduler {
  FakeReminderScheduler({
    this.allowed = true,
    this.grantOnRequest = true,
    this.initialLaunchResponse,
  });

  bool allowed;
  bool grantOnRequest;
  ReminderResponse? initialLaunchResponse;
  var permissionRequests = 0;
  var settingsOpened = 0;

  /// Whether reminders can be scheduled to the minute (Android's "Alarms &
  /// reminders" access).
  bool exactAllowed = true;
  var exactSettingsOpened = 0;

  /// Whether Android lets Khushu' show a reminder full screen.
  bool fullScreen = true;
  var fullScreenSettingsOpened = 0;
  Set<BackgroundLimit> limits = {};
  final backgroundSettingsOpened = <BackgroundLimit>[];
  var lockScreenReleases = 0;
  final Map<int, ReminderRequest> pending = {};
  final StreamController<ReminderResponse> _responses =
      StreamController<ReminderResponse>.broadcast();

  @override
  Stream<ReminderResponse> get responses => _responses.stream;

  @override
  Future<ReminderResponse?> launchResponse() async {
    final response = initialLaunchResponse;
    initialLaunchResponse = null;
    return response;
  }

  void simulateResponse(ReminderResponse response) => _responses.add(response);

  @override
  Future<void> schedule(ReminderRequest request) async =>
      pending[request.id] = request;

  @override
  Future<void> cancel(int id) async => pending.remove(id);

  @override
  Future<bool> notificationsAllowed() async => allowed;

  @override
  Future<void> openNotificationSettings() async => settingsOpened++;

  @override
  Future<bool> exactTimingAllowed() async => exactAllowed;

  @override
  Future<void> openExactTimingSettings() async => exactSettingsOpened++;

  @override
  Future<bool> fullScreenAllowed() async => fullScreen;

  @override
  Future<void> openFullScreenSettings() async => fullScreenSettingsOpened++;

  @override
  Future<Set<BackgroundLimit>> backgroundLimits() async => {...limits};

  @override
  Future<void> openBackgroundSettings(BackgroundLimit limit) async =>
      backgroundSettingsOpened.add(limit);

  @override
  Future<void> releaseLockScreen() async => lockScreenReleases++;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    if (grantOnRequest) allowed = true;
    return allowed;
  }
}

/// Keeps the lock-screen wording choice in memory.
final class InMemoryNotificationWordingRepository
    implements NotificationWordingRepository {
  InMemoryNotificationWordingRepository([this.saved]);

  NotificationWording? saved;

  @override
  Future<NotificationWording> load() async =>
      saved ?? NotificationWording.detailed;

  @override
  Future<void> save(NotificationWording wording) async => saved = wording;
}
