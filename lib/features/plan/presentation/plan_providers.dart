import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../schedule/presentation/schedule_providers.dart';
import '../application/prayer_action_plan_coordinator.dart';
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

final planCoordinatorProvider = Provider<PrayerActionPlanCoordinator>(
  (ref) => PrayerActionPlanCoordinator(
    profiles: ref.watch(profileRepositoryProvider),
    plans: ref.watch(actionPlanRepositoryProvider),
    occurrences: ref.watch(occurrenceStoreProvider),
    reminders: ref.watch(reminderSchedulerProvider),
    planner: OccurrencePlanner(
      calculator: ref.watch(calculatorProvider),
      zones: ref.watch(zoneConverterProvider),
    ),
    zones: ref.watch(zoneConverterProvider),
    clock: ref.watch(clockProvider),
    newId: const Uuid().v4,
  ),
);

/// The plan and its upcoming reminders. Loading it rebuilds the reminders,
/// so they are refreshed whenever the app starts or the profile changes.
final planStatusProvider = FutureProvider<PlanStatus>((ref) async {
  await ref.watch(todayScheduleProvider.future);
  return ref.watch(planCoordinatorProvider).rebuild();
}, retry: (retryCount, error) => null);
