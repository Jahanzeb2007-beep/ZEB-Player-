import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/auto_engine.dart';
import 'package:zeb_player/engines/player_engine.dart';

void main() {
  test('GStreamer is gone: no engine of that name exists', () {
    expect(EngineKind.values.map((k) => k.name), isNot(contains('gstreamer')));
  });

  test('every engine order lists each engine exactly once, system player last', () {
    for (final live in [false, true]) {
      for (final fx in [false, true]) {
        final o = AutoEngine.preference(fxActive: fx, liveStream: live);
        expect(o.length, EngineKind.values.length);
        expect(o.toSet().length, EngineKind.values.length);
        expect(o.last, EngineKind.system);
      }
    }
  });

  test('live streams (RTSP / RTMP) start on libVLC', () {
    expect(AutoEngine.preference(fxActive: false, liveStream: true).first, EngineKind.libvlc);
  });
}
