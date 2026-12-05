import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/services/lrc_parser.dart';

void main() {
  test('Parses LRC timestamps, metadata, and Urdu RTL lines', () {
    const String sample = '''
[ti:Tajdar]
[ar:Atif]
[00:12.50]Line one
[00:25.00]تاجدارِ حرم
''';
    final LyricsDocument doc = LrcParser.parse(sample);
    expect(doc.isSynced, true);
    expect(doc.title, 'Tajdar');
    expect(doc.lines.length, 2);
    expect(doc.lines[1].isRtl, true);
    expect(doc.activeLineIndex(const Duration(seconds: 15)), 0);
    expect(doc.activeLineIndex(const Duration(seconds: 30)), 1);
  });

  test('Enhanced LRC word tags are parsed and stripped from the text', () {
    const String sample =
        '[00:10.00]<00:10.00>Hello <00:11.00>world\n[00:14.00]Next line';
    final LyricsDocument doc = LrcParser.parse(sample);
    expect(doc.lines.length, 2);
    expect(doc.lines[0].text, 'Hello world');
    expect(doc.lines[0].words!.length, 2);
    expect(doc.lines[0].words![1].start, const Duration(seconds: 11));
    expect(doc.lines[1].words, null);
  });

  test('Karaoke progress sweeps 0 -> 1 across a plain line', () {
    final LyricsDocument doc = LrcParser.parse(
      '[00:10.00]Line A\n[00:14.00]Line B',
    );
    final LyricLine a = doc.lines[0];
    expect(a.karaokeProgress(9000, 14000), 0.0);
    final double mid = a.karaokeProgress(12000, 14000);
    expect(mid > 0.3 && mid < 0.7, true);
    expect(a.karaokeProgress(14000, 14000), 1.0);
  });

  test('Karaoke progress follows word timings when present', () {
    final LyricsDocument doc = LrcParser.parse(
      '[00:10.00]<00:10.00>aaaa <00:12.00>bbbb\n[00:16.00]x',
    );
    final LyricLine l = doc.lines[0];
    // before 2nd word starts: first word complete => about half of characters
    final double p = l.karaokeProgress(12000, 16000);
    expect(p > 0.45 && p < 0.6, true);
    expect(l.karaokeProgress(16000, 16000), 1.0);
  });
}
