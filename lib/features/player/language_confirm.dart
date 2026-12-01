import 'languages/language_profile.dart';

/// The MAIN decision file for "which language is this film in?".
///
/// Two kinds of evidence are put together, in this order:
///   1. THE NAME (file or folder name, see languages/): if it says "Punjabi", the film is
///      Punjabi with 70 % certainty. A name can be wrong (a Hindi film in a "Punjabi" folder),
///      so 70 % is not enough yet.
///   2. THE SOUND: a few seconds of the film's real audio are listened to and the speech model
///      says which language it hears. If the sound agrees with the name: 100 %. If it does not
///      agree, more pieces of sound are listened to (up to 3); when two pieces agree with each
///      other, the sound wins over the name.
///
/// A film without any language in its name is decided by the sound alone: one piece = 85 %,
/// two pieces that agree = 100 %.
///
/// Only when the verdict is final do the subtitles for the tapped language (English / Urdu /
/// Hindi) get written. This file does no audio work itself: SubtitlePrefetcher plays the sound
/// to the speech model and reports what was heard through [clipHeard] / [clipSilent].
class LanguageVerdict {
  const LanguageVerdict(this.code, this.percent, this.how);

  /// Whisper language code ('pa', 'hi', 'ko' ...) or null when nothing is known.
  final String? code;

  /// 0, 70 (name only), 85 (one piece of sound), 100 (confirmed).
  final int percent;

  /// 'none' | 'name' | 'sound' | 'name+sound'
  final String how;

  bool get confirmed => percent >= 100;
}

class LanguageConfirmer {
  LanguageConfirmer({this.nameGuess});

  /// Language named by the file / folder name, or null.
  final String? nameGuess;

  /// Pieces of sound listened to at most.
  static const int maxClips = 3;

  /// Punjabi, Hindi and Urdu sound alike to the small speech model; a "Punjabi" film heard as
  /// Hindi or Urdu is not a contradiction of the name.
  static const Set<String> _family = <String>{'pa', 'hi', 'ur'};

  final List<String> _heard = <String>[]; // one language per piece that had speech
  int _tried = 0;

  static String normalize(Object? raw) {
    final l = '${raw ?? ''}'.replaceAll('<|', '').replaceAll('|>', '').trim().toLowerCase();
    return l == 'yue' ? 'zh' : l;
  }

  /// A piece of sound with speech: [langs] holds the language of each line found in it.
  void clipHeard(Iterable<Object?> langs) {
    _tried++;
    final counts = <String, int>{};
    for (final raw in langs) {
      final l = normalize(raw);
      if (l.isNotEmpty) counts[l] = (counts[l] ?? 0) + 1;
    }
    if (counts.isEmpty) return;
    String? best;
    var bestN = 0;
    counts.forEach((k, v) {
      if (v > bestN) { best = k; bestN = v; }
    });
    if (best != null) _heard.add(best!);
  }

  /// A piece of sound with no speech (music, silence) or one that could not be cut.
  void clipSilent() => _tried++;

  int get clipsTried => _tried;

  /// True when listening can stop: confirmed, or all pieces were used.
  bool get settled => _tried >= maxClips || verdict.confirmed;

  LanguageVerdict get verdict {
    final guess = nameGuess;
    if (_heard.isEmpty) {
      return LanguageVerdict(guess, guess == null ? 0 : 70, guess == null ? 'none' : 'name');
    }
    final counts = <String, int>{};
    for (final l in _heard) {
      counts[l] = (counts[l] ?? 0) + 1;
    }
    String top = _heard.first;
    var topN = 0;
    counts.forEach((k, v) {
      if (v > topN) { top = k; topN = v; }
    });

    if (guess != null) {
      final agrees = _heard.any(
          (l) => l == guess || (_family.contains(l) && _family.contains(guess)));
      if (agrees) return LanguageVerdict(guess, 100, 'name+sound');
      if (topN >= 2) return LanguageVerdict(top, 100, 'sound');
      return LanguageVerdict(guess, 70, 'name'); // one piece disagrees: keep listening
    }
    if (topN >= 2) return LanguageVerdict(top, 100, 'sound');
    return LanguageVerdict(top, 85, 'sound');
  }
}
