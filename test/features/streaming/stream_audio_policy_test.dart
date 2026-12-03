import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/stream_audio_policy.dart';

void main() {
  test('off leaves the audio alone', () {
    expect(StreamAudioPolicy.mpvFilter(QuietBoost.off), isNull);
  });

  test('gentle and strong give a filter, strong also limits loud parts', () {
    final String? gentle = StreamAudioPolicy.mpvFilter(QuietBoost.gentle);
    final String? strong = StreamAudioPolicy.mpvFilter(QuietBoost.strong);
    expect(gentle, isNotNull);
    expect(strong, isNotNull);
    expect(gentle, isNot(equals(strong)));
    expect(strong, contains('alimiter'));
  });
}
