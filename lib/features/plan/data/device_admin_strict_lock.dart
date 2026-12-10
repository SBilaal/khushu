import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/plan_ports.dart';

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
}
