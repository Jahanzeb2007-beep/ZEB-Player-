import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/audio_fx.dart';
import 'package:zeb_player/engines/auto_loud.dart';

void main() {
  group('AutoLoud.boostFor', () {
    test('adds nothing at normal phone volume', () {
      expect(AutoLoud.boostFor(0), 100);
      expect(AutoLoud.boostFor(0.5), 100);
      expect(AutoLoud.boostFor(0.8), 100);
    });
    test('rises smoothly to the maximum at full volume', () {
      expect(AutoLoud.boostFor(0.9), 150);
      expect(AutoLoud.boostFor(1.0), AutoLoud.maxBoost);
    });
    test('never goes down when the volume goes up', () {
      var last = 0;
      for (var i = 0; i <= 100; i++) {
        final b = AutoLoud.boostFor(i / 100);
        expect(b >= last, isTrue);
        expect(b >= 100 && b <= AutoLoud.maxBoost, isTrue);
        last = b;
      }
    });
    test('bad input is safe', () {
      expect(AutoLoud.boostFor(double.nan), 100);
      expect(AutoLoud.boostFor(-1), 100);
      expect(AutoLoud.boostFor(5), AutoLoud.maxBoost);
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
      expect(fx.filter.endsWith('alimiter=limit=0.95:attack=5:release=60:level=0]'), isTrue);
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
