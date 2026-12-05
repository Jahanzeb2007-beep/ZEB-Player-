import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/smart/smart_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // This test runs first on purpose: the singleton is still not loaded here.
  test(
    'Replay-Loop switch tapped before the first load finishes is kept and saved',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final SmartSettings settings = SmartSettings.instance;

      final Future<void> tapped = settings.setValue(SmartKeys.replayOn, true);
      await settings.load();
      await tapped;

      expect(settings.replayOn, isTrue);
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(SmartKeys.replayOn), isTrue);
    },
  );

  test('a switch flips, is saved, and flips back', () async {
    final SmartSettings settings = SmartSettings.instance;
    await settings.setValue(SmartKeys.replayOn, false);
    expect(settings.replayOn, isFalse);
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool(SmartKeys.replayOn), isFalse);
  });

  test('numbers are kept inside their allowed range', () async {
    final SmartSettings settings = SmartSettings.instance;
    await settings.setValue(SmartKeys.replayTriggerCount, 99);
    expect(settings.replayTriggerCount, 5);
    await settings.setValue(SmartKeys.replayTriggerCount, 0);
    expect(settings.replayTriggerCount, 2);
  });

  test('an unknown key is refused', () async {
    expect(
      () => SmartSettings.instance.setValue('not_a_key', true),
      throwsArgumentError,
    );
  });
}
