import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/auto_engine.dart';

void main() {
  test(
    'AC3, E-AC3, DTS and TrueHD are routed to an engine that can decode them',
    () {
      for (final m in [
        'audio/ac3',
        'audio/eac3',
        'audio/eac3-joc',
        'audio/vnd.dts',
        'audio/vnd.dts.hd',
        'audio/true-hd',
      ]) {
        expect(AutoEngine.needsSoftAudio(m), isTrue, reason: m);
      }
    },
  );

  test('normal audio stays on the fast default path', () {
    for (final m in [
      'audio/mp4a-latm',
      'audio/mpeg',
      'audio/opus',
      'audio/vorbis',
      'audio/flac',
      '',
    ]) {
      expect(AutoEngine.needsSoftAudio(m), isFalse, reason: m);
    }
  });
}
