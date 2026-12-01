import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../engines/audio_fx.dart';
import 'smart_sensors.dart';
import 'smart_settings.dart';

class NoiseAdaptiveController extends ChangeNotifier {
  NoiseAdaptiveController({
    required AudioFx Function() currentFx,
    required Future<void> Function(AudioFx) applyFx,
    required bool Function() engineSupportsFx,
  })  : _currentFx = currentFx,
        _applyFx = applyFx,
        _engineSupportsFx = engineSupportsFx;

  static const String _owner = 'noise';
  static const Duration _windowDuration = Duration(seconds: 20);
  static const Duration _updateInterval = Duration(seconds: 2);
  static const Duration _manualPauseDuration = Duration(seconds: 60);

  static const int _maximumAdaptiveBoost = 40;
  static const int _maximumStepChange = 5;
  static const double _hysteresisDb = 3.0;
  static const double _smoothingFactor = 0.20;

  final AudioFx Function() _currentFx;
  final Future<void> Function(AudioFx) _applyFx;
  final bool Function() _engineSupportsFx;
  final SmartSettings _settings = SmartSettings.instance;

  final List<_NoiseSample> _samples = <_NoiseSample>[];

  StreamSubscription<SmartEvent>? _subscription;
  StreamSubscription<void>? _backgroundSubscription;
  bool _micAcquired = false;
  bool _acquiring = false;
  int _micFailures = 0;
  Timer? _pollTimer;

  AudioFx? _originalFx;
  AudioFx? _lastAppliedFx;

  DateTime? _lastUpdate;
  DateTime? _manualPauseUntil;

  double _ambientDb = 0;
  double? _smoothedAmbientDb;
  double _lastHysteresisAmbientDb = 0;

  int _boostPercent = 0;
  bool _started = false;
  bool _busy = false;
  bool _settingsListenerAdded = false;

  bool _disposed = false;

  /// True while the controller is running (microphone / timer active).
  bool get isRunning => _started;

  @override
  void notifyListeners() {
    // FIX: stop() finishes after dispose(); never notify a disposed notifier.
    if (_disposed) return;
    super.notifyListeners();
  }

  double get ambientDb => _ambientDb;

  int get boostPercent => _boostPercent;

  // Output-device detection is not part of the supplied app contract.
  // Report the conservative state until reliable detection is added.
  bool get limitedBySpeaker => true;

  bool get canAdapt => _engineSupportsFx();

  bool get unavailableForCurrentEngine => !_engineSupportsFx();

  /// Uses the 10th percentile so short loud peaks do not define the floor.
  static double estimateAmbientFloor(List<double> values) {
    final sorted = values
        .where((value) => value.isFinite)
        .map((value) => value.clamp(0.0, 90.0).toDouble())
        .toList()
      ..sort();

    if (sorted.isEmpty) return 0;

    final index = ((sorted.length - 1) * 0.10).floor();
    return sorted[index];
  }

  static double smoothAmbient(double previous, double current) {
    if (!previous.isFinite) return current;
    if (!current.isFinite) return previous;

    return previous + ((current - previous) * _smoothingFactor);
  }

  /// Maps ambient/manual level to an additional boost from 0% to 40%.
  ///
  /// AudioFx.profile='noisy' supplies the existing speech-band lift,
  /// high-pass filtering and compression. AudioFx.boost supplies gain.
  static int targetBoostFor({
    required bool manual,
    required int manualLevel,
    required double ambientDb,
    required int strength,
  }) {
    final safeStrength = strength.clamp(0, 100).toDouble();
    final double level;

    if (manual) {
      level = manualLevel.clamp(0, 100).toDouble();
    } else {
      level = ((ambientDb - 35.0) / 30.0 * 100.0)
          .clamp(0.0, 100.0);
    }

    final scaled = level *
        (_maximumAdaptiveBoost / 100.0) *
        (safeStrength / 100.0);

    return scaled.round().clamp(0, _maximumAdaptiveBoost).toInt();
  }

  static int applyHysteresis({
    required int current,
    required int target,
    required double ambientChangeDb,
  }) {
    if (ambientChangeDb.abs() < _hysteresisDb) {
      return current;
    }
    return target;
  }

