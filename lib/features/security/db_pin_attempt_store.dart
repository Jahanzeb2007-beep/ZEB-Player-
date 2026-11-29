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
    );
  }

  @override
  Future<void> save(PinAttemptState state) =>
      db.savePinAttempt(state.failedCount, state.lockedUntil?.millisecondsSinceEpoch);
}
