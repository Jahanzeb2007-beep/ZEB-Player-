import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/cast_models.dart';
import 'package:zeb_player/features/cast/cast_session.dart';

void main() {
  group('CastSession bridge for Cast v2', () {
    const device = CastDevice(id: 'tv', name: 'TV', host: '192.168.0.10');

    test('mediaSessionId is null before the TV reports a media session', () {
      expect(CastSession(device).mediaSessionId, isNull);
    });

    test(
      'rawRequest on a session that is not connected fails with CastException',
      () async {
        final s = CastSession(device);
        await expectLater(
          s.rawRequest(
            'urn:x-cast:com.google.cast.media',
            {'type': 'GET_STATUS'},
            timeout: const Duration(milliseconds: 50),
          ),
          throwsA(isA<CastException>()),
        );
      },
    );
  });
}
