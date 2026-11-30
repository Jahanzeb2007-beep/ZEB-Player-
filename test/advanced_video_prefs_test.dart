import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/advanced/advanced_video_prefs.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('advanced tools are locked until allowed', () async {
    expect(await AdvancedVideoPrefs.isAllowed(), isFalse);
    await AdvancedVideoPrefs.setAllowed(true);
    expect(await AdvancedVideoPrefs.isAllowed(), isTrue);
    await AdvancedVideoPrefs.setAllowed(false);
    expect(await AdvancedVideoPrefs.isAllowed(), isFalse);
  });

  test('colour tool switch defaults to off and persists', () async {
    expect(await AdvancedVideoPrefs.isColorOn(), isFalse);
    await AdvancedVideoPrefs.setColorOn(true);
    expect(await AdvancedVideoPrefs.isColorOn(), isTrue);
  });
}
