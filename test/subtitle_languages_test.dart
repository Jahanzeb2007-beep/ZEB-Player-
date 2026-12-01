import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/player/auto_subtitle_generator.dart';

void main() {
  test('offline subtitles offer exactly three languages: English, Urdu, Hindi', () {
    expect(AutoSubtitleGenerator.languages.keys.toList(), ['en', 'ur', 'hi']);
  });

  test('any other language code becomes English, so it can never reach the speech engine', () {
    expect(AutoSubtitleGenerator.safeLanguage('ur'), 'ur');
    expect(AutoSubtitleGenerator.safeLanguage('hi'), 'hi');
    expect(AutoSubtitleGenerator.safeLanguage('en'), 'en');
    for (final other in ['fr', 'ar', 'auto', '', 'zh']) {
      expect(AutoSubtitleGenerator.safeLanguage(other), 'en');
    }
  });
}
