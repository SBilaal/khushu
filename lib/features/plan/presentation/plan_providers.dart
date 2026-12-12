import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../schedule/presentation/schedule_providers.dart';
import '../application/prayer_action_plan_coordinator.dart';
import '../domain/arrival.dart';
import '../domain/check_in.dart';
import '../domain/notification_wording.dart';
import '../domain/occurrence_planner.dart';
import '../domain/plan_ports.dart';

/// Wiring only. Storage and notifications are overridden when the app starts
/// and in tests.
final actionPlanRepositoryProvider = Provider<ActionPlanRepository>(
  (ref) => throw StateError('actionPlanRepositoryProvider must be overridden.'),
);

final occurrenceStoreProvider = Provider<OccurrenceStore>(
  (ref) => throw StateError('occurrenceStoreProvider must be overridden.'),
);

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => throw StateError('reminderSchedulerProvider must be overridden.'),
);

final strictLockProvider = Provider<StrictLock>(
  (ref) => throw StateError('strictLockProvider must be overridden.'),
);

final silenceControlProvider = Provider<SilenceControl>(
  (ref) => throw StateError('silenceControlProvider must be overridden.'),
);

final silenceSettingsRepositoryProvider = Provider<SilenceSettingsRepository>(
  (ref) =>
      throw StateError('silenceSettingsRepositoryProvider must be overridden.'),
);

final notificationWordingRepositoryProvider =
    Provider<NotificationWordingRepository>(
      (ref) => throw StateError(
        'notificationWordingRepositoryProvider must be overridden.',
      ),
    );

final planCoordinatorProvider = Provider<PrayerActionPlanCoordinator>(
  (ref) => PrayerActionPlanCoordinator(
    profiles: ref.watch(profileRepositoryProvider),
    plans: ref.watch(actionPlanRepositoryProvider),
    occurrences: ref.watch(occurrenceStoreProvider),
    reminders: ref.watch(reminderSchedulerProvider),
    strictLock: ref.watch(strictLockProvider),
    silence: ref.watch(silenceControlProvider),
    silenceSettings: ref.watch(silenceSettingsRepositoryProvider),
    wording: ref.watch(notificationWordingRepositoryProvider),
    planner: OccurrencePlanner(
      calculator: ref.watch(calculatorProvider),
      zones: ref.watch(zoneConverterProvider),
    ),
    zones: ref.watch(zoneConverterProvider),
    clock: ref.watch(clockProvider),
    newId: const Uuid().v4,
  ),
);

/// The lock-screen wording chosen on this device.
final notificationWordingProvider = FutureProvider<NotificationWording>(
  (ref) => ref.watch(notificationWordingRepositoryProvider).load(),
  retry: (retryCount, error) => null,
);

/// The plan and its upcoming reminders. Loading it rebuilds the reminders,
/// so they are refreshed whenever the app starts or the profile changes.
final planStatusProvider = FutureProvider<PlanStatus>((ref) async {
  await ref.watch(todayScheduleProvider.future);
  return ref.watch(planCoordinatorProvider).rebuild();
}, retry: (retryCount, error) => null);

/// Factual habit history projected from immutable snapshots and check-in events.
final habitHistoryProvider = FutureProvider<HabitHistory>((ref) async {
  await ref.watch(planStatusProvider.future);
  return ref.watch(planCoordinatorProvider).habitHistory();
}, retry: (retryCount, error) => null);

/// Check-ins still open for a late "I prayed" (mockup `6g`), newest first.
final openCheckInsProvider = FutureProvider<List<HabitOccurrenceEntry>>((
  ref,
) async {
  await ref.watch(planStatusProvider.future);
  return ref.watch(planCoordinatorProvider).openCheckIns();
}, retry: (retryCount, error) => null);

/// Arrival prompt state for a single occurrence snapshot.
final arrivalPromptProvider = FutureProvider.family<ArrivalPrompt?, String>((
  ref,
  occurrenceId,
) async {
  await ref.watch(planStatusProvider.future);
  return ref.watch(planCoordinatorProvider).arrivalPrompt(occurrenceId);
}, retry: (retryCount, error) => null);

/// Refreshes plan status, habit history, and an optional arrival prompt after
/// an action mutates local state.
void invalidatePlanAndHistory(WidgetRef ref, [String? occurrenceId]) {
  ref.invalidate(planStatusProvider);
  ref.invalidate(habitHistoryProvider);
  ref.invalidate(openCheckInsProvider);
  if (occurrenceId != null) {
    ref.invalidate(arrivalPromptProvider(occurrenceId));
  }
}
