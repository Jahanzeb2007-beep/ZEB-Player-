import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/stability/engine_guard.dart';

void main() {
  test('guard converts an engine exception to a failed attempt', () async {
    final result = await EngineGuard.capture<int>('fake', 'open', () async {
      throw StateError('decoder failed');
    });
    expect(result, isNull);
  });

  test('fallback attempt tracker never repeats an engine in one attempt', () {
    final tracker = EngineAttemptTracker();
    expect(tracker.begin('media3'), isTrue);
    expect(tracker.begin('libvlc'), isTrue);
    expect(tracker.begin('media3'), isFalse);
    expect(tracker.contains('media3'), isTrue);
  });
}