  Future<void> start() async {
    if (_started) return;

    await _settings.load();

    if (!_settings.noiseOn || !_engineSupportsFx()) return;

    _started = true;
    _originalFx = _currentFx();
    _lastAppliedFx = _originalFx;

    _lastUpdate = null;
    _manualPauseUntil = null;
    _lastHysteresisAmbientDb = 0;

    _samples.clear();
    _ambientDb = 0;
    _smoothedAmbientDb = null;
    _boostPercent = 0;

    if (!_settingsListenerAdded) {
      _settings.addListener(_onSettingsChanged);
      _settingsListenerAdded = true;
    }

    if (!_settings.noiseManual) {
      await _startMicrophone();
    }

    // Also polls in manual mode so Audio Studio edits are detected.
    _pollTimer?.cancel();
    _pollTimer = Timer.periodic(_updateInterval, (_) {
      _reacquireMicIfNeeded();
      unawaited(_updateEffect());
    });

    await _updateEffect(force: true);
    notifyListeners();
  }

  Future<void> _startMicrophone() async {
    if (_subscription != null) return;

    _subscription = SmartSensors.instance.events.listen(
      _onSmartEvent,
      onError: (_) {},
    );

    // When the app goes to the background the sensors are stopped by SmartSensors.
    // Remember it, so the microphone is started again after the app comes back.
    _backgroundSubscription ??= SmartSensors.instance.wentToBackground.listen(
      (_) => _micAcquired = false,
      onError: (_) {},
    );

    await _acquireMicrophone();
  }

  Future<void> _acquireMicrophone() async {
    if (_acquiring) return;
    _acquiring = true;

    try {
      await SmartSensors.instance.acquire(_owner, mic: true);
      _micAcquired = true;
      _micFailures = 0;
    } catch (_) {
      // Manual override remains available if microphone access fails.
      _micFailures++;
    } finally {
      _acquiring = false;
    }
  }

  void _reacquireMicIfNeeded() {
    if (!_started || _settings.noiseManual || _subscription == null) return;
    if (_micAcquired || _acquiring || _micFailures >= 3) return;

    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;

    unawaited(_acquireMicrophone());
  }

  Future<void> _stopMicrophone() async {
    await _subscription?.cancel();
    _subscription = null;

    await _backgroundSubscription?.cancel();
    _backgroundSubscription = null;
    _micAcquired = false;
    _micFailures = 0;

    try {
      await SmartSensors.instance.release(_owner);
    } catch (_) {
      // Continue without microphone input.
    }
  }

  Future<void> stop() async {
    if (!_started && _originalFx == null) {
      _removeSettingsListener();
      return;
    }

    _started = false;

    _pollTimer?.cancel();
    _pollTimer = null;

    await _stopMicrophone();

    final original = _originalFx;

    _originalFx = null;
    _lastAppliedFx = null;
    _samples.clear();
    _lastUpdate = null;
    _manualPauseUntil = null;
    _ambientDb = 0;
    _smoothedAmbientDb = null;
    _lastHysteresisAmbientDb = 0;
    _boostPercent = 0;

    if (original != null) {
      await _applyFx(original);
    }

    _removeSettingsListener();
    notifyListeners();
  }

  void _removeSettingsListener() {
    if (_settingsListenerAdded) {
      _settings.removeListener(_onSettingsChanged);
      _settingsListenerAdded = false;
    }
  }

  void _onSettingsChanged() {
    if (!_started) return;

    if (!_settings.noiseOn || !_engineSupportsFx()) {
      unawaited(stop());
      return;
    }

    unawaited(_refreshMode());
  }

  Future<void> _refreshMode() async {
    if (!_started || _busy) return;

    if (_settings.noiseManual) {
      await _stopMicrophone();
    } else {
      await _startMicrophone();
    }

    // The regular update interval is still respected.
    await _updateEffect();
  }

