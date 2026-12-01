import 'lang_01_english.dart';
import 'lang_02_hindi.dart';
import 'lang_03_chinese.dart';
import 'lang_04_korean.dart';
import 'lang_05_spanish.dart';
import 'lang_06_japanese.dart';
import 'lang_07_tamil_telugu.dart';
import 'lang_08_french_turkish_arabic_portuguese.dart';
import 'lang_09_urdu_punjabi.dart';

/// One film language that ZEB Player knows BY NAME.
///
/// When the file name (or its folder) says the film is, for example, Korean, the speech engine is
/// told "this is Korean" before the first second is even decoded. No language detection step is
/// needed, so the first lines come faster and the result is more exact, also on phones with
/// little memory. A film that names no language (or two languages) is still detected from the
/// sound, as before. Every language the speech model can hear keeps working that way.
class LanguageProfile {
  const LanguageProfile({
    required this.code,
    required this.name,
    required this.hints,
    this.wholeWord = const <String>[],
    this.relaxed = false,
  });

  /// Whisper language code ('en', 'hi', 'ko' ...).
  final String code;
  final String name;

  /// Lower-case words / names (also in the language's own script) found anywhere in the text.
  final List<String> hints;

  /// Short words that only count when they stand alone (for example 'hin', 'kor').
  final List<String> wholeWord;

  /// Looser speech-quality limits for films with loud music and quiet voices.
  final bool relaxed;

  bool matches(String padded) {
    for (final h in hints) {
      if (padded.contains(h)) return true;
    }
    for (final w in wholeWord) {
      if (padded.contains(' $w ')) return true;
    }
    return false;
  }

  /// "Hindi dubbed", "dubbed in Hindi": the sound is in this language whatever the film was.
  bool isDubbedInto(String padded) {
    final names = <String>[...hints, ...wholeWord];
    for (final h in names) {
      final t = h.trim();
      if (padded.contains(' $t dubbed ') ||
          padded.contains(' $t dub ') ||
          padded.contains(' dubbed in $t ') ||
          padded.contains(' dubbed $t ')) {
        return true;
      }
    }
    return false;
  }
}

/// All known languages, one file each (lang_01 ... lang_09).
final List<LanguageProfile> kLanguageProfiles = <LanguageProfile>[
  ...profilesEnglish,
  ...profilesHindi,
  ...profilesChinese,
  ...profilesKorean,
  ...profilesSpanish,
  ...profilesJapanese,
  ...profilesTamilTelugu,
  ...profilesFrenchTurkishArabicPortuguese,
  ...profilesUrduPunjabi,
];

class LanguageHints {
  /// The profile of a Whisper language code, or null when the language has no profile file.
  static LanguageProfile? profileFor(String code) {
    for (final p in kLanguageProfiles) {
      if (p.code == code) return p;
    }
    return null;
  }

  // "English sub", "Hindi subs", "ESub", "hardsub": these name subtitles, not the sound.
  static final RegExp _subtitleTag = RegExp(
      r'\b[a-z]+[\s._\-]+(?:subs?|subtitles?|subbed|esubs?|hardsubs?|softsubs?)\b'
      r'|\b(?:esubs?|hardsubs?|softsubs?)\b');
  static final RegExp _nonLetters = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static String _pad(String text) {
    var n = text.replaceAll('%2F', '/').replaceAll('%2f', '/');
    try {
      n = Uri.decodeFull(n);
    } catch (_) {}
    n = n.toLowerCase().replaceAll(_subtitleTag, ' ');
    return ' ${n.replaceAll(_nonLetters, ' ').trim()} ';
  }

  static List<LanguageProfile> _matches(String padded) =>
      <LanguageProfile>[for (final p in kLanguageProfiles) if (p.matches(padded)) p];

  /// Exactly one language named: that language. Two or more: the one the film was "dubbed" into,
  /// otherwise null (the sound decides). None named: null.
  static LanguageProfile? _decide(List<LanguageProfile> found, String padded) {
    if (found.length == 1) return found.first;
    if (found.length > 1) {
      final dubbed = <LanguageProfile>[for (final p in found) if (p.isDubbedInto(padded)) p];
      if (dubbed.length == 1) return dubbed.first;
    }
    return null;
  }

  /// [fileName] is looked at first; only when it names no language at all, the folder name is.
  static LanguageProfile? detect(String fileName, String pathOrUri) {
    var name = fileName;
    if (name.trim().isEmpty) {
      final parts = pathOrUri.replaceAll('%2F', '/').replaceAll('%2f', '/').split('/');
      name = parts.isEmpty ? '' : parts.last;
    }
    final byName = _pad(name);
    if (_matches(byName).isNotEmpty) {
      if (byName.contains(' dual audio ') || byName.contains(' multi audio ')) return null;
      return _decide(_matches(byName), byName);
    }
    final parts = pathOrUri.replaceAll('%2F', '/').replaceAll('%2f', '/').split('/');
    if (parts.length >= 2) {
      final folder = _pad(parts[parts.length - 2]);
      return _decide(_matches(folder), folder);
    }
    return null;
  }
}
