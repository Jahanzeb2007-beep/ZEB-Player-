import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_queue.dart';

void main() {
  test('queue advances', () {
    final q = CastQueue()
      ..add(const CastQueueItem(id: 'a', url: 'u', title: 'a'));
    expect(q.next()?.id, 'a');
    expect(q.next(), isNull);
  });
}
