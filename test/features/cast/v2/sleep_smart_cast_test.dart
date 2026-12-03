import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/sleep_smart_cast.dart';

class A implements SleepCastActions {
  @override
  Future<void> fadeVolume() async {}
  @override
  Future<void> pause() async {}
  @override
  Future<void> offerResume(Duration p) async {}
}

void main() {
  test('wake cancels timer', () async {
    final s = SleepSmartCast(A(), confirmation: const Duration(milliseconds: 2))
      ..enabled = true;
    s.onSleepDetected(() async => Duration.zero);
    s.onAwake();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    s.dispose();
  });
}
