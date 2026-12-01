import 'dart:math' as math;

import 'smart_sensors.dart';

class SleepConfig {
  const SleepConfig({
    required this.useMotion,
    required this.useTouch,
    required this.useCamera,
    required this.useMic,
    required this.sensitivity,
    required this.waitMinutes,
  });

  final bool useMotion;
  final bool useTouch;
  final bool useCamera;
  final bool useMic;
  final int sensitivity;
  final int waitMinutes;
}

class SleepDetector {
  SleepDetector(SleepConfig config) : _config = config;

  final SleepConfig _config;

  static const Duration _minimumVideoAge = Duration(minutes: 2);
  static const Duration _requiredStableTime = Duration(seconds: 60);
  static const Duration _cameraWindow = Duration(seconds: 60);
  static const Duration _micWindow = Duration(seconds: 60);
  static const Duration _motionFullEvidenceTime = Duration(seconds: 120);

  DateTime? _videoStartedAt;
  DateTime? _lastTouchAt;
  DateTime? _motionStillSince;
  DateTime? _aboveThresholdSince;

  final List<_TimedValue> _cameraSamples = <_TimedValue>[];
  final List<_MicSample> _micSamples = <_MicSample>[];

  bool _motionStill = false;

  void onTouch(DateTime now) {
    _ensureStarted(now);
    _lastTouchAt = now;
    _aboveThresholdSince = null;
  }

  void onMotion(MotionEvent event, DateTime now) {
    _ensureStarted(now);

    if (event.still) {
      _motionStillSince ??= now;
    } else {
      _motionStillSince = null;
    }

    _motionStill = event.still;
  }

  void onMic(MicEvent event, DateTime now) {
    if (!_config.useMic) return;

    _ensureStarted(now);

    final db = event.db;
    if (!db.isFinite) return;

    _micSamples.add(_MicSample(now, db.clamp(0.0, 90.0).toDouble()));
    _removeOldMicSamples(now);
  }

  void onEyes(EyesEvent event, DateTime now) {
    if (!_config.useCamera) return;

    _ensureStarted(now);

    final evidence = event.face
        ? event.closed.clamp(0.0, 1.0).toDouble()
        : 0.6;

    _cameraSamples.add(_TimedValue(now, evidence));
    _removeOldCameraSamples(now);
  }

  double score(DateTime now) {
    _ensureStarted(now);

    final signals = _enabledSignals(now);
    if (signals.isEmpty) return 0.0;

    double weightedTotal = 0.0;
    double totalWeight = 0.0;

    for (final signal in signals) {
      weightedTotal += signal.value * signal.weight;
      totalWeight += signal.weight;
    }

    if (totalWeight == 0.0) return 0.0;

    return (weightedTotal / totalWeight).clamp(0.0, 1.0).toDouble();
  }

  bool shouldWarn(DateTime now) {
    final signals = _enabledSignals(now);
    if (signals.length < 2) {
      _aboveThresholdSince = null;
      return false;
    }

    final currentScore = _scoreFromSignals(signals);
    final threshold = _threshold;

    final agreeingSignals =
        signals.where((signal) => signal.value >= 0.6).length;

    if (currentScore < threshold || agreeingSignals < 2) {
      _aboveThresholdSince = null;
      return false;
    }

    _aboveThresholdSince ??= now;

    final startedAt = _videoStartedAt;
    if (startedAt == null || now.difference(startedAt) < _minimumVideoAge) {
      return false;
    }

    if (_config.useTouch) {
      final lastTouch = _lastTouchAt ?? startedAt;
      final wait = Duration(minutes: _safeWaitMinutes);

      if (now.difference(lastTouch) < wait) {
        _aboveThresholdSince = null;
        return false;
      }
    }

    return now.difference(_aboveThresholdSince!) >= _requiredStableTime;
  }

  bool looksAwake(DateTime now) {
    _ensureStarted(now);

    if (_config.useTouch) {
      final lastTouch = _lastTouchAt ?? _videoStartedAt!;
      if (now.difference(lastTouch) <= const Duration(seconds: 60)) {
        return true;
      }
    }

    return score(now) < 0.3;
  }

  void reset() {
    _videoStartedAt = null;
    _lastTouchAt = null;
    _motionStillSince = null;
    _aboveThresholdSince = null;
    _motionStill = false;
    _cameraSamples.clear();
    _micSamples.clear();
  }

  int get _safeWaitMinutes => math.max(0, _config.waitMinutes);

  double get _threshold {
    switch (_config.sensitivity) {
      case 0:
        return 0.85;
      case 2:
        return 0.65;
      default:
        return 0.75;
    }
  }

  void _ensureStarted(DateTime now) {
    _videoStartedAt ??= now;

    if (_config.useTouch) {
      _lastTouchAt ??= _videoStartedAt;
    }
  }

