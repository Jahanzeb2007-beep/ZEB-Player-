/// Script helpers for Punjabi films.
///
/// Whisper writes Punjabi in Gurmukhi. A person who chose Hindi or Urdu subtitles cannot read
/// Gurmukhi, so the same words are shown in Devanagari (Hindi) or Shahmukhi (Urdu script).
/// This is a local letter-by-letter conversion: no internet, no API, no language pack.
/// English is not done here: for English the speech engine itself translates.

bool hasGurmukhi(String text) {
  for (final r in text.runes) {
    if (r >= 0x0A00 && r <= 0x0A7F) return true;
  }
  return false;
}

bool hasDevanagari(String text) {
  for (final r in text.runes) {
    if (r >= 0x0900 && r <= 0x097F) return true;
  }
  return false;
}

/// [choice] is 'en', 'ur' or 'hi'. Gurmukhi (Punjabi) becomes Devanagari or Urdu script;
/// Devanagari (Hindi) becomes Urdu script when Urdu was chosen. Anything else is unchanged.
String adaptScript(String text, String choice) {
  if (hasGurmukhi(text)) {
    if (choice == 'hi') return gurmukhiToDevanagari(text);
    if (choice == 'ur') return gurmukhiToShahmukhi(text);
    return text;
  }
  if (choice == 'ur' && hasDevanagari(text)) return devanagariToShahmukhi(text);
  return text;
}

/// Hindi (Devanagari) -> Urdu script. Devanagari and Gurmukhi share the same letter order,
/// so the letters are first moved 0x100 up and then written with the Gurmukhi -> Shahmukhi
/// table. Local, letter by letter, no internet. Approximate, like the Punjabi conversion.
String devanagariToShahmukhi(String input) {
  final out = StringBuffer();
  for (final r in input.runes) {
    if (r >= 0x0900 && r <= 0x097F) {
      switch (r) {
        case 0x0958: // qa
          out.writeCharCode(0x0A15);
        case 0x095D: // rha
          out.writeCharCode(0x0A22);
        case 0x0911: // candra o
          out.writeCharCode(0x0A13);
        case 0x0949: // candra o sign
          out.writeCharCode(0x0A4B);
        case 0x090B: // vocalic r
          out.writeCharCode(0x0A30);
          out.writeCharCode(0x0A3F);
        case 0x0964: // danda is shared by both scripts
        case 0x0965:
          out.writeCharCode(r);
        case 0x0970: // abbreviation sign
          out.writeCharCode(0x002E);
        default:
          out.writeCharCode(r + 0x100);
      }
    } else {
      out.writeCharCode(r);
    }
  }
  return gurmukhiToShahmukhi(out.toString());
}

bool _isGurLetterBlock(int r) => r >= 0x0A00 && r <= 0x0A7F;
bool _isGurConsonant(int r) => (r >= 0x0A15 && r <= 0x0A39) || (r >= 0x0A59 && r <= 0x0A5E);

/// Gurmukhi and Devanagari share the same letter order, 0x100 apart.
int? _gurToDev(int r) {
  if ((r >= 0x0A01 && r <= 0x0A03) ||
      (r >= 0x0A05 && r <= 0x0A39) ||
      r == 0x0A3C ||
      (r >= 0x0A3E && r <= 0x0A4D) ||
      (r >= 0x0A59 && r <= 0x0A5E) ||
      (r >= 0x0A66 && r <= 0x0A6F)) {
    return r - 0x100;
  }
  if (r == 0x0A70) return 0x0902; // tippi -> anusvara
  if (r == 0x0A72) return 0x0907; // iri
  if (r == 0x0A73) return 0x0909; // ura
  return null;
}

String gurmukhiToDevanagari(String input) {
  final runes = input.runes.toList();
  final out = StringBuffer();
  for (var i = 0; i < runes.length; i++) {
    final r = runes[i];
    if (r == 0x0A71) {
      // Addak doubles the next consonant: first half is the consonant with a virama.
      if (i + 1 < runes.length && _isGurConsonant(runes[i + 1])) {
        out.writeCharCode(runes[i + 1] - 0x100);
        out.writeCharCode(0x094D);
      }
      continue;
    }
    final mapped = _gurToDev(r);
    if (mapped != null) {
      out.writeCharCode(mapped);
    } else {
      out.writeCharCode(r);
    }
  }
  return out.toString();
}

