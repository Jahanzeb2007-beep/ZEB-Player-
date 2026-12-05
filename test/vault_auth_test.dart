import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/data/db/vault_database.dart';
import 'package:zeb_player/data/services/vault_auth.dart';
import 'package:zeb_player/features/security/db_pin_attempt_store.dart';
import 'package:zeb_player/features/security/pin_rules.dart';

class TestPinClock implements PinSecurityClock {
  int elapsed = 1000;
  @override
  Future<PinSecurityClockReading> read() async =>
      PinSecurityClockReading(elapsed, 'test-boot');
}

void main() {
  late VaultDatabase vault;
  late VaultAuth auth;

  setUp(() {
    vault = VaultDatabase(NativeDatabase.memory());
    auth = VaultAuth(vault, iterations: 1000);
  });
  tearDown(() => vault.close());

  test('hasRecoveryKey is false until a key is created', () async {
    expect(await auth.hasRecoveryKey(), isFalse);
    await auth.createRecoveryKey();
    expect(await auth.hasRecoveryKey(), isTrue);
  });

  test('changePin needs the correct old PIN', () async {
    await auth.setPin('4821');
    expect(await auth.changePin('0000', '7391'), isFalse);
    expect(await auth.verifyPin('4821'), isTrue);
    expect(await auth.changePin('4821', '7391'), isTrue);
    expect(await auth.verifyPin('7391'), isTrue);
    expect(await auth.verifyPin('4821'), isFalse);
  });

  test(
    'wrong-PIN lock is kept in the database (survives a new limiter)',
    () async {
      final now = DateTime(2026, 11, 29, 12);
      final clock = TestPinClock();
      final first = PinAttemptLimiter(
        DbPinAttemptStore(vault),
        now: () => now,
        clock: clock,
      );
      for (var i = 0; i < 5; i++) {
        await first.registerFailure();
      }
      // A brand-new limiter and store, like after the app was closed and reopened.
      final second = PinAttemptLimiter(
        DbPinAttemptStore(vault),
        now: () => now,
        clock: clock,
      );
      expect(await second.remainingLock(), const Duration(minutes: 5));
      clock.elapsed += const Duration(minutes: 5, seconds: 1).inMilliseconds;
      expect(await second.remainingLock(), isNull);
      await second.registerSuccess();
      expect((await DbPinAttemptStore(vault).load()).failedCount, 0);
    },
  );
}
