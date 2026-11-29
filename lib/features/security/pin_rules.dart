class PinPolicy {
  PinPolicy._();

  static String? validate(String pin) {
    if (!RegExp(r'^[0-9]{4,6}$').hasMatch(pin)) {
      return 'pin_length';
    }

    if (pin.split('').every((digit) => digit == pin[0])) {
      return 'pin_same_digits';
    }

    final digits = pin.codeUnits.map((c) => c - 48).toList();

    var ascending = true;
    var descending = true;

    for (var i = 1; i < digits.length; i++) {
      if (digits[i] != digits[i - 1] + 1) {
        ascending = false;
      }

      if (digits[i] != digits[i - 1] - 1) {
        descending = false;
      }
    }

    if (ascending || descending) {
      return 'pin_sequence';
    }

    return null;
  }
}

class PinAttemptState {
  const PinAttemptState({
    this.failedCount = 0,
    this.lockedUntil,
  });

  final int failedCount;
  final DateTime? lockedUntil;
}

abstract class PinAttemptStore {
  Future<PinAttemptState> load();

  Future<void> save(PinAttemptState state);
}

class InMemoryPinAttemptStore implements PinAttemptStore {
  PinAttemptState _state = const PinAttemptState();

  @override
  Future<PinAttemptState> load() async {
    return _state;
  }

  @override
  Future<void> save(PinAttemptState state) async {
    _state = state;
  }
}

class PinAttemptLimiter {
  PinAttemptLimiter(
    this.store, {
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final PinAttemptStore store;
  final DateTime Function() _now;

  static Duration? lockFor(int failedCount) {
    if (failedCount < 5) {
      return null;
    }

    if (failedCount == 5) {
      return const Duration(seconds: 30);
    }

    if (failedCount == 6) {
      return const Duration(minutes: 1);
    }

    if (failedCount == 7) {
      return const Duration(minutes: 5);
    }

    if (failedCount == 8) {
      return const Duration(minutes: 15);
    }

    return const Duration(minutes: 60);
  }

  Future<Duration?> remainingLock() async {
    final state = await store.load();
    final lockedUntil = state.lockedUntil;

    if (lockedUntil == null) {
      return null;
    }

    final remaining = lockedUntil.difference(_now());

    if (remaining <= Duration.zero) {
      return null;
    }

    return remaining;
  }

  Future<Duration?> registerFailure() async {
    final current = await store.load();
    final newCount = current.failedCount + 1;
    final duration = lockFor(newCount);

    final lockedUntil = duration == null
        ? null
        : _now().add(duration);

    await store.save(
      PinAttemptState(
        failedCount: newCount,
        lockedUntil: lockedUntil,
      ),
    );

    return duration;
  }

  Future<void> registerSuccess() async {
    await store.save(
      const PinAttemptState(),
    );
  }
}
