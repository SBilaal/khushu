import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/khushu_database.dart';
import '../domain/check_in.dart';
import '../domain/occurrence.dart';
import '../domain/plan_ports.dart';
import '../domain/prayer_action_plan.dart';
import '../domain/silence.dart';
import '../domain/strict_lock.dart';

/// Stores the plan, occurrence snapshots, deliveries, check-in events, and
/// follow-up markers in the encrypted local database.
final class DriftPlanStore implements ActionPlanRepository, OccurrenceStore {
  DriftPlanStore(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final KhushuDatabase _db;
  final DateTime Function() _clock;

  Map<String, Object?> _decode(String payload) =>
      (jsonDecode(payload) as Map).cast<String, Object?>();

  @override
  Future<PrayerActionPlan?> loadPlan() async {
    final row =
        await (_db.select(_db.actionPlans)
              ..where((p) => p.id.equals(KhushuDatabase.activePlanId)))
            .getSingleOrNull();
    return row == null ? null : PrayerActionPlan.fromJson(_decode(row.payload));
  }

  @override
  Future<void> savePlan(PrayerActionPlan plan) => _db
      .into(_db.actionPlans)
      .insertOnConflictUpdate(
        ActionPlansCompanion.insert(
          id: const Value(KhushuDatabase.activePlanId),
          payload: jsonEncode(plan.toJson()),
          savedAt: _clock().toUtc(),
        ),
      );

  @override
  Future<void> clearPlan() => (_db.delete(
    _db.actionPlans,
  )..where((p) => p.id.equals(KhushuDatabase.activePlanId))).go();

  @override
  Future<List<OccurrenceSnapshot>> snapshots() async => [
    for (final row in await _db.select(_db.occurrenceSnapshots).get())
      OccurrenceSnapshot.fromJson(_decode(row.payload)),
  ];

  @override
  Future<List<ScheduledDelivery>> deliveries() async => [
    for (final row in await _db.select(_db.scheduledDeliveries).get())
      ScheduledDelivery(
        id: row.id,
        occurrenceId: row.occurrenceId,
        trigger: DeliveryTrigger.values.byName(row.trigger),
        at: DateTime.parse(row.at),
      ),
  ];

  @override
  Future<List<CheckInEvent>> events() async => [
    for (final row in await _db.select(_db.checkInEvents).get())
      CheckInEvent.fromJson(_decode(row.payload)),
  ];

  @override
  Future<Set<String>> followUpOccurrenceIds() async => {
    for (final row in await _db.select(_db.occurrenceFollowUps).get())
      row.occurrenceId,
  };

  @override
  Future<List<StrictLockRecord>> strictLocks() async => [
    for (final row in await _db.select(_db.strictLocks).get())
      StrictLockRecord(
        id: row.id,
        occurrenceId: row.occurrenceId,
        at: DateTime.parse(row.at),
        attempt: switch ((row.attemptedAt, row.outcome)) {
          (final attemptedAt?, final outcome?) => StrictLockAttempt(
            attemptedAt: DateTime.parse(attemptedAt),
            outcome: StrictLockOutcome.values.byName(outcome),
            reason: row.reason,
          ),
          _ => null,
        },
      ),
  ];

  @override
  Future<List<SilenceWindowRecord>> silenceWindows() async => [
    for (final row in await _db.select(_db.silenceWindows).get())
      SilenceWindowRecord.fromJson(
        jsonDecode(row.payload) as Map<String, Object?>,
      ),
  ];

  @override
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
  }) => _db.transaction(() async {
    if (removeSilenceWindowIds.isNotEmpty) {
      await (_db.delete(
        _db.silenceWindows,
      )..where((w) => w.id.isIn(removeSilenceWindowIds))).go();
    }
    if (removeStrictLockIds.isNotEmpty) {
      await (_db.delete(
        _db.strictLocks,
      )..where((l) => l.id.isIn(removeStrictLockIds))).go();
    }
    if (removeDeliveryIds.isNotEmpty) {
      await (_db.delete(
        _db.scheduledDeliveries,
      )..where((d) => d.id.isIn(removeDeliveryIds))).go();
    }
    if (removeSnapshotIds.isNotEmpty) {
      await (_db.delete(
        _db.occurrenceSnapshots,
      )..where((s) => s.id.isIn(removeSnapshotIds))).go();
    }
    // Inside the transaction, so it holds even when the notification isolate
    // writes at the same moment: a preparation never follows "I prayed".
    final prayedOccurrenceIds = addEvents.isEmpty
        ? const <String>{}
        : {
            for (final row
                in await (_db.select(_db.checkInEvents)..where(
                      (e) =>
                          e.occurrenceId.isIn({
                            for (final e in addEvents) e.occurrenceId,
                          }) &
                          e.type.equals(CheckInEventType.prayed.name),
                    ))
                    .get())
              row.occurrenceId,
          };
    final eventsToAdd = [
      for (final e in addEvents)
        if (e.type != CheckInEventType.preparing ||
            !prayedOccurrenceIds.contains(e.occurrenceId))
          e,
    ];
    final nowIso = _clock().toUtc().toIso8601String();
    await _db.batch((batch) {
      batch.insertAllOnConflictUpdate(_db.occurrenceSnapshots, [
        for (final s in addSnapshots)
          OccurrenceSnapshotsCompanion.insert(
            id: s.id,
            prayer: s.prayer.name,
            localDate: s.localDate.toString(),
            payload: jsonEncode(s.toJson()),
          ),
      ]);
      batch.insertAllOnConflictUpdate(_db.scheduledDeliveries, [
        for (final d in addDeliveries)
          ScheduledDeliveriesCompanion.insert(
            id: Value(d.id),
            occurrenceId: d.occurrenceId,
            trigger: d.trigger.name,
            at: d.at.toIso8601String(),
          ),
      ]);
      if (eventsToAdd.isNotEmpty) {
        batch.insertAll(_db.checkInEvents, [
          for (final e in eventsToAdd)
            CheckInEventsCompanion.insert(
              id: e.id,
              occurrenceId: e.occurrenceId,
              type: e.type.name,
              idempotencyKey: e.idempotencyKey,
              recordedAt: e.recordedAt.toIso8601String(),
              payload: jsonEncode(e.toJson()),
            ),
        ], mode: InsertMode.insertOrIgnore);
      }
      batch.insertAllOnConflictUpdate(_db.silenceWindows, [
        for (final w in addSilenceWindows)
          SilenceWindowsCompanion.insert(
            id: Value(w.id),
            occurrenceId: w.occurrenceId,
            payload: jsonEncode(w.toJson()),
          ),
      ]);
      batch.insertAllOnConflictUpdate(_db.strictLocks, [
        for (final l in addStrictLocks)
          StrictLocksCompanion.insert(
            id: Value(l.id),
            occurrenceId: l.occurrenceId,
            at: l.at.toIso8601String(),
            attemptedAt: Value(l.attempt?.attemptedAt.toIso8601String()),
            outcome: Value(l.attempt?.outcome.name),
            reason: Value(l.attempt?.reason),
          ),
      ]);
      if (markFollowUpOccurrenceIds.isNotEmpty) {
        batch.insertAll(_db.occurrenceFollowUps, [
          for (final id in markFollowUpOccurrenceIds)
            OccurrenceFollowUpsCompanion.insert(
              occurrenceId: id,
              scheduledAt: nowIso,
            ),
        ], mode: InsertMode.insertOrIgnore);
      }
    });
  });
}
