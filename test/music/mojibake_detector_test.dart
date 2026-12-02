import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/services/mojibake_detector.dart';

void main() {
  test('Detects and recovers UTF-8 text mistakenly decoded as Latin-1', () {
    const String original = 'میرا دل';
    final String garbled = String.fromCharCodes(utf8.encode(original));
    expect(MojibakeDetector.looksCorrupted(garbled), true);
    final List<MojibakeCandidate> suggestions =
        MojibakeDetector.suggestRecoveries(garbled);
    expect(suggestions, isNotEmpty);
    expect(suggestions.first.decodedText, original);
  });
}
