import 'package:flutter/services.dart';

/// Raw device state as reported by the native `zeb/system` -> `deviceState` call.
/// Every field has a safe default, so an older native build (or a failed call)
/// simply behaves like a normal mid-range phone.
class DeviceState {
  const DeviceState({
    this.totalRamMb,
    this.availRamMb,
    this.lowMemory = false,
    this.lowRamDevice = false,
    this.batteryPct = 100,
    this.charging = false,
    this.powerSave = false,
    this.thermal = 0,
  });

  final int? totalRamMb;
  final int? availRamMb;
  final bool lowMemory;
  final bool lowRamDevice;
  final int batteryPct;
  final bool charging;
  final bool powerSave;

  /// Android PowerManager thermal status: 0 none, 1 light, 2 moderate,
  /// 3 severe, 4 critical, 5 emergency (API 29+; 0 on older phones).
  final int thermal;

  factory DeviceState.fromMap(Map? m) {
    if (m == null) return const DeviceState();
    int? i(String k) {
      final v = m[k];
      return v is num ? v.toInt() : null;
    }
    return DeviceState(
      totalRamMb: i('totalRamMb'),
      availRamMb: i('availRamMb'),
      lowMemory: m['lowMemory'] == true,
      lowRamDevice: m['lowRamDevice'] == true,
      batteryPct: (i('batteryPct') ?? 100).clamp(0, 100),
      charging: m['charging'] == true,
      powerSave: m['powerSave'] == true,
      thermal: i('thermal') ?? 0,
    );
  }
}

/// The knobs the engines actually use. Computed by [PlaybackTuning.from], which is a
/// pure function (no platform calls) so it can be unit-tested.
class PlaybackTuning {
  const PlaybackTuning({
    required this.demuxerMaxMb,
    required this.readaheadSecs,
    required this.audioBufferSecs,
    required this.vlcCachingMs,
    required this.decoderThreads,
    required this.fastDecode,
    required this.preferLightEngine,
  });

  /// mpv `demuxer-max-bytes` (MiB) and `demuxer-readahead-secs`.
  final int demuxerMaxMb;
  final int readaheadSecs;

  /// mpv `audio-buffer` (seconds). Kept generous on purpose: a bigger audio buffer
  /// hides the small timestamp gaps of old cinema-print files (audio cutting out).
  final double audioBufferSecs;

  /// libVLC `file-caching` (ms).
  final int vlcCachingMs;

  /// Software decoder threads; 0 = let the decoder choose.
  final int decoderThreads;

  /// Cheaper decoding (skips the H.264 loop filter): used when the phone is hot
  /// or both weak and on battery saver.
  final bool fastDecode;

  /// Put the hardware-decoding engine (Media3) first when the file allows it.
  final bool preferLightEngine;

  static const normal = PlaybackTuning(
    demuxerMaxMb: 64, readaheadSecs: 20, audioBufferSecs: 0.5,
    vlcCachingMs: 1500, decoderThreads: 0, fastDecode: false, preferLightEngine: false,
  );

  factory PlaybackTuning.from(DeviceState d) {
    final ram = d.totalRamMb;
    final lowTier = d.lowRamDevice || (ram != null && ram <= 2048);
    final highTier = !lowTier && ram != null && ram >= 6144;
    final lowBattery = d.batteryPct <= 15 && !d.charging;
    final hot = d.thermal >= 2;
    final veryHot = d.thermal >= 3;
    final constrained = d.powerSave || lowBattery || hot;
    final tightMemory = d.lowMemory || (d.availRamMb != null && d.availRamMb! < 300);

    var maxMb = lowTier ? 24 : highTier ? 128 : 64;
    var ahead = lowTier ? 10 : highTier ? 30 : 20;
    if (constrained) { maxMb = (maxMb / 2).round(); ahead = (ahead * 0.6).round(); }
    if (tightMemory) { maxMb = 16; ahead = 8; }
    maxMb = maxMb.clamp(16, 128);
    ahead = ahead.clamp(8, 30);

    return PlaybackTuning(
      demuxerMaxMb: maxMb,
      readaheadSecs: ahead,
      audioBufferSecs: 0.5,
      vlcCachingMs: tightMemory ? 800 : lowTier ? 1000 : highTier ? 2000 : 1500,
      decoderThreads: (lowTier || constrained) ? 2 : 0,
      fastDecode: veryHot || (constrained && lowTier),
      preferLightEngine: lowTier || constrained || tightMemory,
    );
  }
}

/// Reads the device state (cached for [_ttl]) and turns it into [PlaybackTuning].
/// Never throws: any failure gives [PlaybackTuning.normal].
class PowerTuner {
  PowerTuner._();
  static const _ch = MethodChannel('zeb/system');
  static const _ttl = Duration(seconds: 20);

  static PlaybackTuning last = PlaybackTuning.normal;
  static DeviceState lastState = const DeviceState();
  static DateTime? _at;

  static Future<PlaybackTuning> refresh({bool force = false}) async {
    final now = DateTime.now();
    if (!force && _at != null && now.difference(_at!) < _ttl) return last;
    try {
      final m = await _ch.invokeMethod<Map>('deviceState');
      lastState = DeviceState.fromMap(m);
      last = PlaybackTuning.from(lastState);
    } catch (_) {
      // Old native build or a platform hiccup: keep the previous values.
    }
    _at = now;
    return last;
  }
}
