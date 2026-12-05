import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/engines/player_engine.dart';
import 'package:zeb_player/engines/zeb_engine.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('an engine saved in an earlier app run is found again', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auto:content://song/1': 'zebff',
    });
    expect(ZebEngine.lastGoodFor('content://song/1'), isNull);
    expect(await ZebEngine.savedGoodFor('content://song/1'), EngineKind.zebff);
    // After the first read the answer comes from memory.
    expect(ZebEngine.lastGoodFor('content://song/1'), EngineKind.zebff);
  });

  test('nothing saved, or a name nobody knows, gives no engine', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{
      'auto:content://song/2': 'not-an-engine',
    });
    expect(await ZebEngine.savedGoodFor('content://song/2'), isNull);
    expect(await ZebEngine.savedGoodFor('content://song/3'), isNull);
  });
}
