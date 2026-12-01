import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_v2_models.dart';
import 'package:zeb_player/features/cast/v2/tv_session.dart';

void main() {
  test('protocol enum exists', () {
    expect(TvProtocol.values, contains(TvProtocol.cast));
  });
}
