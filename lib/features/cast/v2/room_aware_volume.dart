import 'dart:math';

abstract class NoiseLevelSource {
  Stream<double> get levels;
}

abstract class TvVolumeOutput {
  Future<void> setVolume(double volume);
}

class RoomAwareVolumeConfig {
  const RoomAwareVolumeConfig(
      {this.min = .1,
      this.max = .8,
      this.nightCap = .4,
      this.targetDb = 48,
      this.hysteresisDb = 3,
      this.ramp = .04});
  final double min, max, nightCap, targetDb, hysteresisDb, ramp;
}

class RoomAwareVolume {
  RoomAwareVolume(this.output, {this.config = const RoomAwareVolumeConfig()});
  final TvVolumeOutput output;
  final RoomAwareVolumeConfig config;
  double _volume = .4;
  DateTime? _manualUntil;
  bool enabled = false, nightMode = false;
  double get volume => _volume;
  void userChangedVolume(double v) {
    _volume = v.clamp(config.min, config.max);
    _manualUntil = DateTime.now().add(const Duration(minutes: 2));
  }

  Future<void> onNoise(double db) async {
    if (!enabled || (_manualUntil?.isAfter(DateTime.now()) ?? false)) return;
    final cap = nightMode ? min(config.max, config.nightCap) : config.max,
        delta = db - config.targetDb;
    if (delta.abs() < config.hysteresisDb) return;
    final target = (config.min + (delta / 35).clamp(0, 1) * (cap - config.min))
        .clamp(config.min, cap);
    final next = target > _volume
        ? min(target, _volume + config.ramp)
        : max(target, _volume - config.ramp);
    if ((next - _volume).abs() > .001) {
      _volume = next;
      await output.setVolume(next);
    }
  }
}
