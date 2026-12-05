import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/link_repair.dart';
import 'package:zeb_player/features/streaming/stream_models.dart';

void main() {
  RepairResult fix(String s) => LinkRepair.repair(s);

  test('fixes a broken scheme', () {
    final r = fix('http//example.com/a.mp4');
    expect(r.ok, isTrue);
    expect(r.source!.url, 'http://example.com/a.mp4');
    expect(r.notes, contains('scheme'));
    expect(
      fix('htps://example.com/live.m3u8').source!.url,
      'https://example.com/live.m3u8',
    );
  });

  test('adds https to a bare address', () {
    final r = fix('example.com/video.mp4');
    expect(r.source!.url, 'https://example.com/video.mp4');
    expect(r.notes, contains('https'));
  });

  test('pulls the link out of surrounding text and punctuation', () {
    expect(
      fix('watch this https://example.com/a.mp4 now').source!.url,
      'https://example.com/a.mp4',
    );
    expect(
      fix('(https://example.com/a.mp4).').source!.url,
      'https://example.com/a.mp4',
    );
  });

  test('reads Kodi style headers after a pipe', () {
    final r = fix(
      'https://example.com/live.m3u8|User-Agent=Foo&Referer=https%3A%2F%2Fsite.com',
    );
    expect(r.source!.url, 'https://example.com/live.m3u8');
    expect(r.source!.headers['User-Agent'], 'Foo');
    expect(r.source!.headers['Referer'], 'https://site.com');
  });

  test('encodes spaces in a file name', () {
    expect(
      fix('http://example.com/my video.mp4').source!.url,
      'http://example.com/my%20video.mp4',
    );
  });

  test('detects the kind of stream', () {
    expect(fix('https://example.com/live.m3u8').source!.kind, StreamKind.hls);
    expect(fix('https://example.com/a.mpd').source!.kind, StreamKind.dash);
    expect(
      fix('https://example.com/list.m3u').source!.kind,
      StreamKind.playlist,
    );
    expect(fix('rtsp://192.168.1.5:554/stream1').source!.kind, StreamKind.rtsp);
    expect(fix('rtmp://example.com/live/x').source!.kind, StreamKind.rtmp);
    expect(fix('https://example.com/a.mp4').source!.kind, StreamKind.http);
  });

  test('recognises YouTube video links', () {
    expect(
      fix('https://youtu.be/dQw4w9WgXcQ').source!.youtubeId,
      'dQw4w9WgXcQ',
    );
    final w = fix('https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=10');
    expect(w.source!.kind, StreamKind.youtube);
    expect(w.source!.youtubeId, 'dQw4w9WgXcQ');
    final channel = fix('https://www.youtube.com/@somechannel');
    expect(channel.source!.kind, StreamKind.youtube);
    expect(channel.source!.youtubeId, isNull);
  });

  test('rejects empty text and text without a link', () {
    expect(fix('   ').error, RepairError.empty);
    expect(fix('hello world').error, RepairError.noLink);
  });
}
