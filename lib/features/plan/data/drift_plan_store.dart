import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/khushu_database.dart';
import '../domain/occurrence.dart';
import '../domain/plan_ports.dart';
import '../domain/prayer_action_plan.dart';

/// Stores the plan, occurrence snapshots and deliveries in the encrypted
/// local database.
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
  Future<void> apply({
    List<OccurrenceSnapshot> addSnapshots = const [],
    List<String> removeSnapshotIds = const [],
    List<ScheduledDelivery> addDeliveries = const [],
    List<int> removeDeliveryIds = const [],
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
    });
  });
}
