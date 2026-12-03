import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/room_aware_volume.dart';

class O implements TvVolumeOutput {
  @override
  Future<void> setVolume(double v) async {}
}

void main() {
  test('manual adjustment pauses automation', () async {
    final r = RoomAwareVolume(O())..enabled = true;
    r.userChangedVolume(.5);
    await r.onNoise(80);
    expect(r.volume, .5);
  });
}
