import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/video_debanding/video_debanding_settings.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('VideoDebandingSettings filter', () {
    test('default (45, balanced)', () {
      expect(
        const VideoDebandingSettings().mpvFilter,
        'deband=range=19:threshold=0.028:iterations=2:blur=no',
      );
    });

    test('strongest setting with detail quality', () {
      const s = VideoDebandingSettings(
        strength: 100,
        quality: VideoDebandingQuality.detail,
      );
      expect(
        s.mpvFilter,
        'deband=range=32:threshold=0.050:iterations=4:blur=no',
      );
    });

    test('weakest setting with performance quality', () {
      const s = VideoDebandingSettings(
        strength: 0,
        quality: VideoDebandingQuality.performance,
      );
      expect(
        s.mpvFilter,
        'deband=range=8:threshold=0.010:iterations=1:blur=no',
      );
    });

    test('strength outside 0 - 100 is clamped', () {
      expect(
        const VideoDebandingSettings(strength: 500).mpvFilter,
        const VideoDebandingSettings(strength: 100).mpvFilter,
      );
      expect(
        const VideoDebandingSettings(strength: -5).mpvFilter,
        const VideoDebandingSettings(strength: 0).mpvFilter,
      );
    });

    test('copyWith changes only what is given', () {
      const s = VideoDebandingSettings(
        enabled: true,
        strength: 70,
        quality: VideoDebandingQuality.detail,
      );
      final c = s.copyWith(strength: 20);
      expect(c.enabled, isTrue);
      expect(c.strength, 20.0);
      expect(c.quality, VideoDebandingQuality.detail);
    });
  });

  group('VideoDebandingSettings saving', () {
    test('nothing saved gives the defaults (off)', () async {
      final s = await VideoDebandingSettings.load();
      expect(s.enabled, isFalse);
      expect(s.strength, 45.0);
      expect(s.quality, VideoDebandingQuality.balanced);
    });

    test('save then load returns the same settings', () async {
      await const VideoDebandingSettings(
        enabled: true,
        strength: 80,
        quality: VideoDebandingQuality.detail,
      ).save();
      final s = await VideoDebandingSettings.load();
      expect(s.enabled, isTrue);
      expect(s.strength, 80.0);
      expect(s.quality, VideoDebandingQuality.detail);
    });

    test('unknown quality and huge strength are repaired', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'zeb_video_debanding_v1':
            '{"enabled":true,"strength":999,"quality":"ultra"}',
      });
      final s = await VideoDebandingSettings.load();
      expect(s.enabled, isTrue);
      expect(s.strength, 100.0);
      expect(s.quality, VideoDebandingQuality.balanced);
    });

    test('damaged stored data falls back to the defaults', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'zeb_video_debanding_v1': 'not json',
      });
      expect((await VideoDebandingSettings.load()).enabled, isFalse);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'zeb_video_debanding_v1': '[1,2]',
      });
      expect((await VideoDebandingSettings.load()).strength, 45.0);
    });
  });
}
