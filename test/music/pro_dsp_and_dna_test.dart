import 'package:zeb_player/engines/audio_fx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';
import 'package:zeb_player/features/music/domain/services/queue_manager.dart';

void main() {
  test('10-Band ISO EQ builds accurate ffmpeg equalizer chains', () {
    const AudioFx fx = AudioFx(
      use10Band: true,
      bands10: <double>[4.0, 0, -2.5, 0, 0, 1.5, 0, 0, 3.0, 2.0],
      crossfeed: 60,
      warmth: 40,
      reverb: 55,
      pitchSemitones: -2.0,
    );

    expect(fx.active, isTrue);
    final String chain = fx.filter;
    expect(chain, contains('equalizer=f=31'));
    expect(chain, contains('equalizer=f=125'));
    expect(chain, contains('equalizer=f=8000'));
    expect(chain, contains('crossfeed=strength=0.60'));
    expect(chain, contains('asoftclip=type=tanh'));
    expect(chain, contains('aecho='));
    expect(chain, contains('asetrate=44100*'));
  });

  test('A/B Blind bypassAll cleanly disables all DSP filters', () {
    const AudioFx fx = AudioFx(
      use10Band: true,
      bands10: <double>[6, 4, 2, 0, 0, 0, 0, 2, 4, 6],
      bass: 80,
      reverb: 70,
      vocalMode: VocalDspMode.karaokeInstrumental,
      bypassAll: true,
    );

    expect(fx.active, isFalse);
    expect(fx.filter, isEmpty);
  });

  test('Vocal & Karaoke modes output expected libmpv filter chains', () {
    const AudioFx karaoke = AudioFx(
      vocalMode: VocalDspMode.karaokeInstrumental,
    );
    const AudioFx vocals = AudioFx(vocalMode: VocalDspMode.isolateVocals);
    expect(karaoke.filter, contains('stereotools=mlev=0.05'));
    expect(vocals.filter, contains('bandpass=f=1100'));
  });

  test(
    'Smooth DJ Flow orders tracks cleanly with current track pinned first',
    () {
      final MultiQueueManager mgr = MultiQueueManager();
      mgr.createOrReplaceQueue(
        id: 'dj',
        name: 'DJ Flow',
        mediaKeys: <String>['curr', 'chill', 'peak', 'mid', 'club'],
        startIndex: 0,
      );

      final Map<String, AudioDnaProfile> dna = <String, AudioDnaProfile>{
        'curr': const AudioDnaProfile(
          mediaKey: 'curr',
          estimatedBpm: 100,
          dynamicRangeDb: 9.0,
          energyPercent: 50,
          bassWeightPercent: 50,
          brightnessPercent: 50,
          moodLabel: 'Balanced',
        ),
        'chill': const AudioDnaProfile(
          mediaKey: 'chill',
          estimatedBpm: 76,
          dynamicRangeDb: 13.5,
          energyPercent: 25,
          bassWeightPercent: 30,
          brightnessPercent: 40,
          moodLabel: 'Chill Late-Night',
        ),
        'mid': const AudioDnaProfile(
          mediaKey: 'mid',
          estimatedBpm: 112,
          dynamicRangeDb: 8.5,
          energyPercent: 60,
          bassWeightPercent: 55,
          brightnessPercent: 50,
          moodLabel: 'Balanced Flow',
        ),
        'peak': const AudioDnaProfile(
          mediaKey: 'peak',
          estimatedBpm: 128,
          dynamicRangeDb: 6.5,
          energyPercent: 85,
          bassWeightPercent: 75,
          brightnessPercent: 65,
          moodLabel: 'High-Energy Club',
        ),
        'club': const AudioDnaProfile(
          mediaKey: 'club',
          estimatedBpm: 140,
          dynamicRangeDb: 5.5,
          energyPercent: 95,
          bassWeightPercent: 80,
          brightnessPercent: 70,
          moodLabel: 'High-Energy Club',
        ),
      };

      mgr.sortBySmoothFlow(queueId: 'dj', dnaMap: dna);
      final List<String> result = mgr.activeQueue.mediaKeys;
      expect(result.first, 'curr');
      expect(result.length, 5);
      expect(result[1], 'chill'); // Warmup starts lowest BPM/energy
    },
  );

  test(
    'DeviceEqProfile & AudioDnaProfile JSON roundtrip preserves Pro DSP fields',
    () {
      const DeviceEqProfile p = DeviceEqProfile(
        deviceKey: 'bt_aa_bb',
        deviceLabel: 'Studio Headphones',
        routeType: OutputRouteType.bluetooth,
        use10Band: true,
        bands10: <double>[1, 2, 3, 4, 5, -1, -2, 0, 2, 3],
        crossfeed: 45,
        warmth: 30,
        reverb: 25,
        pitchSemitones: -1.5,
        vocalMode: VocalDspMode.isolateVocals,
      );
      final DeviceEqProfile restored = DeviceEqProfile.fromJson(p.toJson());
      expect(restored.use10Band, isTrue);
      expect(restored.bands10, p.bands10);
      expect(restored.crossfeed, 45);
      expect(restored.warmth, 30);
      expect(restored.reverb, 25);
      expect(restored.pitchSemitones, -1.5);
      expect(restored.vocalMode, VocalDspMode.isolateVocals);

      const AudioDnaProfile dna = AudioDnaProfile(
        mediaKey: 'k1',
        estimatedBpm: 124,
        dynamicRangeDb: 11.4,
        energyPercent: 74,
        bassWeightPercent: 68,
        brightnessPercent: 52,
        moodLabel: 'Deep Bass Groove',
      );
      final AudioDnaProfile dnaRestored = AudioDnaProfile.fromJson(
        dna.toJson(),
      );
      expect(dnaRestored.estimatedBpm, 124);
      expect(dnaRestored.dynamicRangeDb, 11.4);
      expect(dnaRestored.moodLabel, 'Deep Bass Groove');
    },
  );

  test('HyperCoreConfig & HardwareTierProfile roundtrip cleanly', () {
    const HyperCoreConfig cfg = HyperCoreConfig(
      fletcherMunsonContour: 70,
      subHarmonicBass: 55,
      vocalPocketClarity: 40,
      softKneeLimiter: true,
      adaptiveZeroJankUi: true,
    );
    final HyperCoreConfig restored = HyperCoreConfig.fromJson(cfg.toJson());
    expect(restored.fletcherMunsonContour, 70);
    expect(restored.subHarmonicBass, 55);
    expect(restored.vocalPocketClarity, 40);

    final HardwareTierProfile nano =
        HardwareTierProfile.fromMap(<String, dynamic>{
          'tierId': 'nanoButter',
          'tierLabel': 'Nano-Butter',
          'totalRamMb': 1536,
          'isLowRamDevice': true,
          'cpuCores': 4,
          'sdkInt': 24,
          'abi': 'armeabi-v7a',
          'nativeLibraryLoaded': true,
          'nativeSampleRateHz': 44100,
          'nativeBurstFrames': 512,
          'artCacheMb': 6,
          'artMaxEntries': 90,
          'waveformBars': 48,
          'enableBackdropBlur': false,
        });
    expect(nano.tierId, 'nanoButter');
    expect(nano.waveformBars, 48);
    expect(nano.enableBackdropBlur, isFalse);
  });
}
