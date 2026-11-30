import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/player/auto_subtitle_generator.dart';
import 'package:zeb_player/features/player/subtitles.dart';

void main() {
  test('generated cues serialize to valid SRT accepted by the existing parser', () {
    final cues = <Cue>[
      (
        start: const Duration(milliseconds: 1200),
        end: const Duration(milliseconds: 3900),
        text: 'This is an offline subtitle.',
      ),
      (
        start: const Duration(seconds: 4),
        end: const Duration(seconds: 6),
        text: 'Second phrase.',
      ),
    ];
    final srt = cuesToSrt(cues);
    final parsed = parseSubtitles(srt);
    expect(parsed, hasLength(2));
    expect(parsed.first.start, const Duration(milliseconds: 1200));
    expect(parsed.first.end, const Duration(milliseconds: 3900));
    expect(parsed.first.text, 'This is an offline subtitle.');
  });
}
