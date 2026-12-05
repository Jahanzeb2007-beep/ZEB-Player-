import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/video_sharpen/smart_sharpen_settings.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('SmartSharpenSettings filter', () {
    test('default (0.65, balanced) sharpens luma only', () {
      expect(
        const SmartSharpenSettings().mpvFilter,
        'lavfi=[unsharp=lx=5:ly=5:la=0.65:cx=5:cy=5:ca=0]',
      );
    });

    test('kernel size follows the quality', () {
      expect(
        const SmartSharpenSettings(
          quality: SmartSharpenQuality.performance,
        ).kernelSize,
        3,
      );
      expect(
        const SmartSharpenSettings(
          quality: SmartSharpenQuality.balanced,
        ).kernelSize,
        5,
      );
      expect(
        const SmartSharpenSettings(
          quality: SmartSharpenQuality.detail,
        ).kernelSize,
        7,
      );
    });

    test('amount is kept between 0 and 1.5', () {
      expect(
        const SmartSharpenSettings(amount: 3.0).mpvFilter,
        contains('la=1.50'),
      );
      expect(
        const SmartSharpenSettings(amount: -1.0).mpvFilter,
        contains('la=0.00'),
      );
    });

    test('chroma is never sharpened (no coloured halos)', () {
      expect(
        const SmartSharpenSettings(amount: 1.0).mpvFilter,
        endsWith('ca=0]'),
      );
    });

    test('copyWith changes only what is given', () {
      const s = SmartSharpenSettings(
        enabled: true,
        amount: 0.9,
        quality: SmartSharpenQuality.detail,
      );
      final c = s.copyWith(amount: 0.3);
      expect(c.enabled, isTrue);
      expect(c.amount, 0.3);
      expect(c.quality, SmartSharpenQuality.detail);
    });
  });

  group('SmartSharpenSettings saving', () {
    test('nothing saved gives the defaults (off)', () async {
      final s = await SmartSharpenSettings.load();
      expect(s.enabled, isFalse);
      expect(s.amount, 0.65);
      expect(s.quality, SmartSharpenQuality.balanced);
    });

    test('save then load returns the same settings', () async {
      await const SmartSharpenSettings(
        enabled: true,
        amount: 0.9,
        quality: SmartSharpenQuality.detail,
      ).save();
      final s = await SmartSharpenSettings.load();
      expect(s.enabled, isTrue);
      expect(s.amount, 0.9);
      expect(s.quality, SmartSharpenQuality.detail);
    });

    test('unknown quality and huge amount are repaired', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'zeb_smart_sharpen_v1': '{"enabled":true,"amount":9,"quality":"ultra"}',
      });
      final s = await SmartSharpenSettings.load();
      expect(s.enabled, isTrue);
      expect(s.amount, 1.5);
      expect(s.quality, SmartSharpenQuality.balanced);
    });

    test('damaged stored data falls back to the defaults', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'zeb_smart_sharpen_v1': 'not json',
      });
      expect((await SmartSharpenSettings.load()).enabled, isFalse);
      SharedPreferences.setMockInitialValues(<String, Object>{
        'zeb_smart_sharpen_v1': '[1,2]',
      });
      expect((await SmartSharpenSettings.load()).amount, 0.65);
    });
  });
}
