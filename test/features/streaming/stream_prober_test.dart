import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/stream_models.dart';
import 'package:zeb_player/features/streaming/stream_prober.dart';

Uint8List bytes(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  test('a live HLS media playlist', () {
    final r = StreamProber.classify(
      'application/vnd.apple.mpegurl',
      bytes(
        '#EXTM3U\n#EXT-X-VERSION:3\n#EXT-X-TARGETDURATION:6\n#EXTINF:6,\nseg.ts\n',
      ),
    );
    expect(r.kind, StreamKind.hls);
    expect(r.channelList, isFalse);
    expect(r.hls!.isMaster, isFalse);
    expect(r.hls!.isLive, isTrue);
  });

  test('an HLS master playlist reports bitrate and codecs', () {
    final r = StreamProber.classify(
      null,
      bytes(
        '#EXTM3U\n#EXT-X-STREAM-INF:BANDWIDTH=2500000,CODECS="avc1.64001f,ec-3"\nhi.m3u8\n',
      ),
    );
    expect(r.hls!.isMaster, isTrue);
    expect(r.hls!.maxKbps, 2500);
    expect(r.hls!.hasSoftAudio, isTrue);
  });

  test('a channel list is not a single stream', () {
    final r = StreamProber.classify(
      'audio/x-mpegurl',
      bytes('#EXTM3U\n#EXTINF:-1,One\nhttp://a/b\n'),
    );
    expect(r.channelList, isTrue);
    expect(r.kind, StreamKind.playlist);
  });

  test('web pages are not videos', () {
    final r = StreamProber.classify(
      'text/html',
      bytes('<!DOCTYPE html><html><body>hi</body></html>'),
    );
    expect(r.notVideo, isTrue);
  });

  test('an MP4 file is recognised by its first bytes', () {
    final mp4 = Uint8List.fromList([
      0,
      0,
      0,
      24,
      0x66,
      0x74,
      0x79,
      0x70,
      0x69,
      0x73,
      0x6F,
      0x6D,
      0,
      0,
      0,
      0,
    ]);
    final r = StreamProber.classify(null, mp4);
    expect(r.notVideo, isFalse);
    expect(r.kind, StreamKind.http);
  });

  test('a DASH manifest', () {
    final r = StreamProber.classify(
      'application/dash+xml',
      bytes(
        '<?xml version="1.0"?><MPD xmlns="urn:mpeg:dash:schema:mpd:2011"></MPD>',
      ),
    );
    expect(r.kind, StreamKind.dash);
  });
}
