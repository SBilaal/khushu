import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/khushu_database.dart';
import '../domain/check_in.dart';
import '../domain/occurrence.dart';
import '../domain/plan_ports.dart';
import '../domain/prayer_action_plan.dart';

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
  Future<void> apply({
    List<OccurrenceSnapshot> addSnapshots = const [],
    List<String> removeSnapshotIds = const [],
    List<ScheduledDelivery> addDeliveries = const [],
    List<int> removeDeliveryIds = const [],
    List<CheckInEvent> addEvents = const [],
    List<String> markFollowUpOccurrenceIds = const [],
  }) => _db.transaction(() async {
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
      if (addEvents.isNotEmpty) {
        batch.insertAll(_db.checkInEvents, [
          for (final e in addEvents)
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
