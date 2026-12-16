import '../../schedule/domain/daily_schedule.dart';
import '../../schedule/domain/ports.dart';
import '../domain/arrival.dart';
import '../domain/check_in.dart';
import '../domain/notification_wording.dart';
import '../domain/occurrence.dart';
import '../domain/occurrence_planner.dart';
import '../domain/plan_ports.dart';
import '../domain/prayer_action_plan.dart';
import '../domain/silence.dart';
import '../domain/strict_lock.dart';

/// An upcoming reminder and the occurrence it belongs to.
typedef UpcomingReminder = ({
  OccurrenceSnapshot occurrence,
  ScheduledDelivery delivery,
});

/// What the app shows about the plan.
final class PlanStatus {
  PlanStatus({
    required this.plan,
    required this.upcoming,
    required this.notificationsAllowed,
    this.exactTimingAllowed = true,
    this.fullScreenAllowed = false,
    this.fullScreenBlockedByMaker = false,
    this.wording = NotificationWording.detailed,
    this.backgroundLimits = const {},
    this.deviceAdminActive = false,
    SilenceSettings? silence,
    this.silenceAccess = false,
    this.activeSilence,
  }) : silence = silence ?? SilenceSettings();

  /// Null when no plan is armed.
  final PrayerActionPlan? plan;

  /// Soonest first.
  final List<UpcomingReminder> upcoming;
  final bool notificationsAllowed;

  /// False when reminders can arrive up to about an hour late.
  final bool exactTimingAllowed;

  /// Whether a Focused reminder can take over the screen on this phone.
  final bool fullScreenAllowed;

  /// Whether the phone maker's own permissions (Xiaomi: show on lock
  /// screen, background windows) are what stop the takeover.
  final bool fullScreenBlockedByMaker;

  final NotificationWording wording;

  /// Maker restrictions that can hold or drop reminders on this phone.
  final Set<BackgroundLimit> backgroundLimits;

  /// Whether Khushu' is a Device Admin on this phone, read live.
  final bool deviceAdminActive;

  /// Which prayers silence the phone on this device.
  final SilenceSettings silence;

  /// Whether Khushu' has Do Not Disturb access, read live.
  final bool silenceAccess;

  /// The silence window holding the phone quiet now, if any.
  final ({Prayer prayer, DateTime endAt, SilenceLevel level})? activeSilence;

  /// Silence is chosen for some prayer but cannot happen on time: Do Not
  /// Disturb access or exact alarms are missing. Nothing silences late.
  bool get silenceInactive =>
      plan != null && silence.any && (!silenceAccess || !exactTimingAllowed);

  /// The Strict requirements this phone does not meet, as read with this
  /// status.
  Set<StrictRequirement> get strictMissing => {
    if (!notificationsAllowed) StrictRequirement.notifications,
    if (!exactTimingAllowed) StrictRequirement.exactAlarms,
    if (!deviceAdminActive) StrictRequirement.deviceAdmin,
  };

  /// The plan asks for Strict and it is locking.
  bool get strictArmed =>
      plan?.tier == InterventionTier.strict && plan?.strictDisarm == null;

  /// The plan asks for Strict, but it was disarmed and needs repair.
  bool get strictDisarmed =>
      plan?.tier == InterventionTier.strict && plan?.strictDisarm != null;

  /// An armed "next prayer" or "today" plan with nothing left to remind.
  bool get finished => plan != null && upcoming.isEmpty;
}

/// Application flow for the personal action plan: arm, change or turn off a
/// plan, keep scheduled reminders in step with the plan and profile, and drive
/// the arrival check-in state machine and factual habit history.
/// Plain Dart; storage, notifications and the clock are adapters.
final class PrayerActionPlanCoordinator {
  PrayerActionPlanCoordinator({
    required PrayerTimesProfileRepository profiles,
    required ActionPlanRepository plans,
    required OccurrenceStore occurrences,
    required ReminderScheduler reminders,
    required StrictLock strictLock,
    required SilenceControl silence,
    required SilenceSettingsRepository silenceSettings,
    required NotificationWordingRepository wording,
    required OccurrencePlanner planner,
    required ZoneConverter zones,
    required DateTime Function() clock,
    required String Function() newId,
  }) : _profiles = profiles,
       _plans = plans,
       _occurrences = occurrences,
       _reminders = reminders,
       _strictLock = strictLock,
       _silence = silence,
       _silenceSettings = silenceSettings,
       _wordingRepository = wording,
       _planner = planner,
       _zones = zones,
       _clock = clock,
       _newId = newId;

  static const followUpDelay = Duration(minutes: 5);

  /// How many local days, today included, a late check-in can reach back.
  static const openCheckInDays = 7;

