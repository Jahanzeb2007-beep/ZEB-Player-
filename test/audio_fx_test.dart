import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/engines/audio_fx.dart';

void main() {
  test('off has no filter', () {
    expect(const AudioFx().active, false);
    expect(const AudioFx().filter, '');
  });
  test('dialogue profile builds a filter', () {
    final f = const AudioFx().copyWith(profile: 'dialogue');
    expect(f.active, true);
    expect(f.filter.startsWith('lavfi=['), true);
  });
  test(
    'boost alone is active',
    () => expect(const AudioFx(boost: 150).active, true),
  );
}
