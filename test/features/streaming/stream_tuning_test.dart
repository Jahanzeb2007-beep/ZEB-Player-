import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/stream_audio_policy.dart';
import 'package:zeb_player/features/streaming/stream_registry.dart';
import 'package:zeb_player/features/streaming/stream_tuning.dart';

void main() {
  test('registry: only real links with a scheme count as network', () {
    expect(StreamRegistry.isNetwork('https://example.com/a.m3u8'), isTrue);
    expect(StreamRegistry.isNetwork('file:///storage/a.mp4'), isFalse);
    expect(StreamRegistry.isNetwork('content://media/1'), isFalse);
    expect(StreamRegistry.isNetwork('/storage/emulated/0/a.mp4'), isFalse);
  });

  test('a local file is never touched', () async {
    final List<String> calls = <String>[];
    await StreamTuning.applyMpv(
      '/storage/emulated/0/a.mp4',
      (String n, String v) async => calls.add(n),
    );
    expect(calls, isEmpty);
  });

  test(
    'audio filter is added for a network link only when Audio Studio effects are off',
    () async {
      final Map<String, String> on = <String, String>{};
      await StreamTuning.applyMpv(
        'https://example.com/a.m3u8',
        (String n, String v) async => on[n] = v,
      );
      expect(on['af'], StreamAudioPolicy.mpvFilter(QuietBoost.gentle));

      final Map<String, String> off = <String, String>{};
      await StreamTuning.applyMpv(
        'https://example.com/a.m3u8',
        (String n, String v) async => off[n] = v,
        audioFxActive: true,
      );
      expect(off.containsKey('af'), isFalse);
    },
  );
}
