import 'package:flutter/services.dart';

/// Subtitle translation with on-device language packs (no API key).
class SubtitleTranslator {
  static const MethodChannel _native = MethodChannel('zeb/translate');

  static const Map<String, String> languages = <String, String>{
    'en': 'English',
    'ur': 'Urdu',
    'hi': 'Hindi',
    'ar': 'Arabic',
    'bn': 'Bengali',
    'fa': 'Persian',
    'es': 'Spanish',
    'fr': 'French',
    'de': 'German',
    'pt': 'Portuguese',
    'ru': 'Russian',
    'zh': 'Chinese',
    'ja': 'Japanese',
    'ko': 'Korean',
    'tr': 'Turkish',
    'id': 'Indonesian',
    'ms': 'Malay',
    'vi': 'Vietnamese',
    'th': 'Thai',
    'it': 'Italian',
    'nl': 'Dutch',
    'pl': 'Polish',
    'uk': 'Ukrainian',
    'ro': 'Romanian',
    'el': 'Greek',
    'cs': 'Czech',
    'sv': 'Swedish',
    'hu': 'Hungarian',
    'he': 'Hebrew',
    'ta': 'Tamil',
    'te': 'Telugu',
    'mr': 'Marathi',
    'gu': 'Gujarati',
    'kn': 'Kannada',
    'tl': 'Filipino',
    'sw': 'Swahili',
    'af': 'Afrikaans',
    'sq': 'Albanian',
    'be': 'Belarusian',
    'bg': 'Bulgarian',
    'ca': 'Catalan',
    'hr': 'Croatian',
    'da': 'Danish',
    'eo': 'Esperanto',
    'et': 'Estonian',
    'fi': 'Finnish',
    'gl': 'Galician',
    'ka': 'Georgian',
    'ht': 'Haitian Creole',
    'is': 'Icelandic',
    'ga': 'Irish',
    'lv': 'Latvian',
    'lt': 'Lithuanian',
    'mk': 'Macedonian',
    'mt': 'Maltese',
    'no': 'Norwegian',
    'sk': 'Slovak',
    'sl': 'Slovenian',
    'cy': 'Welsh',
  };

  /// Turns recognizer tags such as "<|en|>" into translator codes.
  static String normalize(String raw) {
    final code = raw.replaceAll(RegExp(r'[^a-zA-Z]'), '').toLowerCase();
    const aliases = {'iw': 'he', 'nn': 'no', 'nb': 'no', 'fil': 'tl'};
    return aliases[code] ?? code;
  }

  /// Replaces each segment's text in place. Segments already in the target
  /// language, or in a language without a pack, keep their original text.
  static Future<void> translateSegments(
    List<Map<String, Object>> segments, {
    required String sourceHint,
    required String target,
    void Function(String stage, double progress)? onProgress,
  }) async {
    final ready = <String>{};
    var translated = 0;
    var alreadyTarget = 0;
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      final source = normalize(
          sourceHint != 'auto' ? sourceHint : (seg['lang'] as String? ?? ''));
      if (source == target) {
        alreadyTarget++;
        continue;
      }
      if (!languages.containsKey(source)) continue;
      final args = <String, String>{'source': source, 'target': target};
      if (!ready.contains(source)) {
        onProgress?.call('Getting translation language pack', 0);
        try {
          await _native.invokeMethod<void>('prepare', args)
              .timeout(const Duration(minutes: 5));
        } catch (_) {
          throw StateError('Language pack download failed. Check the internet and try again.');
        }
        ready.add(source);
      }
      final text = await _native.invokeMethod<String>(
          'translate', {...args, 'text': seg['text'] as String});
      if (text != null && text.trim().isNotEmpty) {
        seg['text'] = text;
        translated++;
      }
      onProgress?.call('Translating subtitles', (i + 1) / segments.length);
    }
    if (translated == 0 && alreadyTarget == 0) {
      throw StateError('The spoken language could not be translated. Choose the audio language and try again.');
    }
  }
}
