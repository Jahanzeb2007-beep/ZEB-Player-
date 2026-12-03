import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';

void main() {
  test('models construct', () {
    const d = TvDevice(id: '1', name: 'TV');
    expect(d.name, 'TV');
  });
}
