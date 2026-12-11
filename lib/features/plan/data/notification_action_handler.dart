import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:uuid/uuid.dart';

import '../../../core/bootstrap.dart';
import '../../schedule/data/adhan_prayer_times_calculator.dart';
import '../../schedule/data/drift_profile_repository.dart';
import '../../schedule/data/iana_zone_converter.dart';
import '../application/prayer_action_plan_coordinator.dart';
import '../domain/arrival.dart';
import '../domain/occurrence_planner.dart';
import '../domain/plan_ports.dart';
import 'device_admin_strict_lock.dart';
import 'device_silence_control.dart';
import 'drift_silence_settings_repository.dart';
import 'drift_notification_wording_repository.dart';
import 'drift_plan_store.dart';
import 'local_notification_scheduler.dart';

/// Handles notification action buttons tapped when the app is sleeping or
/// terminated, running in a background Flutter isolate without launching UI.
@pragma('vm:entry-point')
Future<void> khushuBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  WidgetsFlutterBinding.ensureInitialized();
  final payload = ReminderPayload.tryDecode(response.payload);
  final action = ArrivalAction.tryById(response.actionId);
  if (payload == null || action == null) return;

  final database = await openLocalDatabase(background: false);
  final scheduler = LocalNotificationScheduler();
  try {
    final store = DriftPlanStore(database);
    final zones = IanaZoneConverter();
    const calculator = AdhanPrayerTimesCalculator();
    final coordinator = PrayerActionPlanCoordinator(
      profiles: DriftProfileRepository(database),
      plans: store,
      occurrences: store,
      reminders: scheduler,
      strictLock: const DeviceAdminStrictLock(),
      silence: const DeviceSilenceControl(),
      silenceSettings: DriftSilenceSettingsRepository(database),
      wording: DriftNotificationWordingRepository(database),
      planner: OccurrencePlanner(calculator: calculator, zones: zones),
      zones: zones,
      clock: DateTime.now,
      newId: const Uuid().v4,
    );
    await coordinator.handleArrivalAction(
      occurrenceId: payload.occurrenceId,
      action: action,
      idempotencyKey: payload.idempotencyKeyFor(action),
    );
  } finally {
    scheduler.dispose();
    await database.close();
  }
}
