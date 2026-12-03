import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/audio_fx.dart';
import 'package:zeb_player/engines/auto_loud.dart';

void main() {
  group('AutoLoud.gainDbFor / boostFor', () {
    test('more gain at low volume, less at full volume, always some', () {
      expect(AutoLoud.gainDbFor(0), AutoLoud.lowVolumeDb);
      expect(AutoLoud.gainDbFor(0.1), AutoLoud.lowVolumeDb);
      expect(AutoLoud.gainDbFor(1.0), AutoLoud.fullVolumeDb);
      expect(AutoLoud.boostFor(0), AutoLoud.maxBoost);
      expect(AutoLoud.boostFor(1.0), 250);
    });
    test('never goes up when the phone volume goes up (compensation)', () {
      var last = 1000.0;
      var lastBoost = 1000;
      for (var i = 0; i <= 100; i++) {
        final g = AutoLoud.gainDbFor(i / 100);
        final b = AutoLoud.boostFor(i / 100);
        expect(g <= last, isTrue);
        expect(b <= lastBoost, isTrue);
        expect(g >= AutoLoud.fullVolumeDb && g <= AutoLoud.lowVolumeDb, isTrue);
        expect(b >= 100 && b <= AutoLoud.maxBoost, isTrue);
        last = g;
        lastBoost = b;
      }
    });
    test(
        'the native gain never goes above what the native limiter chain allows',
        () {
      expect(AutoLoud.lowVolumeDb <= 12.0, isTrue);
    });
    test('bad input is safe', () {
      expect(AutoLoud.boostFor(double.nan), AutoLoud.maxBoost);
      expect(AutoLoud.boostFor(-1), AutoLoud.maxBoost);
      expect(AutoLoud.boostFor(5), 250);
    });
  });

  group('AutoLoud.apply', () {
    test('no boost leaves the settings untouched', () {
      const base = AudioFx();
      expect(identical(AutoLoud.apply(base, 100), base), isTrue);
    });
    test('boost is added behind the limiter', () {
      final fx = AutoLoud.apply(const AudioFx(limiter: false), 160);
      expect(fx.boost, 160);
      expect(fx.limiter, isTrue);
      expect(fx.filter, contains('volume=1.60'));
      expect(
          fx.filter
              .endsWith('alimiter=limit=0.95:attack=5:release=60:level=0]'),
          isTrue);
    });
    test("the user's own higher boost is kept", () {
      expect(AutoLoud.apply(const AudioFx(boost: 300), 150).boost, 300);
    });
  });

  test('texts exist in every language', () {
    for (final l in ['en', 'ur', 'hi', 'fr']) {
      expect(AutoLoudText.of('title', l), isNotEmpty);
      expect(AutoLoudText.of('sub', l), isNotEmpty);
    }
  });
}
