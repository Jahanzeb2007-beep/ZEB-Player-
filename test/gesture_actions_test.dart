import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/player/gesture_actions.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults keep the old behaviour', () async {
    final p = await SharedPreferences.getInstance();
    final m = GestureMap.load(p);
    expect(m.of(GestureSlot.swipeH), GestureAction.seek);
    expect(m.of(GestureSlot.swipeVLeft), GestureAction.brightness);
    expect(m.of(GestureSlot.swipeVRight), GestureAction.volume);
    expect(m.of(GestureSlot.tapLeft), GestureAction.back10);
    expect(m.of(GestureSlot.tapCenter), GestureAction.playPause);
    expect(m.of(GestureSlot.tapRight), GestureAction.fwd10);
  });

  test('old OFF switch becomes Off', () async {
    SharedPreferences.setMockInitialValues({
      'g_bright': false,
      'g_dtap': false,
    });
    final p = await SharedPreferences.getInstance();
    final m = GestureMap.load(p);
    expect(m.of(GestureSlot.swipeVLeft), GestureAction.none);
    expect(m.of(GestureSlot.tapCenter), GestureAction.none);
    expect(m.of(GestureSlot.swipeH), GestureAction.seek);
  });

  test('user choice is saved and read back', () async {
    final p = await SharedPreferences.getInstance();
    await p.setString(GestureSlot.swipeH.prefKey, GestureAction.speed.name);
    await p.setString(GestureSlot.tapLeft.prefKey, GestureAction.mute.name);
    final m = GestureMap.load(p);
    expect(m.of(GestureSlot.swipeH), GestureAction.speed);
    expect(m.of(GestureSlot.tapLeft), GestureAction.mute);
  });

  test('a tap action is not accepted on a swipe slot', () async {
    SharedPreferences.setMockInitialValues({'ga_swipeH': 'playPause'});
    final p = await SharedPreferences.getInstance();
    expect(GestureMap.load(p).of(GestureSlot.swipeH), GestureAction.seek);
  });

  test('reset restores defaults', () async {
    final p = await SharedPreferences.getInstance();
    await p.setString('ga_swipeH', 'none');
    await GestureMap.resetAll(p);
    expect(GestureMap.load(p).of(GestureSlot.swipeH), GestureAction.seek);
  });

  test('texts exist for every slot, action and language', () {
    for (final l in ['en', 'ur', 'hi', 'fr']) {
      for (final s in GestureSlot.values) {
        expect(GestureText.slot(s, l), isNotEmpty);
      }
      for (final a in GestureAction.values) {
        expect(GestureText.action(a, l), isNotEmpty);
      }
    }
  });

  test('speed steps', () {
    expect(nearestSpeedIndex(1.0), 3);
    expect(nearestSpeedIndex(4.0), gestureSpeedSteps.length - 1);
  });
}
