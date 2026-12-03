import 'package:zeb_player/engines/audio_fx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/player_engine.dart';
import 'package:zeb_player/core/music_host.dart';
import 'package:zeb_player/features/music/domain/engine/music_engine_router.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';

void main() {
  const Set<EngineKind> allEngines = <EngineKind>{
    EngineKind.media3,
    EngineKind.zebff,
    EngineKind.ffmpeg,
    EngineKind.mpv,
    EngineKind.libvlc,
    EngineKind.system,
  };

  SongItem makeSong(String ext) => SongItem(
        mediaKey: 'k_$ext',
        uri: 'file:///music/test.$ext',
        path: '/music/test.$ext',
        fileName: 'test.$ext',
        folderPath: '/music',
        folderName: 'music',
        title: 'Test',
        container: ext,
        codec: ext,
      );

  test('Normal MP3 routes to media3 first', () {
    final MusicEngineDecision d = MusicEngineRouter.plan(
      song: makeSong('mp3'),
      fx: const AudioFx(),
      availableEngines: allEngines,
      power: const PowerSnapshot(),
    );
    expect(d.order.first, EngineKind.media3);
    expect(d.order.last, EngineKind.system);
  });

  test('APE/DSF routes to zebff/ffmpeg before media3', () {
    final MusicEngineDecision d = MusicEngineRouter.plan(
      song: makeSong('ape'),
      fx: const AudioFx(),
      availableEngines: allEngines,
      power: const PowerSnapshot(),
    );
    expect(d.order.first, EngineKind.zebff);
    expect(d.order[1], EngineKind.ffmpeg);
  });

  test('Active AudioFx forces ffmpeg/mpv when platform AudioEffect unsupported',
      () {
    const AudioFx fx = AudioFx(bands: <double>[4, 2, 0, 0, 0]);
    final MusicEngineDecision d = MusicEngineRouter.plan(
      song: makeSong('flac'),
      fx: fx,
      availableEngines: allEngines,
      power: const PowerSnapshot(),
      platformAudioEffectSupported: false,
    );
    expect(d.order.first, EngineKind.ffmpeg);
    expect(d.order[1], EngineKind.mpv);
  });

  test('User-started stream routes to libvlc first', () {
    final MusicEngineDecision d = MusicEngineRouter.plan(
      song: makeSong('mp3'),
      fx: const AudioFx(),
      availableEngines: allEngines,
      power: const PowerSnapshot(),
      isNetworkStream: true,
    );
    expect(d.order.first, EngineKind.libvlc);
  });

  test('Crossfade degrades to gapless on <=2GB RAM or battery saver', () {
    final MusicEngineDecision d = MusicEngineRouter.plan(
      song: makeSong('mp3'),
      fx: const AudioFx(),
      availableEngines: allEngines,
      power: const PowerSnapshot(totalRamMb: 2048, batterySaver: true),
      crossfadeRequested: true,
    );
    expect(d.crossfadeDegradedToGapless, true);
    expect(d.degradationNotice, isNotNull);
  });
}
