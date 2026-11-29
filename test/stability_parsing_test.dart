import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/player/subtitles.dart';
import 'package:zeb_player/core/stability/isolate_work.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('malformed subtitle input returns an empty list without throwing', () {
    expect(() => parseSubtitles('not a subtitle file\n\u0000\n'), returnsNormally);
    expect(parseSubtitles('not a subtitle file\n\u0000\n'), isEmpty);
  });

  test('malformed JSON decode on worker returns null', () async {
    expect(await decodeJsonOffThread('{broken json'), isNull);
  });

  test('valid JSON decode on worker returns structured data', () async {
    expect(await decodeJsonOffThread('{"items":[1,2]}'), {'items': [1, 2]});
  });
}
