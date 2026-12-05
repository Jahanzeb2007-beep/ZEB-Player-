import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/link_repair.dart';
import 'package:zeb_player/features/streaming/stream_models.dart';

void main() {
  group('share links become direct links', () {
    test('Dropbox ?dl=0 -> ?dl=1', () {
      expect(
        LinkRepair.repair(
          'https://www.dropbox.com/s/abc/movie.mp4?dl=0',
        ).source!.url,
        'https://www.dropbox.com/s/abc/movie.mp4?dl=1',
      );
    });
    test('Google Drive file link -> direct download', () {
      expect(
        LinkRepair.repair(
          'https://drive.google.com/file/d/1AbC_dEf/view?usp=sharing',
        ).source!.url,
        'https://drive.google.com/uc?export=download&id=1AbC_dEf',
      );
    });
    test('GitHub blob -> raw, and a .m3u stays a channel list', () {
      final r = LinkRepair.repair(
        'https://github.com/u/r/blob/main/list/tv.m3u',
      ).source!;
      expect(r.url, 'https://raw.githubusercontent.com/u/r/main/list/tv.m3u');
      expect(r.kind, StreamKind.playlist);
    });
    test('an ordinary link is left alone', () {
      expect(
        LinkRepair.repair('https://example.com/a/b.m3u8').source!.url,
        'https://example.com/a/b.m3u8',
      );
    });
  });

  group('several links in one message', () {
    test('all links, in order, without repeats', () {
      expect(
        LinkRepair.extractLinks(
          'see https://a.com/1.m3u8, and (https://b.com/x.mp4) also https://a.com/1.m3u8 rtsp://cam.local/s',
        ),
        ['https://a.com/1.m3u8', 'https://b.com/x.mp4', 'rtsp://cam.local/s'],
      );
    });
    test('no link gives an empty list', () {
      expect(LinkRepair.extractLinks('hello world'), isEmpty);
    });
  });
}
