import 'package:flutter/services.dart';

import '../../data/db/vault_database.dart';
import 'pin_rules.dart';

/// Keeps the wrong-PIN counter in the encrypted vault database, so closing and
/// reopening the app does not reset the lock.
class DbPinAttemptStore implements PinAttemptStore {
  DbPinAttemptStore(this.db);

  final VaultDatabase db;

  @override
  Future<PinAttemptState> load() async {
    final row = await db.pinAttempt();
    if (row == null) return const PinAttemptState();
    final ms = row.lockedUntilMs;
    return PinAttemptState(
      failedCount: row.failedCount,
      lockedUntil: ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms),
      lockStartedElapsedMs: row.lockStartedElapsedMs,
      lockDurationMs: row.lockDurationMs,
      lockBootId: row.lockBootId,
    );
  }

  @override
  Future<void> save(PinAttemptState state) => db.savePinAttempt(
        state.failedCount,
        state.lockedUntil?.millisecondsSinceEpoch,
        lockStartedElapsedMs: state.lockStartedElapsedMs,
        lockDurationMs: state.lockDurationMs,
        lockBootId: state.lockBootId,
      );
}

class NativePinSecurityClock implements PinSecurityClock {
  static const MethodChannel _channel = MethodChannel('zeb/system');
  @override
  Future<PinSecurityClockReading> read() async {
    final value =
        await _channel.invokeMapMethod<String, dynamic>('securityClock');
    if (value == null ||
        value['elapsedRealtimeMs'] is! int ||
        value['bootId'] is! String) {
      throw StateError('Native security clock unavailable.');
    }
    return PinSecurityClockReading(
        value['elapsedRealtimeMs'] as int, value['bootId'] as String);
  }
}