  final PrayerTimesProfileRepository _profiles;
  final ActionPlanRepository _plans;
  final OccurrenceStore _occurrences;
  final ReminderScheduler _reminders;
  final StrictLock _strictLock;
  final SilenceControl _silence;
  final SilenceSettingsRepository _silenceSettings;
  final NotificationWordingRepository _wordingRepository;
  final OccurrencePlanner _planner;
  final ZoneConverter _zones;
  final DateTime Function() _clock;
  final String Function() _newId;

  DateTime get _now => _clock().toUtc();

  /// Every change runs after the previous one finishes, so a duplicate tap,
  /// a notification action and a rebuild arriving together see each other's
  /// writes instead of racing.
  Future<void> _tail = Future.value();

  Future<T> _serially<T>(Future<T> Function() body) {
    final result = _tail.then((_) => body());
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Arms a plan with [rules], replacing any current one, and schedules its
  /// reminders. Asks for notification permission if needed.
  ///
  /// Strict is fail-closed: unless every [StrictRequirement] is met right
  /// now, it throws [StrictNotReady] before saving, scheduling or asking
  /// anything, so the current plan stays exactly as it was.
  Future<PlanStatus> arm({
    required Map<Prayer, PrayerCustomRule> rules,
    required ArmingPeriod arming,
    required int completionDelayMinutes,
    InterventionTier tier = InterventionTier.gentle,
  }) => _serially(() async {
    if (tier == InterventionTier.strict) {
      final missing = await missingStrictRequirements();
      if (missing.isNotEmpty) throw StrictNotReady(missing);
    }
    final previous = await _plans.loadPlan();
    await _plans.savePlan(
      PrayerActionPlan(
        rules: rules,
        arming: arming,
        armedAt: _now,
        tier: tier,
        completionDelayMinutes: completionDelayMinutes,
        revision: (previous?.revision ?? 0) + 1,
      ),
    );
    if (!await _reminders.notificationsAllowed()) {
      await _reminders.requestPermission();
    }
    return _rebuild();
  });

  /// Turns silence on for [prayer] for [minutes], or off when null, then
  /// rebuilds. Turning it off while that prayer's window is active ends it.
  Future<PlanStatus> setSilence(Prayer prayer, int? minutes) =>
      _serially(() async {
        final settings = await _silenceSettings.load();
        await _silenceSettings.save(settings.withPrayer(prayer, minutes));
        return _rebuild();
      });

  /// Sets how much Do Not Disturb lets through, for every prayer. A window
  /// already started keeps the level it began with.
  Future<PlanStatus> setSilenceLevel(SilenceLevel level) => _serially(() async {
    final settings = await _silenceSettings.load();
    await _silenceSettings.save(settings.withLevel(level));
    return _rebuild();
  });

  /// Ends every active silence window now, restoring the setting from
  /// before it unless the person has changed it since. Returns how it ended
  /// (restored, left alone or failed), or null when nothing was active or
  /// the phone has not reported it yet.
  Future<SilenceStep?> endSilenceNow() => _serially(() async {
    final ended = <int>{};
    for (final active in await _silence.activeWindows()) {
      await _silence.endNow(active.id);
      ended.add(active.id);
    }
    await _rebuild();
    if (ended.isEmpty) return null;
    final steps = [
      for (final w in await _occurrences.silenceWindows())
        if (ended.contains(w.id) && w.end != null) w.end!,
    ];
    return steps.isEmpty
        ? null
        : steps.reduce((a, b) => a.at.isAfter(b.at) ? a : b);
  });

  /// Arms the saved plan again, unchanged except for [tier]: a deliberate
  /// re-arm of a disarmed Strict plan, or stepping down to Focused. Strict
  /// is refused, with nothing saved, unless every requirement is met.
  Future<PlanStatus> changeTier(InterventionTier tier) async {
    final plan = await _plans.loadPlan();
    if (plan == null) throw StateError('No plan to change.');
    return arm(
      rules: plan.rules,
      arming: plan.arming,
      completionDelayMinutes: plan.completionDelayMinutes,
      tier: tier,
    );
  }

  /// The Strict requirements this phone does not meet right now.
  Future<Set<StrictRequirement>> missingStrictRequirements() async => {
    if (!await _reminders.notificationsAllowed())
      StrictRequirement.notifications,
    if (!await _reminders.exactTimingAllowed()) StrictRequirement.exactAlarms,
    if (!await _strictLock.deviceAdminActive()) StrictRequirement.deviceAdmin,
  };

  /// Turns the plan off and cancels its reminders.
  Future<PlanStatus> disarm() => _serially(() async {
    await _plans.clearPlan();
    return _rebuild();
  });

  /// Brings scheduled reminders in line with the saved plan and profile.
  /// Idempotent: call it after any plan or profile change, when the app
  /// starts or resumes, and when the local day changes. Delivery ids are
  /// deterministic and scheduling an id replaces it, so it never duplicates
  /// work. Only the app calls it, never the notification isolate, because
  /// two rebuilds in different isolates could each add a new occurrence.
  Future<PlanStatus> rebuild() => _serially(_rebuild);

  Future<PlanStatus> _rebuild() async {
    final now = _now;
    // What the phone saw when locks came due. Read before anything else, so
    // a failed lock disarms Strict in this same rebuild.
    final lockReports = await _strictLock.pendingAttempts();
    final silenceReports = await _silence.pendingReports();
    final plan = await _disarmStrictIfUnready(
      await _plans.loadPlan(),
      now,
      lockReports,
    );
    final profile = await _profiles.load();
    final snapshots = await _occurrences.snapshots();
    final deliveries = await _occurrences.deliveries();
    final events = await _occurrences.events();
    final followUpIds = await _occurrences.followUpOccurrenceIds();
    final storedLocks = await _occurrences.strictLocks();
    final storedWindows = await _occurrences.silenceWindows();
    final silenceSettings = await _silenceSettings.load();
    final silenceAccess = await _silence.accessGranted();
    final exactTiming = await _reminders.exactTimingAllowed();
    final wording = await _wordingRepository.load();

    final snapshotsById = <String, OccurrenceSnapshot>{
      for (final s in snapshots) s.id: s,
    };
    final snapshotIdsWithEvents = {for (final e in events) e.occurrenceId};
    final prayedSnapshotIds = {
      for (final e in events)
        if (e.type == CheckInEventType.prayed) e.occurrenceId,
    };
    final preparingSnapshotIds = {
      for (final e in events)
        if (e.type == CheckInEventType.preparing) e.occurrenceId,
    };
    // A prayer on a day gets one arrival. Once it has been answered or used
    // its follow-up, a change does not add a second; nor once it arrived
    // unanswered in this time zone. After a move to another zone, a prayer
    // that has not begun there yet is still reminded.
    final handledDayPrayers = <(Prayer, LocalDate)>{
      for (final e in events) (e.prayer, e.localDate),
      for (final id in followUpIds)
        if (snapshotsById[id] case final s?) (s.prayer, s.localDate),
      for (final s in snapshots)
        if (!s.actionAt.isAfter(now) &&
            s.occurrence.timeZone == profile?.timeZone)
          (s.prayer, s.localDate),
    };

    final List<PlannedOccurrence> planned = plan == null || profile == null
        ? const []
        : _planner
              .upcoming(profile: profile, plan: plan, now: now)
              .where(
                (o) => !handledDayPrayers.contains((o.prayer, o.localDate)),
              )
              .toList();

    final keepSnapshots = <OccurrenceSnapshot>[];
    final addSnapshots = <OccurrenceSnapshot>[];
    final wanted = <UpcomingReminder>[];

    for (final occurrence in planned) {
      final existing = snapshots
          .where((s) => s.matches(occurrence, profile!))
          .firstOrNull;
      final OccurrenceSnapshot snapshot;
      if (existing != null) {
        snapshot = existing;
      } else {
        snapshot = OccurrenceSnapshot(
          id: _newId(),
          occurrence: occurrence,
          profile: profile!,
          createdAt: now,
        );
        addSnapshots.add(snapshot);
      }
      keepSnapshots.add(snapshot);

      if (!followUpIds.contains(snapshot.id) &&
          !snapshotIdsWithEvents.contains(snapshot.id)) {
        wanted.add((
          occurrence: snapshot,
          delivery: ScheduledDelivery(
            id: ScheduledDelivery.idFor(
              occurrenceId: snapshot.id,
              planRevision: plan!.revision,
              trigger: DeliveryTrigger.arrival,
            ),
            occurrenceId: snapshot.id,
            trigger: DeliveryTrigger.arrival,
            at: snapshot.actionAt,
          ),
        ));
      }
    }

    for (final s in addSnapshots) {
      snapshotsById[s.id] = s;
    }

    if (plan != null) {
      for (final delivery in deliveries) {
        if (!delivery.at.isAfter(now)) continue;
        final snapshot = snapshotsById[delivery.occurrenceId];
        if (snapshot == null) continue;
        final shouldPreserve = switch (delivery.trigger) {
          DeliveryTrigger.arrival => false,
          DeliveryTrigger.followUp =>
            !prayedSnapshotIds.contains(delivery.occurrenceId) &&
                !preparingSnapshotIds.contains(delivery.occurrenceId),
          DeliveryTrigger.completionPrompt => !prayedSnapshotIds.contains(
            delivery.occurrenceId,
          ),
        };
        if (shouldPreserve) {
          wanted.add((occurrence: snapshot, delivery: delivery));
          keepSnapshots.add(snapshot);
        }
      }
    }

    wanted.sort((a, b) => a.delivery.at.compareTo(b.delivery.at));

    final wantedDeliveries = [for (final item in wanted) item.delivery];
    final wantedIds = {for (final d in wantedDeliveries) d.id};
    final stale = deliveries.where((d) => !wantedIds.contains(d.id)).toList();
    for (final delivery in stale) {
      await _reminders.cancel(delivery.id);
    }
    // Re-issues any reminder the OS no longer holds, so dropped ones are
    // restored; unchanged ones are left alone.
    await _reminders.scheduleAll([
      for (final item in wanted)
        _request(item.delivery, item.occurrence, plan, wording),
    ]);

    // Only an armed Strict plan locks, and only at an arrival. The full set
    // goes to the phone each time, so anything no longer wanted is dropped.
    final locks = [
      if (plan?.tier == InterventionTier.strict && plan?.strictDisarm == null)
        for (final item in wanted)
          if (item.delivery.trigger == DeliveryTrigger.arrival)
            (occurrenceId: item.occurrence.id, delivery: item.delivery),
    ];
    await _strictLock.scheduleLocks([
      for (final l in locks)
        StrictLockRequest(id: l.delivery.id, at: l.delivery.at),
    ]);
    final lockIds = {for (final l in locks) l.delivery.id};
    final attemptsById = {for (final r in lockReports) r.id: r.attempt};
    final lockRecords = [
      for (final r in storedLocks)
        if (attemptsById[r.id] case final attempt? when attempt != r.attempt)
          StrictLockRecord(
            id: r.id,
            occurrenceId: r.occurrenceId,
            at: r.at,
            attempt: attempt,
          )
        else
          r,
    ];
    final recordedLockIds = {for (final r in storedLocks) r.id};

    // Silence at each arrival of a prayer that has it on, but only when it
    // can happen on time: with Do Not Disturb access and exact alarms.
    // Otherwise none is planned and the plan shows silence as inactive.
    // A window that has already started, even if it has since ended, is
    // never planned again: moving the action time later must not silence
    // the same prayer twice.
    final startedWindowIds = {
      for (final w in storedWindows)
        if (w.start != null) w.id,
      for (final r in silenceReports) r.id,
    };
    final silenceOn = plan != null && silenceAccess && exactTiming;
    final windows = [
      if (silenceOn)
        for (final item in wanted)
          if (item.delivery.trigger == DeliveryTrigger.arrival &&
              !startedWindowIds.contains(
                ScheduledDelivery.silenceIdFor(item.occurrence.id),
              ))
            if (silenceSettings.minutes[item.occurrence.prayer]
                case final minutes?)
              SilenceWindowRecord(
                id: ScheduledDelivery.silenceIdFor(item.occurrence.id),
                occurrenceId: item.occurrence.id,
                startAt: item.delivery.at,
                endAt: item.delivery.at.add(Duration(minutes: minutes)),
                level: silenceSettings.level,
              ),
    ];
    await _silence.scheduleWindows([
      for (final w in windows)
        SilenceWindowRequest(
          id: w.id,
          startAt: w.startAt,
          endAt: w.endAt,
          level: w.level,
        ),
    ]);
    final windowIds = {for (final w in windows) w.id};
    final storedWindowsById = {for (final w in storedWindows) w.id: w};
    // What the phone saw at each start and end, onto its planned window.
    final reportedWindows = <int, SilenceWindowRecord>{};
    for (final r in silenceReports) {
      final record = reportedWindows[r.id] ?? storedWindowsById[r.id];
      if (record != null) {
        reportedWindows[r.id] = record.withStep(r.phase, r.step);
      }
    }

    // A window holding the phone quiet ends now if what asked for it is
    // gone: the plan was turned off, or the prayer or its silence was.
    // Changing only the duration leaves it to end on time.
    final silencedPrayers = plan == null
        ? const <Prayer>{}
        : {
            for (final p in silenceSettings.minutes.keys)
              if (plan.rules.containsKey(p)) p,
          };
    ({Prayer prayer, DateTime endAt, SilenceLevel level})? activeSilence;
    for (final active in await _silence.activeWindows()) {
      final record = storedWindowsById[active.id];
      final prayer = record == null
          ? null
          : snapshotsById[record.occurrenceId]?.prayer;
      if (prayer != null && !silencedPrayers.contains(prayer)) {
        await _silence.endNow(active.id);
      } else if (prayer != null) {
        activeSilence ??= (
          prayer: prayer,
          endAt: active.endAt,
          level: active.level,
        );
      }
    }

    final keptIds = {for (final s in keepSnapshots) s.id};
    await _occurrences.apply(
      addSnapshots: addSnapshots,
      // Future occurrences without check-ins or follow-ups that are no longer
      // planned were superseded by a change; past or acted ones stay as history.
      removeSnapshotIds: [
        for (final s in snapshots)
          if (!keptIds.contains(s.id) &&
              s.actionAt.isAfter(now) &&
              !snapshotIdsWithEvents.contains(s.id) &&
              !followUpIds.contains(s.id))
            s.id,
      ],
      addDeliveries: [
        for (final d in wantedDeliveries)
          if (!deliveries.any((existing) => existing.id == d.id)) d,
      ],
      removeDeliveryIds: [for (final d in stale) d.id],
      addStrictLocks: [
        // Attempts the phone reported, saved onto their requests. Saving
        // the same attempt twice changes nothing.
        for (final r in lockRecords)
          if (!storedLocks.contains(r)) r,
        for (final l in locks)
          if (!recordedLockIds.contains(l.delivery.id))
            StrictLockRecord(
              id: l.delivery.id,
              occurrenceId: l.occurrenceId,
              at: l.delivery.at,
            ),
      ],
      // A lock cancelled before it was due never happened, so its record
      // goes. Past or attempted ones stay as history.
      removeStrictLockIds: [
        for (final r in lockRecords)
          if (!lockIds.contains(r.id) && r.at.isAfter(now) && r.attempt == null)
            r.id,
      ],
      addSilenceWindows: [
        for (final w in windows)
          if (!storedWindowsById.containsKey(w.id) &&
              !reportedWindows.containsKey(w.id))
            w
          // A future window whose time or level changed before it started.
          else if (storedWindowsById[w.id] case final stored?
              when stored.start == null &&
                  (stored.startAt != w.startAt ||
                      stored.endAt != w.endAt ||
                      stored.level != w.level))
            w,
        ...reportedWindows.values,
      ],
      // A window cancelled before it started never happened.
      removeSilenceWindowIds: [
        for (final w in storedWindows)
          if (!windowIds.contains(w.id) &&
              w.start == null &&
              !reportedWindows.containsKey(w.id) &&
              w.startAt.isAfter(now))
            w.id,
      ],
    );
    // Only now that they are saved may the phone forget them. If the app
    // dies before this, they are read and saved again next time.
    await _strictLock.acknowledgeAttempts([for (final r in lockReports) r.id]);
    await _silence.acknowledgeReports([
      for (final r in silenceReports) (id: r.id, phase: r.phase),
    ]);

    return PlanStatus(
      plan: plan,
      upcoming: wanted,
      notificationsAllowed: await _reminders.notificationsAllowed(),
      exactTimingAllowed: exactTiming,
      fullScreenAllowed: await _reminders.fullScreenAllowed(),
      fullScreenBlockedByMaker: await _reminders.fullScreenBlockedByMaker(),
      wording: wording,
      backgroundLimits: await _reminders.backgroundLimits(),
      deviceAdminActive: await _strictLock.deviceAdminActive(),
      silence: silenceSettings,
      silenceAccess: silenceAccess,
      activeSilence: activeSilence,
    );
  }

  /// Fail-closed: an armed Strict plan that has lost a requirement, or
  /// whose lock failed on the phone since it was armed, is disarmed and
  /// saved that way, recording when and why. It never re-arms by itself.
  Future<PrayerActionPlan?> _disarmStrictIfUnready(
    PrayerActionPlan? plan,
    DateTime now,
    List<StrictLockReport> lockReports,
  ) async {
    if (plan == null ||
        plan.tier != InterventionTier.strict ||
        plan.strictDisarm != null) {
      return plan;
    }
    final missing = await missingStrictRequirements();
    // A failure from before the user last armed was already answered.
    final failure = lockReports
        .where(
          (r) =>
              r.attempt.outcome == StrictLockOutcome.failed &&
              !r.attempt.attemptedAt.isBefore(plan.armedAt),
        )
        .lastOrNull;
    if (missing.isEmpty && failure == null) return plan;
    final disarmed = plan.disarmStrict(
      StrictDisarm(
        at: now,
        missing: missing,
        lockFailure: failure == null
            ? null
            : (failure.attempt.reason ?? 'unknown'),
      ),
    );
    await _plans.savePlan(disarmed);
    return disarmed;
  }

  /// Dispatches an arrival action from a notification or arrival screen.
  Future<ArrivalActionResult> handleArrivalAction({
    required String occurrenceId,
    required ArrivalAction action,
    String? idempotencyKey,
  }) => switch (action) {
    ArrivalAction.beginPreparation => beginPreparation(
      occurrenceId,
      idempotencyKey: idempotencyKey,
    ),
    ArrivalAction.prayed => recordPrayed(
      occurrenceId,
      idempotencyKey: idempotencyKey,
    ),
    ArrivalAction.remindInFiveMinutes => remindInFiveMinutes(occurrenceId),
  };

  /// Records a voluntary `preparing` event without opening a guided-prayer
  /// screen, cancels arrival/follow-up reminders, and schedules one completion
  /// prompt after the configured delay.
  Future<ArrivalActionResult> beginPreparation(
    String occurrenceId, {
    String? idempotencyKey,
  }) => _serially(() async {
    final now = _now;
    final snapshots = await _occurrences.snapshots();
    final snapshot = snapshots.where((s) => s.id == occurrenceId).firstOrNull;
    if (snapshot == null) {
      return const ArrivalActionResult(
        outcome: ArrivalActionOutcome.occurrenceNotFound,
      );
    }

    final events = await _occurrences.events();
    if (idempotencyKey != null) {
      final byKey = events
          .where((e) => e.idempotencyKey == idempotencyKey)
          .firstOrNull;
      if (byKey != null) {
        return ArrivalActionResult(
          outcome: ArrivalActionOutcome.alreadyRecorded,
          event: byKey,
        );
      }
    }

    final occurrenceEvents = events
        .where((e) => e.occurrenceId == occurrenceId)
        .toList();
    final prayed = occurrenceEvents
        .where((e) => e.type == CheckInEventType.prayed)
        .firstOrNull;
    if (prayed != null) {
      return ArrivalActionResult(
        outcome: ArrivalActionOutcome.alreadyTerminal,
        event: prayed,
      );
    }
    final existingPreparing = occurrenceEvents
        .where((e) => e.type == CheckInEventType.preparing)
        .firstOrNull;
    if (existingPreparing != null) {
      final deliveries = await _occurrences.deliveries();
      final strayIds = [
        for (final d in deliveries)
          if (d.occurrenceId == occurrenceId &&
              d.trigger != DeliveryTrigger.completionPrompt)
            d.id,
      ];
      if (strayIds.isNotEmpty) {
        for (final id in strayIds) {
          await _reminders.cancel(id);
        }
        await _occurrences.apply(removeDeliveryIds: strayIds);
      }
      return ArrivalActionResult(
        outcome: ArrivalActionOutcome.alreadyRecorded,
        event: existingPreparing,
        cancelledDeliveryIds: strayIds,
      );
    }

    final plan = await _plans.loadPlan();
    final delayMinutes =
        plan?.completionDelayMinutes ??
        PrayerActionPlan.defaultCompletionDelayMinutes;
    final completionDelivery = ScheduledDelivery(
      id: ScheduledDelivery.idFor(
        occurrenceId: snapshot.id,
        planRevision: plan?.revision ?? 0,
        trigger: DeliveryTrigger.completionPrompt,
      ),
      occurrenceId: snapshot.id,
      trigger: DeliveryTrigger.completionPrompt,
      at: now.add(Duration(minutes: delayMinutes)),
    );

    final deliveries = await _occurrences.deliveries();
    final toCancel = deliveries
        .where(
          (d) =>
              d.occurrenceId == occurrenceId && d.id != completionDelivery.id,
        )
        .toList();
    final cancelledIds = [for (final d in toCancel) d.id];
    for (final id in cancelledIds) {
      await _reminders.cancel(id);
    }
    await _reminders.schedule(
      _request(
        completionDelivery,
        snapshot,
        plan,
        await _wordingRepository.load(),
      ),
    );

    final event = CheckInEvent(
      id: _newId(),
      occurrenceId: snapshot.id,
      prayer: snapshot.prayer,
      localDate: snapshot.localDate,
      timeZone: snapshot.occurrence.timeZone,
      type: CheckInEventType.preparing,
      recordedAt: now,
      idempotencyKey: idempotencyKey ?? '$occurrenceId:preparing',
      timing: null,
      planAdherence: PlanAdherence.classify(
        recordedAt: now,
        plannedAt: snapshot.actionAt,
      ),
    );

    await _occurrences.apply(
      addEvents: [event],
      addDeliveries: [completionDelivery],
      removeDeliveryIds: cancelledIds,
    );

    // Another process (the notification isolate) may have written first.
    final saved = await _savedEvents(occurrenceId);
    if (saved.prayed case final prayed?) {
      await _reminders.cancel(completionDelivery.id);
      await _occurrences.apply(removeDeliveryIds: [completionDelivery.id]);
      return ArrivalActionResult(
        outcome: ArrivalActionOutcome.alreadyTerminal,
        event: prayed,
      );
    }
    if (saved.preparing case final other? when other.id != event.id) {
      return ArrivalActionResult(
        outcome: ArrivalActionOutcome.alreadyRecorded,
        event: other,
      );
    }

    return ArrivalActionResult(
      outcome: ArrivalActionOutcome.recorded,
      event: event,
      scheduledDelivery: completionDelivery,
      cancelledDeliveryIds: cancelledIds,
    );
  });

  /// Records a terminal voluntary `prayed` check-in using the occurrence's
  /// saved snapshot window and cancels all remaining deliveries for it.
  Future<ArrivalActionResult> recordPrayed(
    String occurrenceId, {
    String? idempotencyKey,
  }) => _serially(() async {
    final now = _now;
    final snapshots = await _occurrences.snapshots();
    final snapshot = snapshots.where((s) => s.id == occurrenceId).firstOrNull;
    if (snapshot == null) {
      return const ArrivalActionResult(
        outcome: ArrivalActionOutcome.occurrenceNotFound,
      );
    }

    final events = await _occurrences.events();
    final deliveries = await _occurrences.deliveries();
    final toCancel = deliveries
        .where((d) => d.occurrenceId == occurrenceId)
        .toList();
    final cancelledIds = [for (final d in toCancel) d.id];

    final existingByKey = idempotencyKey == null
        ? null
        : events.where((e) => e.idempotencyKey == idempotencyKey).firstOrNull;
    final existingPrayed = events
        .where(
          (e) =>
              e.occurrenceId == occurrenceId &&
              e.type == CheckInEventType.prayed,
        )
        .firstOrNull;
    final existing = existingByKey ?? existingPrayed;
    if (existing != null) {
      if (cancelledIds.isNotEmpty) {
        for (final id in cancelledIds) {
          await _reminders.cancel(id);
        }
        await _occurrences.apply(removeDeliveryIds: cancelledIds);
      }
      return ArrivalActionResult(
        outcome: ArrivalActionOutcome.alreadyRecorded,
        event: existing,
        cancelledDeliveryIds: cancelledIds,
      );
    }

    for (final id in cancelledIds) {
      await _reminders.cancel(id);
    }

    final event = CheckInEvent(
      id: _newId(),
      occurrenceId: snapshot.id,
      prayer: snapshot.prayer,
      localDate: snapshot.localDate,
      timeZone: snapshot.occurrence.timeZone,
      type: CheckInEventType.prayed,
      recordedAt: now,
      idempotencyKey: idempotencyKey ?? '$occurrenceId:prayed',
      timing: PrayerTiming.classify(
        recordedAt: now,
        windowStart: snapshot.occurrence.calculatedStart,
        windowEnd: snapshot.occurrence.windowEnd,
      ),
      planAdherence: PlanAdherence.classify(
        recordedAt: now,
        plannedAt: snapshot.actionAt,
      ),
    );

    await _occurrences.apply(
      addEvents: [event],
      removeDeliveryIds: cancelledIds,
    );

    // Another process (the notification isolate) may have written first.
    if ((await _savedEvents(occurrenceId)).prayed case final other?
        when other.id != event.id) {
      return ArrivalActionResult(
        outcome: ArrivalActionOutcome.alreadyRecorded,
        event: other,
        cancelledDeliveryIds: cancelledIds,
      );
    }

    return ArrivalActionResult(
      outcome: ArrivalActionOutcome.recorded,
      event: event,
      cancelledDeliveryIds: cancelledIds,
    );
  });

  /// Schedules the single five-minute follow-up for [occurrenceId] if one has
  /// not already been used and the occurrence is still unresolved.
  Future<ArrivalActionResult> remindInFiveMinutes(String occurrenceId) =>
      _serially(() async {
        final now = _now;
        final snapshots = await _occurrences.snapshots();
        final snapshot = snapshots
            .where((s) => s.id == occurrenceId)
            .firstOrNull;
        if (snapshot == null) {
          return const ArrivalActionResult(
            outcome: ArrivalActionOutcome.occurrenceNotFound,
          );
        }

        final events = await _occurrences.events();
        final existingEvent = events
            .where((e) => e.occurrenceId == occurrenceId)
            .firstOrNull;
        if (existingEvent != null) {
          return ArrivalActionResult(
            outcome: ArrivalActionOutcome.alreadyTerminal,
            event: existingEvent,
          );
        }

        final followUpIds = await _occurrences.followUpOccurrenceIds();
        if (followUpIds.contains(occurrenceId)) {
          return const ArrivalActionResult(
            outcome: ArrivalActionOutcome.followUpAlreadyUsed,
          );
        }

        final plan = await _plans.loadPlan();
        final followUpDelivery = ScheduledDelivery(
          id: ScheduledDelivery.idFor(
            occurrenceId: snapshot.id,
            planRevision: plan?.revision ?? 0,
            trigger: DeliveryTrigger.followUp,
          ),
          occurrenceId: snapshot.id,
          trigger: DeliveryTrigger.followUp,
          at: now.add(followUpDelay),
        );

        final deliveries = await _occurrences.deliveries();
        final toCancel = deliveries
            .where(
              (d) =>
                  d.occurrenceId == occurrenceId && d.id != followUpDelivery.id,
            )
            .toList();
        final cancelledIds = [for (final d in toCancel) d.id];
        for (final id in cancelledIds) {
          await _reminders.cancel(id);
        }
        await _reminders.schedule(
          _request(
            followUpDelivery,
            snapshot,
            plan,
            await _wordingRepository.load(),
          ),
        );

        await _occurrences.apply(
          addDeliveries: [followUpDelivery],
          removeDeliveryIds: cancelledIds,
          markFollowUpOccurrenceIds: [occurrenceId],
        );

        return ArrivalActionResult(
          outcome: ArrivalActionOutcome.followUpScheduled,
          scheduledDelivery: followUpDelivery,
          cancelledDeliveryIds: cancelledIds,
        );
      });

  /// The check-ins actually stored for [occurrenceId]. The store keeps at
  /// most one of each type per occurrence, whoever wrote it first.
  Future<({CheckInEvent? preparing, CheckInEvent? prayed})> _savedEvents(
    String occurrenceId,
  ) async {
    final events = [
      for (final e in await _occurrences.events())
        if (e.occurrenceId == occurrenceId) e,
    ];
    CheckInEvent? ofType(CheckInEventType type) =>
        events.where((e) => e.type == type).firstOrNull;
    return (
      preparing: ofType(CheckInEventType.preparing),
      prayed: ofType(CheckInEventType.prayed),
    );
  }

  /// Current arrival state for [occurrenceId], or null when the snapshot does
  /// not exist.
  Future<ArrivalPrompt?> arrivalPrompt(String occurrenceId) async {
    final now = _now;
    final snapshots = await _occurrences.snapshots();
    final snapshot = snapshots.where((s) => s.id == occurrenceId).firstOrNull;
    if (snapshot == null) return null;

    final plan = await _plans.loadPlan();
    final events = await _occurrences.events();
    final followUpIds = await _occurrences.followUpOccurrenceIds();
    final entry = HabitOccurrenceEntry.fromSnapshot(
      snapshot: snapshot,
      events: events,
      followUpUsed: followUpIds.contains(occurrenceId),
    );
    return ArrivalPrompt.fromEntry(
      entry,
      canScheduleFollowUpWork:
          plan != null && now.isBefore(snapshot.occurrence.windowEnd),
    );
  }

  /// Occurrences from the last [openCheckInDays] local days whose action
  /// time has passed without an `I prayed` check-in, newest first. They stay
  /// open for a late check-in; nothing is closed or guessed for the user.
  Future<List<HabitOccurrenceEntry>> openCheckIns() async {
    final now = _now;
    final profile = await _profiles.load();
    final snapshots = await _occurrences.snapshots();
    final events = await _occurrences.events();
    final followUpIds = await _occurrences.followUpOccurrenceIds();
    final today = profile == null
        ? LocalDate(now.year, now.month, now.day)
        : _zones.localDate(profile.timeZone, now);
    final earliest = today.addDays(-(openCheckInDays - 1));
    return [
        for (final snapshot in snapshots)
          if (!snapshot.actionAt.isAfter(now) &&
              snapshot.localDate.compareTo(earliest) >= 0)
            HabitOccurrenceEntry.fromSnapshot(
              snapshot: snapshot,
              events: events,
              followUpUsed: followUpIds.contains(snapshot.id),
            ),
      ].where((e) => e.canRespond).toList()
      ..sort((a, b) => b.snapshot.actionAt.compareTo(a.snapshot.actionAt));
  }

  /// Projects factual habit history from immutable snapshots and check-ins.
  Future<HabitHistory> habitHistory() async {
    final now = _now;
    final profile = await _profiles.load();
    final snapshots = await _occurrences.snapshots();
    final events = await _occurrences.events();
    final followUpIds = await _occurrences.followUpOccurrenceIds();
    final referenceDate = profile == null
        ? LocalDate(now.year, now.month, now.day)
        : _zones.localDate(profile.timeZone, now);
    return HabitHistory.project(
      snapshots: snapshots,
      events: events,
      followUpUsedIds: followUpIds,
      now: now,
      referenceDate: referenceDate,
      strictLocks: await _occurrences.strictLocks(),
    );
  }

  /// The notification for [delivery]. Discreet wording reveals neither the
  /// prayer nor its status (mockup `1d`), so it carries no action buttons; it
  /// also never takes over the lock screen, which would show the prayer. Only
  /// a Focused arrival takes over; Focused follow-ups stay high priority.
  ReminderRequest _request(
    ScheduledDelivery delivery,
    OccurrenceSnapshot snapshot,
    PrayerActionPlan? plan,
    NotificationWording wording,
  ) {
    final prayer = snapshot.prayer.label;
    final discreet = wording == NotificationWording.discreet;
    final (title, body) = discreet
        ? ('A reminder is waiting.', 'Open to respond.')
        : switch (delivery.trigger) {
            DeliveryTrigger.arrival => (
              '$prayer · your action time',
              'Make room for prayer.',
            ),
            DeliveryTrigger.followUp => (
              '$prayer · five minutes have passed',
              'Still room to prepare.',
            ),
            DeliveryTrigger.completionPrompt => (
              '$prayer · preparation started',
              'Tap when you have prayed. No reply is fine.',
            ),
          };
    return ReminderRequest(
      id: delivery.id,
      occurrenceId: snapshot.id,
      trigger: delivery.trigger,
      at: delivery.at,
      title: title,
      body: body,
      actions: discreet ? const [] : delivery.trigger.actions,
      // Strict arrives as Focused does, armed or disarmed; arming only
      // adds the lock.
      presentation: switch (plan?.tier) {
        InterventionTier.focused || InterventionTier.strict
            when delivery.trigger == DeliveryTrigger.arrival && !discreet =>
          ReminderPresentation.takeover,
        InterventionTier.focused ||
        InterventionTier.strict => ReminderPresentation.priority,
        _ => ReminderPresentation.standard,
      },
    );
  }
}
