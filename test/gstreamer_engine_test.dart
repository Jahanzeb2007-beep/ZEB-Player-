import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/auto_engine.dart';
import 'package:zeb_player/engines/player_engine.dart';

void main() {
  group('GStreamer in the Auto engine order', () {
    test('is offered in every normal case, once, and before the weak system player', () {
      for (final soft in [false, true]) {
        for (final legacy in [false, true]) {
          for (final sw in [false, true]) {
            for (final live in [false, true]) {
              final o = AutoEngine.preference(fxActive: false, softAudio: soft, legacy: legacy, softwareOnly: sw, liveStream: live);
              expect(o.where((k) => k == EngineKind.gstreamer).length, 1);
              expect(o.length, EngineKind.values.length);
              expect(o.indexOf(EngineKind.gstreamer), lessThan(o.indexOf(EngineKind.system)));
            }
          }
        }
      }
    });

    test('live and network streams start on GStreamer', () {
      for (final u in ['rtsp://cam/1', 'RTMP://x/live', 'udp://@239.0.0.1:1234', 'srt://h:9000', 'rtp://1.2.3.4:5000']) {
        expect(AutoEngine.isLiveStream(u), isTrue, reason: u);
      }
      final o = AutoEngine.preference(fxActive: false, liveStream: true);
      expect(o.first, EngineKind.gstreamer);
    });

    test('files and plain http(s) are not treated as live streams', () {
      for (final u in ['content://media/external/video/1', 'file:///sdcard/a.mp4', 'https://x.com/a.mp4', 'http://x.com/a.m3u8']) {
        expect(AutoEngine.isLiveStream(u), isFalse, reason: u);
      }
    });

    test('default local playback still starts on Media3', () {
      expect(AutoEngine.preference(fxActive: false).first, EngineKind.media3);
    });

    test('Audio Studio effects never go to GStreamer first and keep their old order', () {
      final o = AutoEngine.preference(fxActive: true);
      expect(o.take(4), [EngineKind.ffmpeg, EngineKind.mpv, EngineKind.libvlc, EngineKind.media3]);
      expect(o.indexOf(EngineKind.gstreamer), greaterThan(3));
    });

    test('rotated videos put GStreamer last, but it is still reachable', () {
      final o = AutoEngine.preference(fxActive: false, rotated: true);
      expect(o.last, EngineKind.gstreamer);
      final plain = AutoEngine.preference(fxActive: false);
      expect(o.indexOf(EngineKind.gstreamer), greaterThan(plain.indexOf(EngineKind.gstreamer)));
      expect(o.contains(EngineKind.gstreamer), isTrue);
    });

    test('AC3/DTS films can fall back to GStreamer (libav) after the FFmpeg engines', () {
      final o = AutoEngine.preference(fxActive: false, softAudio: true);
      expect(o.first, EngineKind.zebff);
      expect(o.indexOf(EngineKind.gstreamer), lessThan(o.indexOf(EngineKind.media3)));
    });
  });
}
