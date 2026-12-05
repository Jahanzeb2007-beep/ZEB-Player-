import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/core/stability/crash_breaker.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<List<String>?> bad(String uri) async =>
      (await SharedPreferences.getInstance()).getStringList('autobad:$uri');

  test('nothing pending after a clean start', () async {
    expect(await CrashBreaker.recover(), isNull);
  });

  test('a normal close leaves nothing behind', () async {
    await CrashBreaker.begin('content://v/1', 'mpv');
    await CrashBreaker.markPlaying();
    await CrashBreaker.clear();
    expect(await CrashBreaker.recover(), isNull);
  });

  test('death while opening marks the engine bad for that file only', () async {
    await CrashBreaker.begin('content://v/1', 'mpv');
    final r = await CrashBreaker.recover();
    expect(r?.phase, 'opening');
    expect(r?.markedBad, isTrue);
    expect(await bad('content://v/1'), contains('mpv'));
    expect(await bad('content://v/2'), isNull);
    expect(await CrashBreaker.recover(), isNull); // handled once
  });

  test('one death while playing is only a strike', () async {
    await CrashBreaker.begin('content://v/1', 'ffmpeg');
    await CrashBreaker.markPlaying();
    final r = await CrashBreaker.recover();
    expect(r?.phase, 'playing');
    expect(r?.markedBad, isFalse);
    expect(await bad('content://v/1'), isNull);
  });

  test('two deaths in a row while playing mark the engine bad', () async {
    for (var i = 0; i < CrashBreaker.strikesToMarkBad; i++) {
      await CrashBreaker.begin('content://v/1', 'ffmpeg');
      await CrashBreaker.markPlaying();
      await CrashBreaker.recover();
    }
    expect(await bad('content://v/1'), contains('ffmpeg'));
  });

  test('a clean close between two deaths forgets the strike', () async {
    await CrashBreaker.begin('content://v/1', 'ffmpeg');
    await CrashBreaker.markPlaying();
    await CrashBreaker.recover(); // strike 1
    await CrashBreaker.begin('content://v/1', 'ffmpeg');
    await CrashBreaker.markPlaying();
    await CrashBreaker.clear(); // closed normally
    await CrashBreaker.begin('content://v/1', 'ffmpeg');
    await CrashBreaker.markPlaying();
    final r = await CrashBreaker.recover(); // strike 1 again, not 2
    expect(r?.markedBad, isFalse);
    expect(await bad('content://v/1'), isNull);
  });

  test('a damaged note is ignored safely', () async {
    SharedPreferences.setMockInitialValues({'zeb_inflight': 'not json'});
    expect(await CrashBreaker.recover(), isNull);
  });
}
