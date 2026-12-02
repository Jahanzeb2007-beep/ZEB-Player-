import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/services/sleep_timer_controller.dart';

void main() {
  test('Duration sleep timer fades volume before stopping', () {
    final SleepTimerController timer = SleepTimerController();
    final DateTime t0 = DateTime(2026, 1, 1, 22, 0, 0);
    timer.startMinutes(10, fadeOut: true, now: t0);

    final mid = timer.evaluateTick(now: t0.add(const Duration(minutes: 5)));
    expect(mid.shouldStop, false);
    expect(mid.volumeMultiplier, 1.0);

    final fading = timer.evaluateTick(
      now: t0.add(const Duration(minutes: 9, seconds: 54)),
    );
    expect(fading.shouldStop, false);
    expect(fading.volumeMultiplier, lessThan(1.0));

    final end = timer.evaluateTick(now: t0.add(const Duration(minutes: 10)));
    expect(end.shouldStop, true);
  });

  test('Song-count sleep timer stops after N completed songs', () {
    final SleepTimerController timer = SleepTimerController();
    timer.startSongs(2);
    expect(timer.onTrackCompleted(), false);
    expect(timer.onTrackCompleted(), true);
  });
}
