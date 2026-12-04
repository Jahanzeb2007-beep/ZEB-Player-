import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'awake_position_store.dart';
import 'sleep_detector.dart';
import 'smart_sensors.dart';
import 'smart_settings.dart';

enum SleepPhase {
  idle,
  warning,
  fading,
  paused,
}

class SleepSmartController extends ChangeNotifier
    with WidgetsBindingObserver {
  SleepSmartController({
    required this.position,
    required this.isPlaying,
    required this.pause,
    required this.getVolume,
    required this.setVolume,
    required this.lastTouch,
    required this.videoKey,
  });

  static const String _sensorOwner = 'sleep';

  static const Duration _warningDuration = Duration(seconds: 30);
  static const Duration _cooldownDuration = Duration(minutes: 10);
  static const Duration _awakeSaveInterval = Duration(seconds: 10);

  final Duration Function() position;
  final bool Function() isPlaying;
  final Future<void> Function() pause;
  final Future<double> Function() getVolume;
  final Future<void> Function(double) setVolume;
  final DateTime Function() lastTouch;
  final String videoKey;

  SleepPhase _phase = SleepPhase.idle;
  SleepDetector? _detector;
  // Cancelled in stop() through a local alias (so a restart during the await is safe).
  // ignore: cancel_subscriptions
  StreamSubscription<SmartEvent>? _eventSubscription;

  DateTime? _warningStartedAt;
  DateTime? _cooldownUntil;
  DateTime? _lastAwakeSaveAt;
  DateTime? _lastTouchSeen;

  double? _originalVolume;

  bool _started = false;
  bool _hasSensorOwner = false;
  bool _tickBusy = false;
  bool _disposed = false;

  int _warningGeneration = 0;

  SleepPhase get phase => _phase;

  /// True while the sensors / detector are running for this video.
  bool get isRunning => _started;

  /// Called by the player when the user starts playing again after the
  /// controller paused the video. Puts the phase back to idle.
  void acknowledgePaused() {
    if (_phase == SleepPhase.paused) _setPhase(SleepPhase.idle);
  }

  int get secondsLeft {
    if (_phase != SleepPhase.warning || _warningStartedAt == null) {
      return 0;
    }

    final elapsed = DateTime.now().difference(_warningStartedAt!);
    final remaining = _warningDuration.inSeconds - elapsed.inSeconds;

    return remaining.clamp(0, _warningDuration.inSeconds);
  }

  Future<void> start() async {
    if (_started) return;

    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      return;
    }

    final settings = SmartSettings.instance;
    await settings.load();

    if (!settings.sleepOn || !isPlaying()) return;

    _started = true;
    WidgetsBinding.instance.addObserver(this);

    // FIX: a new run always starts from idle (the old "paused" phase never
    // went back to idle).
    _phase = SleepPhase.idle;

    final useMotion = settings.sleepUseMotion;
    final useTouch = settings.sleepUseTouch;
    var useMic = settings.sleepUseMic;
    // The camera part is not installed in this build, so it is never used.
    const useCamera = false;

    // If the user switched the microphone permission off in phone Settings,
    // quietly continue with motion + touch only.
    if (useMic && !await _micPermissionGranted()) {
      useMic = false;
    }

    _lastTouchSeen = lastTouch();

    final detector = SleepDetector(
      SleepConfig(
        useMotion: useMotion,
        useTouch: useTouch,
        useCamera: useCamera,
        useMic: useMic,
        sensitivity: settings.sleepSensitivity,
        waitMinutes: settings.sleepWaitMin,
      ),
    );

    detector.onTouch(_lastTouchSeen!);
    _detector = detector;

    _eventSubscription = SmartSensors.instance.events.listen(
      _handleSensorEvent,
      onError: (_) {},
    );

    // FIX: all sensors are requested in ONE acquire() call. Three separate
    // calls with the same owner name replaced each other, so only the last
    // sensor stayed on.
    if (useMotion || useMic) {
      try {
        await SmartSensors.instance.acquire(
          _sensorOwner,
          motion: useMotion,
          mic: useMic,
        );
        _hasSensorOwner = true;
      } on Object catch (_) {
        // Continue with touch only.
      }
    }

    if (!_started) return;

    // Rebuild the detector with only sensors that were acquired successfully.
    _detector = SleepDetector(
      SleepConfig(
        useMotion: useMotion,
        useTouch: useTouch,
        useCamera: useCamera,
        useMic: useMic,
        sensitivity: settings.sleepSensitivity,
        waitMinutes: settings.sleepWaitMin,
      ),
    );

    _detector!.onTouch(_lastTouchSeen!);
  }

  Future<bool> _micPermissionGranted() async {
    try {
      final bool? ok = await const MethodChannel('zeb/smart')
          .invokeMethod<bool>('permissionStatus', {'kind': 'mic'});
      return ok == true;
    } on Object catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    _started = false;
    WidgetsBinding.instance.removeObserver(this);

    await _cancelWarning(restoreVolume: true);

    final subscription = _eventSubscription;
    _eventSubscription = null;
    await subscription?.cancel();

    _detector = null;
    _lastTouchSeen = null;
    _lastAwakeSaveAt = null;
    _cooldownUntil = null;

    if (_hasSensorOwner) {
      _hasSensorOwner = false;

      try {
        await SmartSensors.instance.release(_sensorOwner);
      } on Object catch (_) {
        // Sensor release must not interrupt normal playback.
      }
    }

    if (_phase != SleepPhase.paused) {
      _setPhase(SleepPhase.idle);
    }
  }

  void onTick() {
    if (!_started || _tickBusy || _disposed) return;

    _tickBusy = true;
    unawaited(_processTick());
  }

  void onUserTouched() {
    if (!_started) return;

    final now = DateTime.now();
    _lastTouchSeen = now;
    _detector?.onTouch(now);

    if (_phase == SleepPhase.warning ||
        _phase == SleepPhase.fading) {
      _cooldownUntil = now.add(_cooldownDuration);
      unawaited(_cancelWarning(restoreVolume: true));
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _started) {
      unawaited(stop());
    }
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(stop());
    super.dispose();
  }

  void _handleSensorEvent(SmartEvent event) {
    if (!_started || !isPlaying()) return;

    final detector = _detector;
    if (detector == null) return;

    final now = DateTime.now();

    if (event is MotionEvent) {
      detector.onMotion(event, now);
    } else if (event is MicEvent) {
      detector.onMic(event, now);
    } else if (event is EyesEvent) {
      detector.onEyes(event, now);
    }
  }

  Future<void> _processTick() async {
    try {
      if (!_started) return;

      if (!isPlaying()) {
        await stop();
        return;
      }

      final detector = _detector;
      if (detector == null) return;

      final now = DateTime.now();
      final currentTouch = lastTouch();

      if (_lastTouchSeen == null ||
          currentTouch.isAfter(_lastTouchSeen!)) {
        _lastTouchSeen = currentTouch;
        detector.onTouch(currentTouch);

        if (_phase == SleepPhase.warning ||
            _phase == SleepPhase.fading) {
          _cooldownUntil = now.add(_cooldownDuration);
          await _cancelWarning(restoreVolume: true);
        }
      }

      if (detector.looksAwake(now)) {
        await _saveAwakePositionIfDue(now);

        if (_phase == SleepPhase.warning ||
            _phase == SleepPhase.fading) {
          _cooldownUntil = now.add(_cooldownDuration);
          await _cancelWarning(restoreVolume: true);
        }
      }

      if (_phase == SleepPhase.warning ||
          _phase == SleepPhase.fading) {
        await _updateWarning(now);
        return;
      }

      if (_phase != SleepPhase.idle) return;

      final cooldown = _cooldownUntil;
      if (cooldown != null && now.isBefore(cooldown)) return;

      if (detector.shouldWarn(now)) {
        await _beginWarning(now);
      }
    } on Object catch (_) {
      // A smart feature error must not stop normal playback.
      await _cancelWarning(restoreVolume: true);
    } finally {
      _tickBusy = false;
    }
  }

  Future<void> _saveAwakePositionIfDue(DateTime now) async {
    final lastSaved = _lastAwakeSaveAt;

    if (lastSaved != null &&
        now.difference(lastSaved) < _awakeSaveInterval) {
      return;
    }

    _lastAwakeSaveAt = now;

    try {
      await AwakePositionStore.save(videoKey, position());
    } on Object catch (_) {
      // Saving an awake position is optional.
    }
  }

  Future<void> _beginWarning(DateTime now) async {
    if (_phase != SleepPhase.idle || !_started) return;

    _warningGeneration++;
    final generation = _warningGeneration;

    _warningStartedAt = now;
    _originalVolume = null;
    _setPhase(SleepPhase.warning);

    try {
      final volume = await getVolume();

      if (!_isCurrentWarning(generation)) return;

      _originalVolume = volume.clamp(0.0, 1.0).toDouble();
      await _applyWarningVolume(now);
    } on Object catch (_) {
      // Keep the warning active even if volume control is unavailable.
    }
  }

  Future<void> _updateWarning(DateTime now) async {
    final startedAt = _warningStartedAt;
    if (startedAt == null) return;

    final elapsed = now.difference(startedAt);

    if (elapsed >= _warningDuration) {
      await _finishWarning();
      return;
    }

    _setPhase(SleepPhase.fading);
    await _applyWarningVolume(now);
    if (!_disposed) notifyListeners();
  }

  Future<void> _applyWarningVolume(DateTime now) async {
    final original = _originalVolume;
    final startedAt = _warningStartedAt;

    if (original == null || startedAt == null) return;

    final elapsedMs = now.difference(startedAt).inMilliseconds;
    final progress = (elapsedMs / _warningDuration.inMilliseconds)
        .clamp(0.0, 1.0)
        .toDouble();

    final multiplier = 1.0 - (0.9 * progress);
    final targetVolume = (original * multiplier).clamp(0.0, 1.0);

    try {
      await setVolume(targetVolume.toDouble());
    } on Object catch (_) {
      // Volume control may not be supported on every device.
    }
  }

  Future<void> _finishWarning() async {
    if (_phase != SleepPhase.warning &&
        _phase != SleepPhase.fading) {
      return;
    }

    _warningGeneration++;

    // FIX: the "last awake position" is NOT overwritten here. It was saved
    // while the user still looked awake; saving the sleeping position again
    // would make the resume question useless.
    _setPhase(SleepPhase.paused);

    try {
      await pause();
    } finally {
      // FIX: restore the volume only AFTER the pause, so the sound does not
      // jump back to full for a moment.
      await _restoreOriginalVolume();
      await _releaseSensors();
    }
  }

  Future<void> _cancelWarning({
    required bool restoreVolume,
  }) async {
    _warningGeneration++;

    final wasWarning = _phase == SleepPhase.warning ||
        _phase == SleepPhase.fading;

    _warningStartedAt = null;

    if (restoreVolume) {
      await _restoreOriginalVolume();
    }

    if (wasWarning && _phase != SleepPhase.paused) {
      _setPhase(SleepPhase.idle);
    }
  }

  Future<void> _restoreOriginalVolume() async {
    final original = _originalVolume;
    _originalVolume = null;

    if (original == null) return;

    try {
      await setVolume(original.clamp(0.0, 1.0).toDouble());
    } on Object catch (_) {
      // Do not let a volume error interrupt playback.
    }
  }

  Future<void> _releaseSensors() async {
    if (!_hasSensorOwner) return;

    _hasSensorOwner = false;

    try {
      await SmartSensors.instance.release(_sensorOwner);
    } on Object catch (_) {
      // Sensor release must not interrupt normal playback.
    }
  }

  bool _isCurrentWarning(int generation) {
    return _started &&
        generation == _warningGeneration &&
        (_phase == SleepPhase.warning ||
            _phase == SleepPhase.fading);
  }

  void _setPhase(SleepPhase value) {
    if (_phase == value) return;

    _phase = value;

    if (!_disposed) {
      notifyListeners();
    }
  }
}
