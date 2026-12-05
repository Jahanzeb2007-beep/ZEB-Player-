import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/player_engine.dart';
import 'package:zeb_player/features/streaming/engine_lab.dart';
import 'package:zeb_player/features/streaming/stream_models.dart';
import 'package:zeb_player/features/streaming/stream_prober.dart';

void main() {
  const base = [
    EngineKind.media3,
    EngineKind.libvlc,
    EngineKind.ffmpeg,
    EngineKind.mpv,
  ];

  test('live transports go to libVLC first', () {
    expect(EngineLab.rankByRules(base, StreamKind.rtsp, null), [
      EngineKind.libvlc,
      EngineKind.ffmpeg,
      EngineKind.mpv,
      EngineKind.media3,
    ]);
  });

  test('HLS with Dolby / DTS audio prefers the software audio engines', () {
    const hls = HlsInfo(isMaster: true, codecs: {'ec-3'});
    expect(EngineLab.rankByRules(base, StreamKind.hls, hls), [
      EngineKind.ffmpeg,
      EngineKind.libvlc,
      EngineKind.media3,
      EngineKind.mpv,
    ]);
  });

  test('memory moves a failing engine back and a working one forward', () {
    final order = EngineLab.rankByMemory(
      [EngineKind.media3, EngineKind.libvlc],
      {
        'media3': {'ok': 0, 'fail': 3},
        'libvlc': {'ok': 4, 'fail': 0},
      },
    );
    expect(order, [EngineKind.libvlc, EngineKind.media3]);
  });

  test('a tiny difference does not reshuffle the order', () {
    final order = EngineLab.rankByMemory(
      [EngineKind.media3, EngineKind.libvlc],
      {
        'libvlc': {'ok': 0, 'fail': 0, 'stalls': 1},
      },
    );
    expect(order, [EngineKind.media3, EngineKind.libvlc]);
  });
}
