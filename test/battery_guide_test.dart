import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/power/power_tuner.dart';
import 'package:zeb_player/features/settings/battery_guide.dart';

void main() {
  test('phone brand detection', () {
    expect(detectBrand('Xiaomi'), PhoneBrand.xiaomi);
    expect(detectBrand('Xiaomi', 'POCO'), PhoneBrand.xiaomi);
    expect(detectBrand('HUAWEI'), PhoneBrand.huawei);
    expect(detectBrand('HONOR'), PhoneBrand.huawei);
    expect(detectBrand('realme'), PhoneBrand.oppo);
    expect(detectBrand('OnePlus'), PhoneBrand.oppo);
    expect(detectBrand('vivo'), PhoneBrand.vivo);
    expect(detectBrand('samsung'), PhoneBrand.samsung);
    expect(detectBrand('TECNO'), PhoneBrand.transsion);
    expect(detectBrand('Google', 'google'), PhoneBrand.other);
    expect(detectBrand(''), PhoneBrand.other);
  });

  test('every brand has steps in every guide language', () {
    for (final l in [...BatteryGuideText.langs, 'xx']) {
      for (final b in PhoneBrand.values) {
        final s = BatteryGuideText.steps(b, l);
        expect(s.length, 3, reason: '$b/$l');
        expect(s.every((e) => e.trim().isNotEmpty), isTrue);
        expect(BatteryGuideText.brandName(b, l).isNotEmpty, isTrue);
      }
      expect(BatteryGuideText.title(l).isNotEmpty, isTrue);
      expect(BatteryGuideText.intro(l).isNotEmpty, isTrue);
    }
  });

  test('battery saver ON never disables playback: tuning stays valid', () {
    for (final ram in [1024, 2048, 4096, 8192]) {
      final t = PlaybackTuning.from(
        DeviceState(totalRamMb: ram, powerSave: true, batteryPct: 10),
      );
      expect(t.demuxerMaxMb, greaterThan(0));
      expect(t.readaheadSecs, greaterThan(0));
      expect(t.audioBufferSecs, greaterThan(0));
      expect(t.framePacingFps, greaterThan(0));
    }
  });
}
