import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/cast/v2/tv_quirks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('persists TV record', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final s = TvQuirkStore(p);
    await s.save(TvQuirkRecord(key: 'tv'));
    expect((await s.all()).single.key, 'tv');
  });
}
