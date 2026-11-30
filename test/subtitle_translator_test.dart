import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/player/subtitle_translator.dart';

void main() {
  test('at least 50 translation languages', () {
    expect(SubtitleTranslator.languages.length, greaterThanOrEqualTo(50));
  });
  test('recognizer language tags are normalized', () {
    expect(SubtitleTranslator.normalize('<|en|>'), 'en');
    expect(SubtitleTranslator.normalize('iw'), 'he');
  });
}
