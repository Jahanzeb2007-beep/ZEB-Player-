import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/adaptive/zeb_adaptive.dart';
import 'package:zeb_player/core/power/power_tuner.dart';

void main() {
  const normal = PlaybackTuning.normal;

  test('adaptive decision has safe defaults for missing values', () {
    const d = AdaptiveDecision(<String, dynamic>{});
    expect(d.tier, 1);
    expect(d.targetFps, 60);
    expect(d.fastDecode, false);
    expect(d.demuxMb, 64);
    expect(AdaptiveDecision.safe.tier, 1);
    expect(AdaptiveDecision.safe.effects, 0);
  });

  test(
    'adaptive system is not live in tests, so existing behaviour is unchanged',
    () {
      expect(ZebAdaptive.isLive, false);
    },
  );

  test('merge only lowers: a flagship decision changes nothing', () {
    const flagship = AdaptiveDecision(<String, dynamic>{
      'demux_mb': 128,
      'readahead_s': 30,
      'vlc_caching_ms': 2000,
      'decode_threads': 0,
      'fast_decode': false,
      'prefer_light_engine': false,
      'frame_pacing_fps': 60,
    });
    final m = PlaybackTuning.mergeAdaptive(normal, flagship);
    expect(m.demuxerMaxMb, normal.demuxerMaxMb);
    expect(m.readaheadSecs, normal.readaheadSecs);
    expect(m.vlcCachingMs, normal.vlcCachingMs);
    expect(m.decoderThreads, normal.decoderThreads);
    expect(m.fastDecode, false);
    expect(m.preferLightEngine, false);
    expect(m.framePacingFps, 60);
  });

  test('merge takes the more careful value for a weak phone', () {
    const weak = AdaptiveDecision(<String, dynamic>{
      'demux_mb': 16,
      'readahead_s': 8,
      'vlc_caching_ms': 800,
      'decode_threads': 1,
      'fast_decode': true,
      'prefer_light_engine': true,
      'frame_pacing_fps': 30,
    });
    final m = PlaybackTuning.mergeAdaptive(normal, weak);
    expect(m.demuxerMaxMb, 16);
    expect(m.readaheadSecs, 8);
    expect(m.vlcCachingMs, 800);
    expect(m.decoderThreads, 1);
    expect(m.fastDecode, true);
    expect(m.preferLightEngine, true);
    expect(m.framePacingFps, 30);
    expect(m.audioBufferSecs, normal.audioBufferSecs);
  });

  test('0 threads means decoder chooses and never wins over a real limit', () {
    const a = AdaptiveDecision(<String, dynamic>{'decode_threads': 3});
    final m = PlaybackTuning.mergeAdaptive(normal, a);
    expect(m.decoderThreads, 3);
    final constrained = PlaybackTuning.from(const DeviceState(powerSave: true));
    final m2 = PlaybackTuning.mergeAdaptive(
      constrained,
      const AdaptiveDecision(<String, dynamic>{'decode_threads': 0}),
    );
    expect(m2.decoderThreads, constrained.decoderThreads);
  });
}
