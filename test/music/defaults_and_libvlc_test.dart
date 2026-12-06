import 'package:zeb_player/engines/audio_fx.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/player_engine.dart';
import 'package:zeb_player/core/music_host.dart';
import 'package:zeb_player/features/music/domain/engine/music_engine_router.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';

void main() {
  test('Smart features are on by default', () {
    expect(const CrossfadeConfig().enabled, true);
    const HyperCoreConfig h = HyperCoreConfig();
    expect(h.softKneeLimiter, true);
    expect(h.adaptiveZeroJankUi, true);
    expect(CrossfadeConfig.fromJson(<String, dynamic>{}).enabled, true);
  });

  test('No engine list ever contains more than the six real engines', () {
    expect(EngineKind.values.length, 6);
    expect(
      EngineKind.values.map((EngineKind k) => k.name),
      containsAll(<String>[
        'media3',
        'libvlc',
        'ffmpeg',
        'mpv',
        'zebff',
        'system',
      ]),
    );
  });

  test('A normal song ignores an old libmpv memory and starts on Media3', () {
    const SongItem song = SongItem(
      mediaKey: 'k',
      uri: 'content://media/1',
      path: '/music/a.mp3',
      fileName: 'a.mp3',
      folderPath: '/music',
      folderName: 'music',
      title: 'A',
      container: 'mp3',
      codec: 'mp3',
    );
    final MusicEngineDecision d = MusicEngineRouter.plan(
      song: song,
      fx: const AudioFx(),
      availableEngines: EngineKind.values.toSet(),
      power: const PowerSnapshot(),
      rememberedGood: EngineKind.mpv,
    );
    expect(d.order.first, EngineKind.media3);
  });

  test('Streams go to libVLC first and never to a removed engine', () {
    const SongItem song = SongItem(
      mediaKey: 'k',
      uri: 'https://radio.example/live',
      path: '',
      fileName: 'live',
      folderPath: '',
      folderName: '',
      title: 'Live',
      container: 'mp3',
      codec: 'mp3',
    );
    final MusicEngineDecision d = MusicEngineRouter.plan(
      song: song,
      fx: const AudioFx(),
      availableEngines: EngineKind.values.toSet(),
      power: const PowerSnapshot(),
      isNetworkStream: true,
    );
    expect(d.order.first, EngineKind.libvlc);
  });
}
