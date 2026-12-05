import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/protocol_selector.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';

void main() {
  test('empty selector returns failure', () async {
    final r = await ProtocolSelector(
      [],
    ).connect(const TvDevice(id: '1', name: 'TV'));
    expect(r.error?.code, 'no_protocol');
  });
}
