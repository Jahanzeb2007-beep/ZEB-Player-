import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/power/power_tuner.dart';

void main() {
  test('unknown device behaves like a normal phone', () {
    final t = PlaybackTuning.from(DeviceState.fromMap(null));
    expect(t.demuxerMaxMb, 64);
    expect(t.preferLightEngine, isFalse);
    expect(t.fastDecode, isFalse);
  });

  test('1.5 GB phone gets small buffers and hardware-first order', () {
    final t = PlaybackTuning.from(const DeviceState(totalRamMb: 1536));
    expect(t.demuxerMaxMb, 24);
    expect(t.readaheadSecs, 10);
    expect(t.decoderThreads, 2);
    expect(t.preferLightEngine, isTrue);
  });

  test('high-RAM phone gets large buffers', () {
    final t = PlaybackTuning.from(const DeviceState(totalRamMb: 8192));
    expect(t.demuxerMaxMb, 128);
    expect(t.vlcCachingMs, 2000);
    expect(t.preferLightEngine, isFalse);
  });

  test(
    'battery saver halves buffers; charging at low battery does not count',
    () {
      final saver = PlaybackTuning.from(
        const DeviceState(totalRamMb: 4096, powerSave: true),
      );
      expect(saver.demuxerMaxMb, 32);
      expect(saver.preferLightEngine, isTrue);
      final charging = PlaybackTuning.from(
        const DeviceState(totalRamMb: 4096, batteryPct: 10, charging: true),
      );
      expect(charging.demuxerMaxMb, 64);
    },
  );

  test('severe heat turns on fast decode', () {
    expect(
      PlaybackTuning.from(
        const DeviceState(totalRamMb: 4096, thermal: 3),
      ).fastDecode,
      isTrue,
    );
    expect(
      PlaybackTuning.from(
        const DeviceState(totalRamMb: 4096, thermal: 1),
      ).fastDecode,
      isFalse,
    );
  });

  test('memory pressure forces the smallest buffers', () {
    final t = PlaybackTuning.from(
      const DeviceState(totalRamMb: 8192, lowMemory: true),
    );
    expect(t.demuxerMaxMb, 16);
    expect(t.readaheadSecs, 8);
    expect(t.vlcCachingMs, 800);
  });

  test('thermal and battery pressure lower frame pacing target', () {
    expect(
      PlaybackTuning.from(
        const DeviceState(totalRamMb: 4096, thermal: 3),
      ).framePacingFps,
      30,
    );
    expect(
      PlaybackTuning.from(
        const DeviceState(totalRamMb: 4096, powerSave: true),
      ).framePacingFps,
      30,
    );
    expect(
      PlaybackTuning.from(const DeviceState(totalRamMb: 4096)).framePacingFps,
      60,
    );
  });

  test('malformed native data never throws', () {
    final d = DeviceState.fromMap({
      'batteryPct': 500,
      'thermal': 'x',
      'totalRamMb': null,
    });
    expect(d.batteryPct, 100);
    expect(d.thermal, 0);
  });
}
