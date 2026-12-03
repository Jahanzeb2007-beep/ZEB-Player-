import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_remux_wrapper.dart';

class Fake implements RemuxPlatform {
  @override
  Stream<Object?> get events => const Stream.empty();
  @override
  Future<Map<Object?, Object?>> invoke(
          String m, Map<String, Object?> a) async =>
      {'ok': true, 'path': a['dst']};
}

void main() {
  test('calls remux method', () async {
    expect(await CastRemuxWrapper(Fake()).remux('a', 'b'), 'b');
  });
}
