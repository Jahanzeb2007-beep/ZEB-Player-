import 'dart:async';

abstract class SleepSignalSource {
  Stream<bool> get asleep;
}

abstract class SleepCastActions {
  Future<void> fadeVolume();
  Future<void> pause();
  Future<void> offerResume(Duration position);
}

class SleepSmartCast {
  SleepSmartCast(
    this.actions, {
    this.confirmation = const Duration(seconds: 30),
  });
  final SleepCastActions actions;
  final Duration confirmation;
  Timer? _timer;
  bool enabled = false, _disposed = false;
  void onSleepDetected(Future<Duration> Function() position) {
    if (!enabled || _disposed) return;
    _timer?.cancel();
    _timer = Timer(confirmation, () async {
      if (_disposed || !enabled) return;
      try {
        await actions.fadeVolume();
        await actions.pause();
        final p = await position();
        if (!_disposed) await actions.offerResume(p);
      } on Object {
        /* resume offer failed: ignore */
      }
    });
  }

  void onAwake() {
    _timer?.cancel();
    _timer = null;
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _timer = null;
  }
}
