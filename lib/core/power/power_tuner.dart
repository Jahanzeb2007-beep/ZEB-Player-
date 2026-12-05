import 'package:flutter/services.dart';
import '../adaptive/zeb_adaptive.dart';
import '../stability/playback_tuning_constants.dart';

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

  factory DeviceState.fromMap(Map<dynamic, dynamic>? m) {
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
      batteryPct: (i('batteryPct') ?? 100).clamp(0, 100).toInt(),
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
    required this.framePacingFps,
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

  /// Conservative frame pacing target under heat or severe power pressure.
  final int framePacingFps;

  static const normal = PlaybackTuning(
    demuxerMaxMb: PlaybackTuningConstants.normalDemuxMb,
    readaheadSecs: PlaybackTuningConstants.normalReadaheadSeconds,
    audioBufferSecs: PlaybackTuningConstants.normalAudioBufferSeconds,
    vlcCachingMs: PlaybackTuningConstants.normalVlcCachingMs,
    decoderThreads: 0,
    fastDecode: false,
    preferLightEngine: false,
    framePacingFps: 60,
  );

  /// ZEB Adaptive overlay: for every knob takes the MORE CAREFUL of the existing rules and the adaptive
  /// system (which also knows the CPU, the chip, the Android version and the real frame timings).
  /// It can only lower buffers / turn on light modes, never raise anything above the existing rules,
  /// so the proven behaviour stays the ceiling.
  static PlaybackTuning mergeAdaptive(PlaybackTuning base, AdaptiveDecision a) {
    int lower(int x, int y) => x < y ? x : y;
    int lowerThreads(int x, int y) {
      if (x == 0) return y; // 0 = decoder chooses
      if (y == 0) return x;
      return lower(x, y);
    }

    return PlaybackTuning(
      demuxerMaxMb: lower(base.demuxerMaxMb, a.demuxMb)
          .clamp(
            PlaybackTuningConstants.minDemuxMb,
            PlaybackTuningConstants.maxDemuxMb,
          )
          .toInt(),
      readaheadSecs: lower(base.readaheadSecs, a.readaheadS)
          .clamp(
            PlaybackTuningConstants.pressureReadaheadSeconds,
            PlaybackTuningConstants.highRamReadaheadSeconds,
          )
          .toInt(),
      audioBufferSecs: base.audioBufferSecs,
      vlcCachingMs: lower(base.vlcCachingMs, a.vlcCachingMs),
      decoderThreads: lowerThreads(base.decoderThreads, a.decodeThreads),
      fastDecode: base.fastDecode || a.fastDecode,
      preferLightEngine: base.preferLightEngine || a.preferLightEngine,
      framePacingFps: lower(base.framePacingFps, a.framePacingFps),
    );
  }

  factory PlaybackTuning.from(DeviceState d, {bool memoryPressure = false}) {
    final ram = d.totalRamMb;
    final lowTier =
        d.lowRamDevice ||
        (ram != null && ram <= PlaybackTuningConstants.lowRamDeviceMb);
    final highTier =
        !lowTier &&
        ram != null &&
        ram >= PlaybackTuningConstants.highRamDeviceMb;
    final lowBattery =
        d.batteryPct <= PlaybackTuningConstants.lowBatteryPercent &&
        !d.charging;
    final hot = d.thermal >= PlaybackTuningConstants.moderateThermalStatus;
    final veryHot = d.thermal >= PlaybackTuningConstants.severeThermalStatus;
    final constrained = d.powerSave || lowBattery || hot;
    final tightMemory =
        d.lowMemory ||
        (d.availRamMb != null &&
            d.availRamMb! < PlaybackTuningConstants.tightAvailableRamMb);

    var maxMb = lowTier
        ? PlaybackTuningConstants.lowRamDemuxMb
        : highTier
        ? PlaybackTuningConstants.highRamDemuxMb
        : PlaybackTuningConstants.normalDemuxMb;
    var ahead = lowTier
        ? PlaybackTuningConstants.lowRamReadaheadSeconds
        : highTier
        ? PlaybackTuningConstants.highRamReadaheadSeconds
        : PlaybackTuningConstants.normalReadaheadSeconds;
    if (constrained) {
      maxMb = (maxMb * PlaybackTuningConstants.constrainedBufferMultiplier)
          .round();
      ahead = (ahead * PlaybackTuningConstants.constrainedReadaheadMultiplier)
          .round();
    }
    if (memoryPressure || tightMemory) {
      maxMb = PlaybackTuningConstants.pressureDemuxMb;
      ahead = PlaybackTuningConstants.pressureReadaheadSeconds;
    }
    maxMb = maxMb
        .clamp(
          PlaybackTuningConstants.minDemuxMb,
          PlaybackTuningConstants.maxDemuxMb,
        )
        .toInt();
    ahead = ahead
        .clamp(
          PlaybackTuningConstants.pressureReadaheadSeconds,
          PlaybackTuningConstants.highRamReadaheadSeconds,
        )
        .toInt();

    return PlaybackTuning(
      demuxerMaxMb: maxMb,
      readaheadSecs: ahead,
      audioBufferSecs: PlaybackTuningConstants.normalAudioBufferSeconds,
      vlcCachingMs: (memoryPressure || tightMemory)
          ? PlaybackTuningConstants.pressureVlcCachingMs
          : lowTier
          ? PlaybackTuningConstants.lowRamVlcCachingMs
          : highTier
          ? PlaybackTuningConstants.highRamVlcCachingMs
          : PlaybackTuningConstants.normalVlcCachingMs,
      decoderThreads: (lowTier || constrained)
          ? PlaybackTuningConstants.constrainedDecoderThreads
          : 0,
      fastDecode: veryHot || (constrained && lowTier),
      preferLightEngine:
          lowTier || constrained || tightMemory || memoryPressure,
      framePacingFps:
          veryHot ||
              d.powerSave ||
              lowBattery ||
              lowTier ||
              tightMemory ||
              memoryPressure
          ? 30
          : 60,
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
  static bool _memoryPressure = false;

  static bool _hooked = false;

  static PlaybackTuning _withAdaptive(PlaybackTuning t) => ZebAdaptive.isLive
      ? PlaybackTuning.mergeAdaptive(t, ZebAdaptive.decision)
      : t;

  /// When the adaptive system changes its mind (hot phone, stuttering, Android update ...) the tuning follows at once.
  static void _hook() {
    if (_hooked) return;
    _hooked = true;
    ZebAdaptive.listenable.addListener(() {
      last = _withAdaptive(
        PlaybackTuning.from(lastState, memoryPressure: _memoryPressure),
      );
    });
  }

  static void reportMemoryPressure() {
    _memoryPressure = true;
    last = _withAdaptive(
      PlaybackTuning.from(lastState, memoryPressure: _memoryPressure),
    );
    _at = DateTime.now();
  }

  static void clearMemoryPressureForTesting() {
    _memoryPressure = false;
  }

  static Future<PlaybackTuning> refresh({bool force = false}) async {
    final now = DateTime.now();
    _hook();
    if (!force && _at != null && now.difference(_at!) < _ttl) return last;
    try {
      final m = await _ch.invokeMethod<Map<dynamic, dynamic>>('deviceState');
      lastState = DeviceState.fromMap(m);
      if (_memoryPressure &&
          !lastState.lowMemory &&
          (lastState.availRamMb ?? 0) >
              PlaybackTuningConstants.tightAvailableRamMb * 2) {
        _memoryPressure = false;
      }
      last = _withAdaptive(
        PlaybackTuning.from(lastState, memoryPressure: _memoryPressure),
      );
    } on Object catch (_) {
      // Old native build or a platform hiccup: keep the previous values.
    }
    _at = now;
    return last;
  }
}
