import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/data/db/media_key.dart';

void main() {
  test(
    'same content gives the same key, different content a different one',
    () {
      final a = MediaKey.fromParts(100, [1, 2, 3], [4, 5]);
      final b = MediaKey.fromParts(100, [1, 2, 3], [4, 5]);
      final c = MediaKey.fromParts(100, [1, 2, 3], [4, 6]);
      expect(a, b);
      expect(a, isNot(c));
      expect(a.startsWith('100:'), isTrue);
    },
  );

  test('unreadable files fall back to path plus size', () async {
    final k = await MediaKey.forFile('/no/such/file.mkv', knownSize: 42);
    expect(k, 'p:42:/no/such/file.mkv');
    expect(
      await MediaKey.forFile('content://media/1', knownSize: 7),
      'p:7:content://media/1',
    );
  });
}
