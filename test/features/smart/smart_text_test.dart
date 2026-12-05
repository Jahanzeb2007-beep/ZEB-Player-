import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/smart/smart_text.dart';

void main() {
  test('every English text is filled', () {
    for (final MapEntry<String, String> e in SmartText.en.entries) {
      expect(
        e.value.trim(),
        isNotEmpty,
        reason: 'English text "${e.key}" is empty',
      );
    }
  });

  test('Urdu and Hindi only use keys that exist in English', () {
    for (final String key in SmartText.ur.keys) {
      expect(
        SmartText.en.containsKey(key),
        isTrue,
        reason: 'ur key "$key" is not in English',
      );
    }
    for (final String key in SmartText.hi.keys) {
      expect(
        SmartText.en.containsKey(key),
        isTrue,
        reason: 'hi key "$key" is not in English',
      );
    }
  });

  test(
    'a missing language falls back to English, an unknown key returns the key',
    () {
      expect(
        SmartText.of('replayName', lang: 'fr'),
        SmartText.en['replayName'],
      );
      expect(SmartText.of('no_such_key'), 'no_such_key');
    },
  );
}
