import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/channel_catalog.dart';

void main() {
  group('RemoteChannelList.looksValid', () {
    test('accepts an object with a channels list', () {
      expect(RemoteChannelList.looksValid('{"channels": []}'), isTrue);
    });
    test('rejects anything else', () {
      expect(RemoteChannelList.looksValid(''), isFalse);
      expect(RemoteChannelList.looksValid('not json'), isFalse);
      expect(RemoteChannelList.looksValid('[]'), isFalse);
      expect(RemoteChannelList.looksValid('{"channels": 5}'), isFalse);
    });
  });

  test(
    'downloading stays off until a link is set, and a refused link downloads nothing',
    () async {
      expect(await RemoteChannelList.refresh(from: ''), isFalse);
      expect(
        await RemoteChannelList.refresh(from: 'http://example.com/x.json'),
        isFalse,
      ); // not https
    },
  );
}
