import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/smart/awake_position_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('a saved position is read back, and clear removes it', () async {
    expect(await AwakePositionStore.load('v1'), isNull);
    await AwakePositionStore.save('v1', const Duration(seconds: 90));
    expect(await AwakePositionStore.load('v1'), const Duration(seconds: 90));
    await AwakePositionStore.clear('v1');
    expect(await AwakePositionStore.load('v1'), isNull);
  });

  test('two videos do not mix up their positions', () async {
    await AwakePositionStore.save('a', const Duration(seconds: 5));
    await AwakePositionStore.save('b', const Duration(seconds: 7));
    expect(await AwakePositionStore.load('a'), const Duration(seconds: 5));
    expect(await AwakePositionStore.load('b'), const Duration(seconds: 7));
  });
}
