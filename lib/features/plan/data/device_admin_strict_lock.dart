import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/plan_ports.dart';
import '../domain/strict_lock.dart';

/// Strict Arrival's lock through Android Device Admin, over the
/// `khushu/device` channel (`MainActivity.kt`). Anywhere it cannot be read,
/// including iPhone, Device Admin counts as off, so Strict fails closed.
final class DeviceAdminStrictLock implements StrictLock {
  const DeviceAdminStrictLock();

  static const _device = MethodChannel('khushu/device');

  @override
  Future<bool> deviceAdminActive() async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _device.invokeMethod<bool>('deviceAdminActive') ?? false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> requestDeviceAdmin() => _call('requestDeviceAdmin');

  @override
  Future<void> removeDeviceAdmin() => _call('removeDeviceAdmin');

  static Future<void> _call(String method) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _device.invokeMethod<void>(method);
    } on MissingPluginException {
      // No Device Admin here; it reads as off.
    }
  }

  @override
  Future<void> scheduleLocks(List<StrictLockRequest> locks) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _device.invokeMethod<void>('scheduleStrictLocks', [
        for (final l in locks)
          {'id': l.id, 'atMillis': l.at.millisecondsSinceEpoch},
      ]);
    } on MissingPluginException {
      // Nothing to cancel or set where the channel is absent; Strict cannot
      // arm there either, since Device Admin then reads as off.
    }
  }

  @override
  Future<List<StrictLockReport>> pendingAttempts() async {
    if (defaultTargetPlatform != TargetPlatform.android) return const [];
    try {
      final log =
          await _device.invokeListMethod<Map<Object?, Object?>>(
            'pendingStrictLockAttempts',
          ) ??
          const [];
      return [for (final entry in log) _report(entry)];
    } on MissingPluginException {
      return const [];
    }
  }

  @override
  Future<void> acknowledgeAttempts(List<int> ids) async {
    if (defaultTargetPlatform != TargetPlatform.android || ids.isEmpty) return;
    try {
      await _device.invokeMethod<void>('acknowledgeStrictLockAttempts', ids);
    } on MissingPluginException {
      // Nothing was read either.
    }
  }

  static StrictLockReport _report(Map<Object?, Object?> entry) => (
    id: entry['id']! as int,
    attempt: StrictLockAttempt(
      attemptedAt: DateTime.fromMillisecondsSinceEpoch(
        entry['attemptedAtMillis']! as int,
        isUtc: true,
      ),
      outcome: StrictLockOutcome.values.byName(entry['outcome']! as String),
      reason: entry['reason'] as String?,
    ),
  );
}
