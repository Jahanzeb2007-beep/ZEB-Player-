import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/google_cast_advanced.dart';
import 'package:zeb_player/features/cast/v2/google_cast_subtitles.dart';

class _FakeTransport implements GoogleCastMessageTransport {
  final List<Map<String, Object?>> messages = <Map<String, Object?>>[];
  final List<String> namespaces = <String>[];

  @override
  Future<Map<String, Object?>> request({
    required String namespace,
    required Map<String, Object?> message,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    namespaces.add(namespace);
    messages.add(message);
    return <String, Object?>{'type': 'MEDIA_STATUS'};
  }
}

void main() {
  group('GoogleCastSubtitleController', () {
    test('sends a VTT track and activates its ID', () async {
      final transport = _FakeTransport();
      final controller = GoogleCastSubtitleController(
        transport: transport,
        mediaSessionId: 9,
      );

      await controller.setTracks(const <GoogleCastTextTrack>[
        GoogleCastTextTrack(
          trackId: 1,
          contentId: 'http://192.168.1.2:8080/subs/movie.vtt',
          language: 'ur',
          name: 'Urdu',
        ),
      ]);

      expect(transport.namespaces.single, GoogleCastAdvancedSession.mediaNamespace);
      expect(transport.messages.single['type'], 'EDIT_TRACKS_INFO');
      expect(transport.messages.single['activeTrackIds'], <int>[1]);
      final tracks = transport.messages.single['tracks']! as List;
      expect((tracks.single as Map)['trackContentType'], 'text/vtt');
    });

    test('empty active IDs turn subtitles off', () async {
      final transport = _FakeTransport();
      final controller = GoogleCastSubtitleController(
        transport: transport,
        mediaSessionId: 2,
      );
      await controller.setActiveTrackIds(const <int>[]);
      expect(transport.messages.single['activeTrackIds'], isEmpty);
    });

    test('style validates Cast RGBA colours', () {
      const style = GoogleCastTextStyle(
        foregroundColor: '#FFFFFFFF',
        backgroundColor: '#00000080',
        fontScale: 1.25,
      );
      final json = style.toJson();
      expect((json['foregroundColor'] as Map)['color'], '#FFFFFFFF');
      expect(json['fontScale'], 1.25);
      expect(
        () => const GoogleCastTextStyle(foregroundColor: '#FFF').toJson(),
        throwsArgumentError,
      );
    });

    test('rejects duplicate track IDs', () async {
      final controller = GoogleCastSubtitleController(
        transport: _FakeTransport(),
        mediaSessionId: 3,
      );
      expect(
        () => controller.setTracks(const <GoogleCastTextTrack>[
          GoogleCastTextTrack(trackId: 1, contentId: 'https://example.test/a.vtt'),
          GoogleCastTextTrack(trackId: 1, contentId: 'https://example.test/b.vtt'),
        ]),
        throwsArgumentError,
      );
    });
  });
}
