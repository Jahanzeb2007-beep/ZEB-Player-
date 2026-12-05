import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_log.dart';

void main() {
  test('ring buffer is bounded', () {
    final l = CastLog(capacity: 2)
      ..add('i', '1')
      ..add('i', '2')
      ..add('i', '3');
    expect(l.entries, hasLength(2));
  });
}