  List<_WeightedSignal> _enabledSignals(DateTime now) {
    final signals = <_WeightedSignal>[];

    if (_config.useTouch) {
      final lastTouch = _lastTouchAt ?? _videoStartedAt ?? now;
      final waitSeconds = Duration(minutes: _safeWaitMinutes).inSeconds;

      final idleSeconds = math.max(
        0,
        now.difference(lastTouch).inSeconds,
      );

      final touchEvidence = waitSeconds <= 0
          ? 1.0
          : (idleSeconds / waitSeconds).clamp(0.0, 1.0).toDouble();

      signals.add(_WeightedSignal(touchEvidence, 0.35));
    }

    if (_config.useMotion) {
      double motionEvidence = 0.0;

      if (_motionStill && _motionStillSince != null) {
        final stillSeconds =
            math.max(0, now.difference(_motionStillSince!).inSeconds);

        motionEvidence = (stillSeconds /
                _motionFullEvidenceTime.inSeconds)
            .clamp(0.0, 1.0)
            .toDouble();
      }

      signals.add(_WeightedSignal(motionEvidence, 0.25));
    }

    if (_config.useCamera) {
      _removeOldCameraSamples(now);

      double eyesEvidence = 0.0;

      if (_cameraSamples.isNotEmpty) {
        final total = _cameraSamples.fold<double>(
          0.0,
          (sum, sample) => sum + sample.value,
        );

        eyesEvidence = total / _cameraSamples.length;
      }

      signals.add(_WeightedSignal(eyesEvidence, 0.25));
    }

    if (_config.useMic) {
      signals.add(_WeightedSignal(_micEvidence(now), 0.15));
    }

    return signals;
  }

  double _scoreFromSignals(List<_WeightedSignal> signals) {
    if (signals.isEmpty) return 0.0;

    double weightedTotal = 0.0;
    double totalWeight = 0.0;

    for (final signal in signals) {
      weightedTotal += signal.value * signal.weight;
      totalWeight += signal.weight;
    }

    if (totalWeight == 0.0) return 0.0;

    return (weightedTotal / totalWeight).clamp(0.0, 1.0).toDouble();
  }

  void _removeOldCameraSamples(DateTime now) {
    _cameraSamples.removeWhere(
      (sample) => now.difference(sample.time) > _cameraWindow,
    );
  }

  void _removeOldMicSamples(DateTime now) {
    _micSamples.removeWhere(
      (sample) => now.difference(sample.time) > _micWindow,
    );
  }

  double _micEvidence(DateTime now) {
    _removeOldMicSamples(now);

    if (_micSamples.length < 5) return 0.0;

    final sortedLevels = _micSamples.map((sample) => sample.db).toList()
      ..sort();

    // Use a quiet rolling floor instead of treating raw loudness as sleep.
    final floorIndex = ((sortedLevels.length - 1) * 0.2).round();
    final quietFloor = sortedLevels[floorIndex];

    final quietSamples = <_MicSample>[];

    for (final sample in _micSamples) {
      if (sample.db <= quietFloor + 12.0) {
        quietSamples.add(sample);
      }
    }

    if (quietSamples.length < 5) return 0.0;

    final filtered = <_MicSample>[];

    for (final sample in quietSamples) {
      if (filtered.isEmpty) {
        filtered.add(sample);
        continue;
      }

      final previous = filtered.last;

      // Large jumps usually come from changes in video sound.
      if ((sample.db - previous.db).abs() >= 12.0) {
        continue;
      }

      filtered.add(sample);
    }

    if (filtered.length < 5) return 0.0;

    final levels = filtered.map((sample) => sample.db).toList();
    final levelRange = levels.reduce(math.max) - levels.reduce(math.min);

    // Constant silence is not enough evidence of breathing.
    if (levelRange < 1.0 || levelRange > 12.0) return 0.0;

    final turningPoints = <DateTime>[];
    int previousDirection = 0;

    for (int i = 1; i < filtered.length; i++) {
      final difference = filtered[i].db - filtered[i - 1].db;

      if (difference.abs() < 0.8) continue;

      final direction = difference > 0 ? 1 : -1;

      if (previousDirection != 0 && direction != previousDirection) {
        turningPoints.add(filtered[i - 1].time);
      }

      previousDirection = direction;
    }

    if (turningPoints.length < 3) return 0.0;

    final intervals = <double>[];

    for (int i = 1; i < turningPoints.length; i++) {
      intervals.add(
        turningPoints[i].difference(turningPoints[i - 1]).inMilliseconds /
            1000.0,
      );
    }

    if (intervals.length < 2) return 0.0;

    final validIntervals =
        intervals.where((seconds) => seconds >= 1.0 && seconds <= 10.0);

    final validList = validIntervals.toList();
    if (validList.length < 2) return 0.0;

    final averageInterval =
        validList.reduce((a, b) => a + b) / validList.length;

    if (averageInterval <= 0) return 0.0;

    final variance = validList
            .map((value) => math.pow(value - averageInterval, 2))
            .reduce((a, b) => a + b) /
        validList.length;

    final deviation = math.sqrt(variance);
    final regularity =
        (1.0 - deviation / averageInterval).clamp(0.0, 1.0).toDouble();

    final quietness =
        (1.0 - (quietFloor / 90.0)).clamp(0.0, 1.0).toDouble();

    final patternStrength =
        (turningPoints.length / 6.0).clamp(0.0, 1.0).toDouble();

    // The microphone signal is intentionally weak because it hears the speaker.
    return (regularity * quietness * patternStrength * 0.7)
        .clamp(0.0, 0.7)
        .toDouble();
  }
}

class _WeightedSignal {
  const _WeightedSignal(this.value, this.weight);

  final double value;
  final double weight;
}

class _TimedValue {
  const _TimedValue(this.time, this.value);

  final DateTime time;
  final double value;
}

class _MicSample {
  const _MicSample(this.time, this.db);

  final DateTime time;
  final double db;
}
