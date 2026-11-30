import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/player/subtitles.dart';

void main() {
  test('SRT', () {
    final c = parseSubtitles('1\n00:00:01,000 --> 00:00:02,500\nHello\n\n2\n00:00:03,000 --> 00:00:04,000\nBye\n');
    expect(c.length, 2);
    expect(c.first.text, 'Hello');
    expect(c.first.end, const Duration(seconds: 2, milliseconds: 500));
  });
  test('VTT', () {
    final c = parseSubtitles('WEBVTT\n\n00:01.000 --> 00:02.000\nHi\n');
    expect(c.length, 1);
  });
  test('ASS', () {
    final c = parseSubtitles('[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nDialogue: 0,0:00:01.00,0:00:02.50,Default,,0,0,0,,{\\i1}Hello\\Nworld\n');
    expect(c.length, 1);
    expect(c.first.text, 'Hello\nworld');
    expect(c.first.end, const Duration(seconds: 2, milliseconds: 500));
  });
  test('subtitle ON / OFF switch', () {
    final c = parseSubtitles('1\n00:00:01,000 --> 00:00:02,500\nHello\n');
    const t = Duration(seconds: 2);
    expect(activeSubtitleText(c, t, on: true), 'Hello');
    expect(activeSubtitleText(c, t, on: false), '');
    expect(activeSubtitleText(c, const Duration(seconds: 5), on: true), '');
    expect(activeSubtitleText(const [], t, on: true), '');
  });
}
