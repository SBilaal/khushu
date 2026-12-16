import 'dart:convert';

import 'package:meta/meta.dart';

import 'arrival.dart';
import 'notification_wording.dart';
import 'check_in.dart';
import 'occurrence.dart';
import 'prayer_action_plan.dart';
import 'silence.dart';
import 'strict_lock.dart';

/// Remembers the lock-screen wording chosen on this device.
abstract interface class NotificationWordingRepository {
  /// The saved choice, or [NotificationWording.detailed] if none was made.
  Future<NotificationWording> load();

  Future<void> save(NotificationWording wording);
}

/// Remembers which prayers silence the phone, on this device only.
abstract interface class SilenceSettingsRepository {
  /// The saved settings, or none on.
  Future<SilenceSettings> load();

  Future<void> save(SilenceSettings settings);
}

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

  /// Every Strict lock asked for and not since cancelled, past and future.
  Future<List<StrictLockRecord>> strictLocks();

  /// Every silence window planned and not since cancelled, past and future.
  Future<List<SilenceWindowRecord>> silenceWindows();

  /// Applies every change in one transaction.
  Future<void> apply({
    List<OccurrenceSnapshot> addSnapshots = const [],
    List<String> removeSnapshotIds = const [],
    List<ScheduledDelivery> addDeliveries = const [],
    List<int> removeDeliveryIds = const [],
    List<CheckInEvent> addEvents = const [],
    List<String> markFollowUpOccurrenceIds = const [],
    List<StrictLockRecord> addStrictLocks = const [],
    List<int> removeStrictLockIds = const [],
    List<SilenceWindowRecord> addSilenceWindows = const [],
    List<int> removeSilenceWindowIds = const [],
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
    this.focused = false,
  });

  final String occurrenceId;
  final DeliveryTrigger trigger;
  final int deliveryId;

  /// A Focused reminder: Android may show its Arrival over the lock screen
  /// (read by `MainActivity.kt`).
  final bool focused;

  String encode() => jsonEncode({
    'occurrenceId': occurrenceId,
    'trigger': trigger.name,
    'deliveryId': deliveryId,
    if (focused) 'focused': true,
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
        focused: decoded['focused'] == true,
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
      other.deliveryId == deliveryId &&
      other.focused == focused;

  @override
  int get hashCode => Object.hash(occurrenceId, trigger, deliveryId, focused);
}

/// A notification response delivered from the OS (body tap or action button).
@immutable
final class ReminderResponse {
  const ReminderResponse({required this.payload, this.action});

  final ReminderPayload payload;

  /// Null when the user tapped the notification body itself.
  final ArrivalAction? action;
}

/// How strongly a reminder presents itself.
enum ReminderPresentation {
  /// An ordinary notification.
  standard,

  /// Focused, high priority (heads-up on Android), never full screen:
  /// follow-ups, completion prompts and any Discreet Focused reminder.
  priority,

  /// A Focused Arrival: full screen on Android where allowed, otherwise the
  /// same high-priority notification.
  takeover,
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
    this.presentation = ReminderPresentation.standard,
  });

  final int id;
  final String occurrenceId;
  final DeliveryTrigger trigger;
  final DateTime at;
  final String title;
  final String body;
  final List<ArrivalAction> actions;
  final ReminderPresentation presentation;

  ReminderPayload get payload => ReminderPayload(
    occurrenceId: occurrenceId,
    trigger: trigger,
    deliveryId: id,
    focused: presentation == ReminderPresentation.takeover,
  );
}

/// The OS notification system. Scheduling an existing [ReminderRequest.id]
/// replaces it.
abstract interface class ReminderScheduler {
  Stream<ReminderResponse> get responses;

  Future<ReminderResponse?> launchResponse();

  Future<void> schedule(ReminderRequest request);

  /// Makes sure the OS holds each of [requests], scheduling only those it
  /// is missing or holds in a different form. The app calls it on every
  /// start and resume, so it must stay cheap when nothing has changed.
  Future<void> scheduleAll(List<ReminderRequest> requests);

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

  /// Whether a focused reminder can take over the screen (Android full-screen
  /// intents). Always false on iPhone. Read live.
  Future<bool> fullScreenAllowed();

