import 'package:flutter/foundation.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Abstraction for keeping the device screen awake during hands-free Gritón
/// auto-calling, Full-Screen spotlight mode, or active TV Casting.
abstract interface class WakelockService {
  Future<void> setEnabled(bool enabled);
}

/// Production [WakelockService] backed by `wakelock_plus`.
///
/// Degrades gracefully on platforms or test environments where the native
/// channel is unavailable.
class PlatformWakelockService implements WakelockService {
  const PlatformWakelockService();

  @override
  Future<void> setEnabled(bool enabled) async {
    try {
      await WakelockPlus.toggle(enable: enabled);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[WakelockService] Could not toggle wakelock($enabled): $error');
      }
    }
  }
}

/// No-op implementation for headless unit and widget tests.
class NoopWakelockService implements WakelockService {
  const NoopWakelockService();

  @override
  Future<void> setEnabled(bool enabled) async {}
}
