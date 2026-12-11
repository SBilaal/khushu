import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/plan_ports.dart';
import '../domain/silence.dart';

/// Android Do Not Disturb over the `khushu/device` channel
/// (`MainActivity.kt`, `Silence.kt`). Anywhere it cannot be read,
/// including iPhone, access counts as missing, so silence stays inactive.
final class DeviceSilenceControl implements SilenceControl {
  const DeviceSilenceControl();

  static const _device = MethodChannel('khushu/device');

  static bool get _android => defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> accessGranted() async {
    if (!_android) return false;
    try {
      return await _device.invokeMethod<bool>('silenceAccess') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openAccessSettings() => _call('openSilenceAccessSettings');

  @override
  Future<void> scheduleWindows(List<SilenceWindowRequest> windows) =>
      _call('scheduleSilenceWindows', [
        for (final w in windows)
          {
            'id': w.id,
            'startMillis': w.startAt.millisecondsSinceEpoch,
            'endMillis': w.endAt.millisecondsSinceEpoch,
            'level': w.level.name,
          },
      ]);

  @override
  Future<List<ActiveSilence>> activeWindows() async {
    if (!_android) return const [];
    try {
      final rows =
          await _device.invokeListMethod<Map<Object?, Object?>>(
            'activeSilenceWindows',
          ) ??
          const [];
      return [
        for (final r in rows)
          (
            id: r['id']! as int,
            endAt: DateTime.fromMillisecondsSinceEpoch(
              r['endMillis']! as int,
              isUtc: true,
            ),
            level: SilenceLevel.values.byName(r['level']! as String),
          ),
      ];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<void> endNow(int id) => _call('endSilenceNow', id);

  @override
  Future<List<SilenceReport>> pendingReports() async {
    if (!_android) return const [];
    try {
      final rows =
          await _device.invokeListMethod<Map<Object?, Object?>>(
            'pendingSilenceReports',
          ) ??
          const [];
      return [
        for (final r in rows)
          (
            id: r['id']! as int,
            phase: r['phase']! as String,
            step: SilenceStep(
              at: DateTime.fromMillisecondsSinceEpoch(
                r['atMillis']! as int,
                isUtc: true,
              ),
              outcome: SilenceOutcome.values.byName(r['outcome']! as String),
              reason: r['reason'] as String?,
            ),
          ),
      ];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<void> acknowledgeReports(List<({int id, String phase})> reports) =>
      reports.isEmpty
      ? Future.value()
      : _call('acknowledgeSilenceReports', [
          for (final r in reports) '${r.id}:${r.phase}',
        ]);

  static Future<void> _call(String method, [Object? arguments]) async {
    if (!_android) return;
    try {
      await _device.invokeMethod<void>(method, arguments);
    } on MissingPluginException {
      // No Do Not Disturb here; silence reads as inactive.
    }
  }
}
