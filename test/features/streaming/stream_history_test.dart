import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/features/streaming/stream_history.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  test('newest link first, no duplicates', () async {
    await StreamHistory.add('https://a.example/1.m3u8');
    await StreamHistory.add('https://b.example/2.m3u8');
    await StreamHistory.add('https://a.example/1.m3u8');
    expect(await StreamHistory.load(), <String>[
      'https://a.example/1.m3u8',
      'https://b.example/2.m3u8',
    ]);
  });

  test('keeps at most maxItems links', () async {
    for (int i = 0; i < StreamHistory.maxItems + 5; i++) {
      await StreamHistory.add('https://x.example/$i.m3u8');
    }
    final List<String> all = await StreamHistory.load();
    expect(all.length, StreamHistory.maxItems);
    expect(all.first, 'https://x.example/${StreamHistory.maxItems + 4}.m3u8');
  });

  test('remove and clear work', () async {
    await StreamHistory.add('https://a.example/1.m3u8');
    await StreamHistory.add('https://b.example/2.m3u8');
    await StreamHistory.remove('https://a.example/1.m3u8');
    expect(await StreamHistory.load(), <String>['https://b.example/2.m3u8']);
    await StreamHistory.clear();
    expect(await StreamHistory.load(), isEmpty);
  });
}