  /// True when the phone maker's own lock-screen or background-window
  /// permission (Xiaomi) is what blocks the takeover. Always false
  /// elsewhere. Read live.
  Future<bool> fullScreenBlockedByMaker();

  /// Opens the setting that grants full-screen reminders.
  Future<void> openFullScreenSettings();

  /// Stops showing Khushu' over the lock screen after a full-screen Arrival,
  /// so nothing else in the app is reachable without unlocking.
  Future<void> releaseLockScreen();

  /// What this phone's maker does to Khushu' in the background that can hold
  /// or drop reminders. Read live; empty where nothing is known to apply.
  Future<Set<BackgroundLimit>> backgroundLimits();

  /// Opens the setting that lifts [limit].
  Future<void> openBackgroundSettings(BackgroundLimit limit);
}

/// A phone maker's background restriction that can hold or drop reminders,
/// beyond Android's own. Only Xiaomi (MIUI/HyperOS) is read so far.
enum BackgroundLimit {
  /// Battery saver is not "No restrictions": the app is frozen once the
  /// screen is off and its alarms are held until the screen turns on.
  batterySaver,

  /// Autostart is off: once the app's process is gone, nothing starts it to
  /// show a reminder.
  autostartOff,
}

/// Strict was asked for while some requirements are [missing]. Nothing was
/// saved or scheduled.
final class StrictNotReady implements Exception {
  const StrictNotReady(this.missing);

  final Set<StrictRequirement> missing;

  @override
  String toString() => 'StrictNotReady(${missing.map((r) => r.name)})';
}

/// Android's Device Admin screen lock, used by Strict Arrival. Never knows
/// or bypasses the device credential: the user unlocks as they always do.
abstract interface class StrictLock {
  /// Whether the user has turned Khushu' on as a Device Admin. Read live.
  Future<bool> deviceAdminActive();

  /// Opens Android's own screen where the user can turn Khushu' on as a
  /// Device Admin. Returns once it is shown; read [deviceAdminActive] after.
  Future<void> requestDeviceAdmin();

  /// Turns Khushu' off as a Device Admin, so it can be uninstalled.
  Future<void> removeDeviceAdmin();

  /// Makes [locks] the phone's complete set of Strict locks: each is set
  /// as an exact alarm, and any other lock it holds is cancelled. An empty
  /// list cancels them all.
  Future<void> scheduleLocks(List<StrictLockRequest> locks);

  /// What the phone logged when locks came due, oldest first, since they
  /// were last acknowledged. Reading removes nothing.
  Future<List<StrictLockReport>> pendingAttempts();

  /// Removes the attempts for lock [ids] from the phone's log, once they
  /// are saved. Attempts logged since the read are kept.
  Future<void> acknowledgeAttempts(List<int> ids);
}

/// The phone's [attempt] at lock [id].
typedef StrictLockReport = ({int id, StrictLockAttempt attempt});

/// A Strict lock the phone should make at [at].
@immutable
final class StrictLockRequest {
  const StrictLockRequest({required this.id, required this.at});

  final int id;
  final DateTime at;
}

/// Android Do Not Disturb, held for a silence window and then put back.
/// The phone applies and restores each window itself at its times, even
/// when Khushu' is not running, and logs what it observed.
abstract interface class SilenceControl {
  /// Whether the user has given Khushu' Do Not Disturb access. Read live.
  Future<bool> accessGranted();

  /// Opens the system screen where that access is given.
  Future<void> openAccessSettings();

  /// Makes [windows] the complete set of windows still to start. A window
  /// that has already started is never cancelled by this: its end, and the
  /// restore, always happen.
  Future<void> scheduleWindows(List<SilenceWindowRequest> windows);

  /// The windows holding the phone quiet right now.
  Future<List<ActiveSilence>> activeWindows();

  /// Ends window [id] now, restoring the setting from before it, unless
  /// the person has changed it since.
  Future<void> endNow(int id);

  /// Starts and ends the phone logged since they were last acknowledged,
  /// oldest first. Reading removes nothing.
  Future<List<SilenceReport>> pendingReports();

  /// Removes the reports for these windows and phases once saved.
  Future<void> acknowledgeReports(List<({int id, String phase})> reports);
}
