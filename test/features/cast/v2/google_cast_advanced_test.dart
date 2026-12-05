import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/google_cast_advanced.dart';

class _FakeTransport implements GoogleCastMessageTransport {
  final List<Map<String, Object?>> messages = [];
  Map<String, Object?> nextResponse = const {};

  @override
  Future<Map<String, Object?>> request({
    required String namespace,
    required Map<String, Object?> message,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    messages.add(<String, Object?>{
      'namespace': namespace,
      'message': message,
      'timeoutMs': timeout.inMilliseconds,
    });
    return nextResponse;
  }
}

void main() {
  group('GoogleCastAdvancedSession', () {
    late _FakeTransport transport;
    late GoogleCastAdvancedSession session;

    setUp(() {
      transport = _FakeTransport();
      session = GoogleCastAdvancedSession(
        transport: transport,
        mediaSessionId: 17,
      );
    });

    test('loads media using the Cast media namespace', () async {
      await session.load(
        const GoogleCastMedia(
          contentId: 'http://192.168.1.2/video.mp4',
          contentType: 'video/mp4',
          title: 'Test video',
        ),
      );
      final sent = transport.messages.single;
      expect(sent['namespace'], GoogleCastAdvancedSession.mediaNamespace);
      final message = sent['message']! as Map<String, Object?>;
      expect(message['type'], 'LOAD');
      expect(message['mediaSessionId'], 17);
      expect(
        (message['media']! as Map)['contentId'],
        'http://192.168.1.2/video.mp4',
      );
    });

    test('clamps receiver volume to 0..1', () async {
      await session.setVolume(1.7);
      final message = transport.messages.single['message']! as Map;
      final volume = message['volume']! as Map;
      expect(volume['level'], 1.0);
    });

    test('maps status response safely', () async {
      transport.nextResponse = <String, Object?>{
        'status': <String, Object?>{
          'playerState': 'PLAYING',
          'currentTime': 12.5,
          'mediaSessionId': 17,
          'media': <String, Object?>{'duration': 120},
          'volume': <String, Object?>{'level': 0.4, 'muted': false},
        },
      };
      final status = await session.getStatus();
      expect(status.isPlaying, isTrue);
      expect(status.currentTime, 12.5);
      expect(status.duration, 120);
      expect(status.volume, 0.4);
    });

    test('rejects commands after close', () async {
      await session.close();
      expect(session.play(), throwsStateError);
    });
  });
}
