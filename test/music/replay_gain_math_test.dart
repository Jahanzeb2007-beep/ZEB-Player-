import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';
import 'package:zeb_player/features/music/domain/services/replay_gain_math.dart';

void main() {
  test('Prevents clipping when track gain + preamp exceeds peak headroom', () {
    final ReplayGainResult res = ReplayGainMath.compute(
      mode: ReplayGainMode.track,
      trackGainDb: 6.0,
      peak: 0.9, // ~ +0.915 dB headroom
      preampDb: 4.0,
      preventClipping: true,
    );
    expect(res.clippedPrevented, true);
    expect(res.effectiveDb, lessThan(2.0));
  });
}