const Map<int, String> _shahConsonant = {
  0x0A15: 'ک', 0x0A16: 'کھ', 0x0A17: 'گ', 0x0A18: 'گھ', 0x0A19: 'نگ',
  0x0A1A: 'چ', 0x0A1B: 'چھ', 0x0A1C: 'ج', 0x0A1D: 'جھ', 0x0A1E: 'ن',
  0x0A1F: 'ٹ', 0x0A20: 'ٹھ', 0x0A21: 'ڈ', 0x0A22: 'ڈھ', 0x0A23: 'ن',
  0x0A24: 'ت', 0x0A25: 'تھ', 0x0A26: 'د', 0x0A27: 'دھ', 0x0A28: 'ن',
  0x0A2A: 'پ', 0x0A2B: 'پھ', 0x0A2C: 'ب', 0x0A2D: 'بھ', 0x0A2E: 'م',
  0x0A2F: 'ی', 0x0A30: 'ر', 0x0A32: 'ل', 0x0A33: 'ل', 0x0A35: 'و',
  0x0A36: 'ش', 0x0A38: 'س', 0x0A39: 'ہ',
  0x0A59: 'خ', 0x0A5A: 'غ', 0x0A5B: 'ز', 0x0A5C: 'ڑ', 0x0A5E: 'ف',
};

/// Independent vowel letters. Urdu script leaves short vowels out, so they become an alef.
const Map<int, String> _shahVowel = {
  0x0A05: 'ا', 0x0A07: 'ا', 0x0A08: 'ای', 0x0A09: 'ا', 0x0A0A: 'او',
  0x0A0F: 'اے', 0x0A10: 'ای', 0x0A13: 'او', 0x0A14: 'او',
  0x0A72: 'ا', 0x0A73: 'ا',
};

/// Approximate Gurmukhi -> Shahmukhi. Short vowels are dropped, as in normal Urdu writing.
String gurmukhiToShahmukhi(String input) {
  final runes = input.runes.toList();
  final out = StringBuffer();
  bool wordEnd(int i) => i + 1 >= runes.length || !_isGurLetterBlock(runes[i + 1]);
  for (var i = 0; i < runes.length; i++) {
    final r = runes[i];
    final consonant = _shahConsonant[r];
    if (consonant != null) {
      out.write(consonant);
      continue;
    }
    final vowel = _shahVowel[r];
    if (vowel != null) {
      out.write(vowel);
      continue;
    }
    switch (r) {
      case 0x0A06: // aa
        final afterLetter = i > 0 && _isGurLetterBlock(runes[i - 1]);
        out.write(afterLetter ? 'ا' : 'آ');
      case 0x0A3E:
        out.write('ا');
      case 0x0A40:
        out.write('ی');
      case 0x0A42:
      case 0x0A4B:
      case 0x0A4C:
        out.write('و');
      case 0x0A47:
      case 0x0A48:
        out.write(wordEnd(i) ? 'ے' : 'ی');
      case 0x0A02:
      case 0x0A70:
        out.write(wordEnd(i) ? 'ں' : 'ن');
      case 0x0A71:
        // Addak: shadda on the consonant that follows.
        if (i + 1 < runes.length) {
          final next = _shahConsonant[runes[i + 1]];
          if (next != null) {
            out.write(next);
            out.write('ّ');
            i++;
          }
        }
      case 0x0A3F: // short i
      case 0x0A41: // short u
      case 0x0A4D: // virama
      case 0x0A3C: // nukta
      case 0x0A01:
      case 0x0A03:
        break;
      case 0x0964:
        out.write('۔');
      default:
        if (r >= 0x0A66 && r <= 0x0A6F) {
          out.writeCharCode(0x06F0 + (r - 0x0A66));
        } else {
          out.writeCharCode(r);
        }
    }
  }
  return out.toString();
}
