// =============================================================================
// ZEB Music Module — Mojibake Detector & One-Tap Re-decode Helper
// Detects corrupted Latin-1-decoded UTF-8 / Windows-1256 (Urdu/Arabic) /
// Windows-1251 (Cyrillic) / Windows-1252 tags and previews clean recovery.
// =============================================================================

import 'dart:convert';

class MojibakeCandidate {
  final String encodingLabel;
  final String decodedText;
  final double confidence;

  const MojibakeCandidate({
    required this.encodingLabel,
    required this.decodedText,
    required this.confidence,
  });
}

class MojibakeDetector {
  static final RegExp _utf8OverLatin1Marker = RegExp(
    r'(?:Ã[\x80-\xBF]|Ø[\x80-\xBF]|Ù[\x80-\xBF]|à¤|à¥|Ð[\x80-\xBF]|Ñ[\x80-\xBF])',
  );
  static final RegExp _arabicUrduRx = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]',
  );
  static final RegExp _devanagariRx = RegExp(r'[\u0900-\u097F]');
  static final RegExp _cyrillicRx = RegExp(r'[\u0400-\u04FF]');

  static bool looksCorrupted(String text) {
    if (text.trim().isEmpty) return false;
    if (_utf8OverLatin1Marker.hasMatch(text)) return true;
    // High density of Latin-1 supplement chars (0xC0..0xFF) mixed with control/box chars
    int highLatin = 0;
    for (final int unit in text.codeUnits) {
      if (unit >= 0xC0 && unit <= 0xFF) highLatin++;
    }
    return text.length >= 4 && (highLatin / text.length) >= 0.35;
  }

  /// Attempts safe recovery candidates for previewing before modifying tags.
  static List<MojibakeCandidate> suggestRecoveries(String garbled) {
    final List<MojibakeCandidate> results = <MojibakeCandidate>[];
    if (garbled.trim().isEmpty) return results;

    // 1. Classic UTF-8 bytes mistakenly decoded as ISO-8859-1 (Latin-1)
    try {
      final List<int> rawBytes = garbled.codeUnits
          .map((int c) => c <= 0xFF ? c : 0x3F)
          .toList();
      final String utf8Recovered = utf8.decode(rawBytes, allowMalformed: false);
      if (utf8Recovered != garbled &&
          !_utf8OverLatin1Marker.hasMatch(utf8Recovered)) {
        double score = 0.65;
        if (_arabicUrduRx.hasMatch(utf8Recovered) ||
            _devanagariRx.hasMatch(utf8Recovered) ||
            _cyrillicRx.hasMatch(utf8Recovered)) {
          score = 0.95;
        }
        results.add(
          MojibakeCandidate(
            encodingLabel: 'UTF-8 (from Latin-1)',
            decodedText: utf8Recovered,
            confidence: score,
          ),
        );
      }
    } on Object catch (_) {
      // Not valid UTF-8 byte sequence
    }

    // 2. Windows-1256 (Arabic/Urdu legacy ID3v1/v2 tags misread as Latin-1)
    final String cp1256 = _decodeWindows1256FromLatin1(garbled);
    if (cp1256 != garbled && _arabicUrduRx.hasMatch(cp1256)) {
      results.add(
        MojibakeCandidate(
          encodingLabel: 'Windows-1256 (Urdu / Arabic)',
          decodedText: cp1256,
          confidence: 0.85,
        ),
      );
    }

    results.sort(
      (MojibakeCandidate a, MojibakeCandidate b) =>
          b.confidence.compareTo(a.confidence),
    );
    return results;
  }

  static const Map<int, int> _win1256HighMap = <int, int>{
    0xC1: 0x0621,
    0xC2: 0x0622,
    0xC3: 0x0623,
    0xC4: 0x0624,
    0xC5: 0x0625,
    0xC6: 0x0626,
    0xC7: 0x0627,
    0xC8: 0x0628,
    0xC9: 0x0629,
    0xCA: 0x062A,
    0xCB: 0x062B,
    0xCC: 0x062C,
    0xCD: 0x062D,
    0xCE: 0x062E,
    0xCF: 0x062F,
    0xD0: 0x0630,
    0xD1: 0x0631,
    0xD2: 0x0632,
    0xD3: 0x0633,
    0xD4: 0x0634,
    0xD5: 0x0635,
    0xD6: 0x0636,
    0xD8: 0x0637,
    0xD9: 0x0638,
    0xDA: 0x0639,
    0xDB: 0x063A,
    0xDD: 0x0641,
    0xDE: 0x0642,
    0xDF: 0x0643,
    0xE1: 0x0644,
    0xE3: 0x0645,
    0xE4: 0x0646,
    0xE5: 0x0647,
    0xE6: 0x0648,
    0xEC: 0x0649,
    0xED: 0x064A,
    0x81: 0x067E,
    0x8D: 0x0686,
    0x8E: 0x0698,
    0x90: 0x06AF,
    0x8A: 0x0679,
    0x8F: 0x0688,
    0x9A: 0x0691,
    0xFF: 0x06D2,
  };

  static String _decodeWindows1256FromLatin1(String input) {
    final StringBuffer sb = StringBuffer();
    for (final int unit in input.codeUnits) {
      final int? mapped = _win1256HighMap[unit];
      sb.writeCharCode(mapped ?? unit);
    }
    return sb.toString();
  }
}
