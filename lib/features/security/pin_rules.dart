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
    this.lockStartedElapsedMs,
    this.lockDurationMs,
    this.lockBootId,
  });

  final int failedCount;
  final DateTime? lockedUntil;
  final int? lockStartedElapsedMs;
  final int? lockDurationMs;
  final String? lockBootId;
}

abstract class PinAttemptStore {
  Future<PinAttemptState> load();
  Future<void> save(PinAttemptState state);
}

class InMemoryPinAttemptStore implements PinAttemptStore {
  PinAttemptState _state = const PinAttemptState();
  @override
  Future<PinAttemptState> load() async => _state;
  @override
  Future<void> save(PinAttemptState state) async {
    _state = state;
  }
}

class PinSecurityClockReading {
  const PinSecurityClockReading(this.elapsedRealtimeMs, this.bootId);
  final int elapsedRealtimeMs;
  final String bootId;
}

abstract class PinSecurityClock {
  Future<PinSecurityClockReading> read();
}

class PinAttemptLimiter {
  PinAttemptLimiter(
    this.store, {
    DateTime Function()? now,
    required PinSecurityClock clock,
  }) : _now = now ?? DateTime.now,
       _clock = clock;

  final PinAttemptStore store;
  final DateTime Function() _now;
  final PinSecurityClock _clock;

  static Duration? lockFor(int failedCount) {
    if (failedCount < 5) return null;
    if (failedCount == 5) return const Duration(minutes: 5);
    if (failedCount == 6) return const Duration(minutes: 15);
    if (failedCount == 7) return const Duration(minutes: 30);
    return const Duration(minutes: 60);
  }

  Future<Duration?> remainingLock() async {
    final state = await store.load();
    final durationMs = state.lockDurationMs;
    final started = state.lockStartedElapsedMs;
    final boot = state.lockBootId;
    if (durationMs != null && started != null && boot != null) {
      final current = await _clock.read();
      if (current.bootId != boot) {
        // A reboot invalidates the old monotonic origin. Restart the full safe
        // lock rather than trusting wall-clock time, which may have been changed.
        final updated = PinAttemptState(
          failedCount: state.failedCount,
          lockedUntil: _now().add(Duration(milliseconds: durationMs)),
          lockStartedElapsedMs: current.elapsedRealtimeMs,
          lockDurationMs: durationMs,
          lockBootId: current.bootId,
        );
        await store.save(updated);
        return Duration(milliseconds: durationMs);
      }
      final elapsed = current.elapsedRealtimeMs - started;
      final remainingMs = durationMs - elapsed;
      return remainingMs <= 0 ? null : Duration(milliseconds: remainingMs);
    }
    // Legacy records (from pre-PV13) receive a full conservative lock once.
    final legacyUntil = state.lockedUntil;
    if (legacyUntil == null) return null;
    // A legacy timestamp can already have been bypassed by changing the wall
    // clock before this upgrade. Reapply the full policy duration once.
    final remaining = lockFor(state.failedCount);
    if (remaining == null) return null;
    final current = await _clock.read();
    await store.save(
      PinAttemptState(
        failedCount: state.failedCount,
        lockedUntil: _now().add(remaining),
        lockStartedElapsedMs: current.elapsedRealtimeMs,
        lockDurationMs: remaining.inMilliseconds,
        lockBootId: current.bootId,
      ),
    );
    return remaining;
  }

  Future<Duration?> registerFailure() async {
    final currentState = await store.load();
    final newCount = currentState.failedCount + 1;
    final duration = lockFor(newCount);
    if (duration == null) {
      await store.save(PinAttemptState(failedCount: newCount));
      return null;
    }
    final reading = await _clock.read();
    await store.save(
      PinAttemptState(
        failedCount: newCount,
        lockedUntil: _now().add(duration),
        lockStartedElapsedMs: reading.elapsedRealtimeMs,
        lockDurationMs: duration.inMilliseconds,
        lockBootId: reading.bootId,
      ),
    );
    return duration;
  }

  Future<void> registerSuccess() async => store.save(const PinAttemptState());
}
