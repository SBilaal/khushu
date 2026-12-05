import '../../schedule/domain/ports.dart';
import '../domain/occurrence.dart';
import '../domain/occurrence_planner.dart';
import '../domain/plan_ports.dart';
import '../domain/prayer_action_plan.dart';

/// An upcoming reminder and the occurrence it belongs to.
typedef UpcomingReminder = ({
  OccurrenceSnapshot occurrence,
  ScheduledDelivery delivery,
});

/// What the app shows about the plan.
final class PlanStatus {
  const PlanStatus({
    required this.plan,
    required this.upcoming,
    required this.notificationsAllowed,
  });

  /// Null when no plan is armed.
  final PrayerActionPlan? plan;

  /// Soonest first.
  final List<UpcomingReminder> upcoming;
  final bool notificationsAllowed;

  /// An armed "next prayer" or "today" plan with nothing left to remind.
  bool get finished => plan != null && upcoming.isEmpty;
}

/// Application flow for the personal action plan: arm, change or turn off a
/// plan, and keep the scheduled reminders in step with the plan and profile.
/// Plain Dart; storage, notifications and the clock are adapters.
final class PrayerActionPlanCoordinator {
  PrayerActionPlanCoordinator({
    required PrayerTimesProfileRepository profiles,
    required ActionPlanRepository plans,
    required OccurrenceStore occurrences,
    required ReminderScheduler reminders,
    required OccurrencePlanner planner,
    required ZoneConverter zones,
    required DateTime Function() clock,
    required String Function() newId,
  }) : _profiles = profiles,
       _plans = plans,
       _occurrences = occurrences,
       _reminders = reminders,
       _planner = planner,
       _zones = zones,
       _clock = clock,
       _newId = newId;

  final PrayerTimesProfileRepository _profiles;
  final ActionPlanRepository _plans;
  final OccurrenceStore _occurrences;
  final ReminderScheduler _reminders;
  final OccurrencePlanner _planner;
  final ZoneConverter _zones;
  final DateTime Function() _clock;
  final String Function() _newId;

  DateTime get _now => _clock().toUtc();

  /// Arms a plan with [rules], replacing any current one, and schedules its
  /// reminders. Asks for notification permission if needed.
  Future<PlanStatus> arm({
    required Map<Prayer, PrayerCustomRule> rules,
    required ArmingPeriod arming,
    required int completionDelayMinutes,
    InterventionTier tier = InterventionTier.gentle,
  }) async {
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
    return rebuild();
  }

  /// Turns the plan off and cancels its reminders.
  Future<PlanStatus> disarm() async {
    await _plans.clearPlan();
    return rebuild();
  }

  /// Brings scheduled reminders in line with the saved plan and profile.
  /// Safe to call at any time; call it after any plan or profile change and
  /// when the app starts.
  Future<PlanStatus> rebuild() async {
    final now = _now;
    final plan = await _plans.loadPlan();
    final profile = await _profiles.load();
    final snapshots = await _occurrences.snapshots();
    final deliveries = await _occurrences.deliveries();

    final List<PlannedOccurrence> planned = plan == null || profile == null
        ? const []
        : _planner.upcoming(profile: profile, plan: plan, now: now);

    final keep = <OccurrenceSnapshot>[];
    final addSnapshots = <OccurrenceSnapshot>[];
    for (final occurrence in planned) {
      final existing = snapshots
          .where((s) => s.matches(occurrence, profile!))
          .firstOrNull;
      if (existing != null) {
        keep.add(existing);
      } else {
        final snapshot = OccurrenceSnapshot(
          id: _newId(),
          occurrence: occurrence,
          profile: profile!,
          createdAt: now,
        );
        keep.add(snapshot);
        addSnapshots.add(snapshot);
      }
    }

    final wanted = [
      for (final snapshot in keep)
        ScheduledDelivery(
          id: ScheduledDelivery.idFor(
            occurrenceId: snapshot.id,
            planRevision: plan!.revision,
            trigger: DeliveryTrigger.arrival,
          ),
          occurrenceId: snapshot.id,
          trigger: DeliveryTrigger.arrival,
          at: snapshot.actionAt,
        ),
    ];
    final wantedIds = {for (final d in wanted) d.id};
    final stale = deliveries.where((d) => !wantedIds.contains(d.id)).toList();
    for (final delivery in stale) {
      await _reminders.cancel(delivery.id);
    }
    // Scheduling an existing id replaces it, so re-issuing everything also
    // restores reminders the OS dropped.
    for (final (i, delivery) in wanted.indexed) {
      await _reminders.schedule(_request(delivery, keep[i]));
    }

    final keptIds = {for (final s in keep) s.id};
    await _occurrences.apply(
      addSnapshots: addSnapshots,
      // Future occurrences that are no longer planned were superseded by a
      // change; past ones stay as history.
      removeSnapshotIds: [
        for (final s in snapshots)
          if (!keptIds.contains(s.id) && s.actionAt.isAfter(now)) s.id,
      ],
      addDeliveries: [
        for (final d in wanted)
          if (!deliveries.any((existing) => existing.id == d.id)) d,
      ],
      removeDeliveryIds: [for (final d in stale) d.id],
    );

    return PlanStatus(
      plan: plan,
      upcoming: [
        for (final (i, delivery) in wanted.indexed)
          (occurrence: keep[i], delivery: delivery),
      ],
      notificationsAllowed: await _reminders.notificationsAllowed(),
    );
  }

  ReminderRequest _request(
    ScheduledDelivery delivery,
    OccurrenceSnapshot snapshot,
  ) {
    final start = _zones.wallClock(
      snapshot.occurrence.timeZone,
      snapshot.occurrence.calculatedStart,
    );
    final hh = start.hour.toString().padLeft(2, '0');
    final mm = start.minute.toString().padLeft(2, '0');
    return ReminderRequest(
      id: delivery.id,
      at: delivery.at,
      title: '${snapshot.prayer.label} reminder',
      body:
          'Your planned time for ${snapshot.prayer.label}. '
          'Calculated start $hh:$mm.',
    );
  }
}
