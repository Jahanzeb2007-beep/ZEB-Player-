import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/security/pin_rules.dart';

void main() {
  group('PinPolicy.validate', () {
    test('accepts valid 4, 5 and 6 digit PINs', () {
      expect(PinPolicy.validate('4821'), isNull);
      expect(PinPolicy.validate('58391'), isNull);
      expect(PinPolicy.validate('482916'), isNull);
    });

    test('rejects wrong length and non-digits', () {
      expect(PinPolicy.validate('123'), 'pin_length');
      expect(PinPolicy.validate('1234567'), 'pin_length');
      expect(PinPolicy.validate('12a4'), 'pin_length');
    });

    test('rejects identical digits', () {
      expect(PinPolicy.validate('1111'), 'pin_same_digits');
    });

    test('rejects ascending and descending sequences', () {
      expect(PinPolicy.validate('1234'), 'pin_sequence');
      expect(PinPolicy.validate('4321'), 'pin_sequence');
      expect(PinPolicy.validate('98765'), 'pin_sequence');
    });
  });

  group('PinAttemptLimiter.lockFor', () {
    test('does not lock after 1 to 4 failures', () {
      for (var count = 1; count <= 4; count++) {
        expect(PinAttemptLimiter.lockFor(count), isNull, reason: 'Failure count: $count');
      }
    });

    test('lock durations grow with failures', () {
      expect(PinAttemptLimiter.lockFor(5), const Duration(seconds: 30));
      expect(PinAttemptLimiter.lockFor(6), const Duration(minutes: 1));
      expect(PinAttemptLimiter.lockFor(7), const Duration(minutes: 5));
      expect(PinAttemptLimiter.lockFor(8), const Duration(minutes: 15));
      expect(PinAttemptLimiter.lockFor(9), const Duration(minutes: 60));
      expect(PinAttemptLimiter.lockFor(12), const Duration(minutes: 60));
      expect(PinAttemptLimiter.lockFor(20), const Duration(minutes: 60));
    });
  });

  group('PinAttemptLimiter', () {
    late DateTime fakeNow;
    late InMemoryPinAttemptStore store;
    late PinAttemptLimiter limiter;

    setUp(() {
      fakeNow = DateTime(2026, 11, 29, 12);
      store = InMemoryPinAttemptStore();
      limiter = PinAttemptLimiter(store, now: () => fakeNow);
    });

    test('four failures do not cause a lock', () async {
      for (var i = 0; i < 4; i++) {
        expect(await limiter.registerFailure(), isNull);
      }
      expect(await limiter.remainingLock(), isNull);
      final state = await store.load();
      expect(state.failedCount, 4);
      expect(state.lockedUntil, isNull);
    });

    test('fifth failure applies a 30-second lock', () async {
      for (var i = 0; i < 4; i++) {
        await limiter.registerFailure();
      }
      expect(await limiter.registerFailure(), const Duration(seconds: 30));
      expect(await limiter.remainingLock(), const Duration(seconds: 30));
      final state = await store.load();
      expect(state.failedCount, 5);
      expect(state.lockedUntil, fakeNow.add(const Duration(seconds: 30)));
    });

    test('remainingLock counts down using the injected clock', () async {
      for (var i = 0; i < 5; i++) {
        await limiter.registerFailure();
      }
      expect(await limiter.remainingLock(), const Duration(seconds: 30));
      fakeNow = fakeNow.add(const Duration(seconds: 10));
      expect(await limiter.remainingLock(), const Duration(seconds: 20));
      fakeNow = fakeNow.add(const Duration(seconds: 5));
      expect(await limiter.remainingLock(), const Duration(seconds: 15));
    });

    test('expired lock returns null', () async {
      for (var i = 0; i < 5; i++) {
        await limiter.registerFailure();
      }
      fakeNow = fakeNow.add(const Duration(seconds: 31));
      expect(await limiter.remainingLock(), isNull);
      expect((await store.load()).failedCount, 5);
    });

    test('registerSuccess resets failed count and lock', () async {
      for (var i = 0; i < 5; i++) {
        await limiter.registerFailure();
      }
      expect(await limiter.remainingLock(), isNotNull);
      await limiter.registerSuccess();
      final state = await store.load();
      expect(state.failedCount, 0);
      expect(state.lockedUntil, isNull);
      expect(await limiter.remainingLock(), isNull);
    });

    test('a new failure after successful reset starts at one', () async {
      for (var i = 0; i < 5; i++) {
        await limiter.registerFailure();
      }
      await limiter.registerSuccess();
      expect(await limiter.registerFailure(), isNull);
      final state = await store.load();
      expect(state.failedCount, 1);
      expect(state.lockedUntil, isNull);
    });

    test('lock duration increases with later failures', () async {
      for (var i = 0; i < 5; i++) {
        await limiter.registerFailure();
      }
      fakeNow = fakeNow.add(const Duration(seconds: 31));
      expect(await limiter.remainingLock(), isNull);
      expect(await limiter.registerFailure(), const Duration(minutes: 1));
      expect((await store.load()).failedCount, 6);
      expect(await limiter.remainingLock(), const Duration(minutes: 1));
    });
  });
}