  void _onSmartEvent(SmartEvent event) {
    if (!_started || _settings.noiseManual) return;
    if (event is! MicEvent || !event.db.isFinite) return;

    final now = DateTime.now();

    _samples.add(_NoiseSample(
      time: now,
      db: event.db.clamp(0.0, 90.0).toDouble(),
    ));

    final cutoff = now.subtract(_windowDuration);
    _samples.removeWhere((sample) => sample.time.isBefore(cutoff));

    final floor = estimateAmbientFloor(
      _samples.map((sample) => sample.db).toList(),
    );

    _ambientDb = floor;

    if (_smoothedAmbientDb == null) {
      _smoothedAmbientDb = floor;
      _lastHysteresisAmbientDb = floor;
    } else {
      _smoothedAmbientDb = smoothAmbient(
        _smoothedAmbientDb!,
        floor,
      );
    }

    _maybeUpdate(now);
    notifyListeners();
  }

  void _maybeUpdate(DateTime now) {
    if (!_started || _busy) return;

    final last = _lastUpdate;
    if (last != null && now.difference(last) < _updateInterval) {
      return;
    }

    unawaited(_updateEffect());
  }

  Future<void> _updateEffect({bool force = false}) async {
    if (!_started || _busy || !_engineSupportsFx()) return;

    final now = DateTime.now();

    if (!force) {
      final last = _lastUpdate;
      if (last != null && now.difference(last) < _updateInterval) {
        return;
      }
    }

    _busy = true;

    try {
      final actualFx = _currentFx();

      // A difference from our last output means the user changed Audio Studio.
      final expectedFx = _lastAppliedFx;
      if (expectedFx != null && !_sameFx(actualFx, expectedFx)) {
        _originalFx = actualFx;
        _manualPauseUntil = now.add(_manualPauseDuration);
        _lastAppliedFx = actualFx;
        _lastUpdate = now;
        return;
      }

      final pauseUntil = _manualPauseUntil;
      if (pauseUntil != null && now.isBefore(pauseUntil)) {
        _lastUpdate = now;
        return;
      }

      if (pauseUntil != null) {
        _manualPauseUntil = null;
      }

      final base = _originalFx ?? actualFx;

      final target = targetBoostFor(
        manual: _settings.noiseManual,
        manualLevel: _settings.noiseManualLevel,
        ambientDb: _smoothedAmbientDb ?? _ambientDb,
        strength: _settings.noiseStrength,
      );

      var hysteresisTarget = target;

      if (!_settings.noiseManual && _smoothedAmbientDb != null) {
        final ambientChange =
            _smoothedAmbientDb! - _lastHysteresisAmbientDb;

        hysteresisTarget = applyHysteresis(
          current: _boostPercent,
          target: target,
          ambientChangeDb: ambientChange,
        );

        // Move the hysteresis reference only after the threshold is crossed.
        if (ambientChange.abs() >= _hysteresisDb) {
          _lastHysteresisAmbientDb = _smoothedAmbientDb!;
        }
      }

      final nextBoost = _moveToward(
        _boostPercent,
        hysteresisTarget,
        _maximumStepChange,
      );

      final effect = base.copyWith(
        profile: nextBoost > 0 ? 'noisy' : base.profile,
        boost: (base.boost + nextBoost)
            .clamp(100, AudioFx.maxBoost)
            .toInt(),
        limiter: true,
      );

      await _applyFx(effect);

      _lastAppliedFx = effect;
      _boostPercent = nextBoost;
      _lastUpdate = now;
    } finally {
      _busy = false;
      if (_started) notifyListeners();
    }
  }

  int _moveToward(int current, int target, int maximumStep) {
    if (target > current) {
      return math.min(current + maximumStep, target).toInt();
    }
    if (target < current) {
      return math.max(current - maximumStep, target).toInt();
    }
    return current;
  }

  bool _sameFx(AudioFx a, AudioFx b) {
    if (a.profile != b.profile ||
        a.boost != b.boost ||
        a.limiter != b.limiter ||
        a.bass != b.bass ||
        a.virtualizer != b.virtualizer ||
        a.autoLevel != b.autoLevel ||
        a.denoise != b.denoise ||
        a.bands.length != b.bands.length) {
      return false;
    }

    for (var i = 0; i < a.bands.length; i++) {
      if (a.bands[i] != b.bands[i]) return false;
    }

    return true;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(stop());
    super.dispose();
  }
}

class _NoiseSample {
  const _NoiseSample({
    required this.time,
    required this.db,
  });

  final DateTime time;
  final double db;
}
