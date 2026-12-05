import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/engines/audio_fx.dart';
import 'package:zeb_player/engines/auto_engine.dart';
import 'package:zeb_player/engines/decode_mode.dart';
import 'package:zeb_player/engines/player_engine.dart';
import 'package:zeb_player/features/audio/audio_studio_panel.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('default is off and has no filter (old behaviour)', () {
    expect(const AudioFx().active, false);
    expect(const AudioFx().filter, '');
  });

  test(
    '400 % boost: gain is in the chain and the limiter is the LAST filter',
    () {
      final f = const AudioFx().copyWith(boost: 400).filter;
      expect(f, contains('volume=4.00'));
      expect(f.indexOf('volume='), lessThan(f.indexOf('alimiter')));
      expect(f.endsWith('level=0]'), true);
    },
  );

  test('limiter can be switched off', () {
    expect(
      const AudioFx()
          .copyWith(boost: 200, limiter: false)
          .filter
          .contains('alimiter'),
      false,
    );
  });

  test('bass slider and virtualizer are separate from the bass profile', () {
    final f = const AudioFx().copyWith(bass: 100, virtualizer: 50).filter;
    expect(f, contains('bass=g=15.0'));
    expect(f, contains('stereowiden'));
    expect(f, contains('aformat=channel_layouts=stereo'));
    expect(const AudioFx().copyWith(bass: 50).active, true);
    expect(const AudioFx().copyWith(virtualizer: 10).active, true);
  });

  test('smart level, hiss reduction and noisy-room profile build filters', () {
    expect(
      const AudioFx().copyWith(autoLevel: true).filter,
      contains('dynaudnorm'),
    );
    expect(const AudioFx().copyWith(denoise: true).filter, contains('afftdn'));
    expect(
      const AudioFx().copyWith(profile: 'noisy').filter,
      contains('acompressor'),
    );
  });

  test('every filter string is one lavfi graph with balanced brackets', () {
    final all = const AudioFx().copyWith(
      profile: 'noisy',
      boost: 400,
      bass: 100,
      virtualizer: 100,
      autoLevel: true,
      denoise: true,
      bands: [3, -3, 2, -2, 1],
    );
    final f = all.filter;
    expect(f.startsWith('lavfi=['), true);
    expect(f.endsWith(']'), true);
    expect('['.allMatches(f).length, 1);
    expect(']'.allMatches(f).length, 1);
  });

  test('settings are saved and loaded, boost is clamped to 100..400', () async {
    final fx = const AudioFx().copyWith(
      boost: 350,
      bass: 40,
      virtualizer: 20,
      autoLevel: true,
      denoise: true,
      limiter: false,
    );
    await fx.save();
    final back = await AudioFx.load();
    expect(back.boost, 350);
    expect(back.bass, 40);
    expect(back.virtualizer, 20);
    expect(back.autoLevel, true);
    expect(back.denoise, true);
    expect(back.limiter, false);
    SharedPreferences.setMockInitialValues({'fx_boost': 900});
    expect((await AudioFx.load()).boost, 400);
  });

  test('old saved settings (before this update) still load', () async {
    SharedPreferences.setMockInitialValues({
      'fx_profile': 'movie',
      'fx_boost': 150,
      'fx_bands': '1,0,0,0,0',
    });
    final fx = await AudioFx.load();
    expect(fx.profile, 'movie');
    expect(fx.boost, 150);
    expect(fx.limiter, true);
  });

  test('HW / SW choice never moves Audio Studio off the libmpv engines', () {
    final order = AutoEngine.preference(fxActive: true);
    for (final m in [DecodeMode.hardware, DecodeMode.software]) {
      final o = DecodePref.apply(order, m, fxActive: true);
      expect({o[0], o[1]}, {EngineKind.ffmpeg, EngineKind.mpv});
      expect(o.toSet(), order.toSet());
    }
  });

  test('Audio Studio texts exist in every language', () {
    for (final l in ['en', 'ur', 'hi', 'fr']) {
      for (final k in [
        'title',
        'boost',
        'loud',
        'limiter',
        'limiterSub',
        'level',
        'levelSub',
        'denoise',
        'denoiseSub',
        'bass',
        'virt',
        'eq',
        'note',
      ]) {
        expect(AudioStudioText.of(k, l), isNotEmpty);
      }
      for (final p in AudioFx.profiles) {
        expect(AudioStudioText.profile(p, l), isNotEmpty);
      }
    }
  });
}
