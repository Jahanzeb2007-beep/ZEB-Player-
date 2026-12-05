import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/m3u_parser.dart';

void main() {
  test('parses names, groups, logos and per-channel headers', () {
    const text =
        '#EXTM3U\n'
        '#EXTINF:-1 tvg-id="a1" tvg-logo="http://x/l.png" group-title="News",Channel One\n'
        '#EXTVLCOPT:http-user-agent=TestUA\n'
        'http://example.com/one.m3u8\n'
        '#EXTINF:-1,Channel, Two\n'
        'http://example.com/two.m3u8\n';
    final list = M3uParser.parse(text);
    expect(list.length, 2);
    expect(list[0].name, 'Channel One');
    expect(list[0].group, 'News');
    expect(list[0].tvgId, 'a1');
    expect(list[0].headers['User-Agent'], 'TestUA');
    expect(list[0].url, 'http://example.com/one.m3u8');
    expect(list[1].name, 'Channel, Two');
    expect(list[1].headers, isEmpty);
  });
}
