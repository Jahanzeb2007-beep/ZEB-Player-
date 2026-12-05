import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/google_cast_advanced.dart';
import 'package:zeb_player/features/cast/v2/google_cast_media_tracks.dart';

class _FakeTransport implements GoogleCastMessageTransport {
  Map<String, Object?>? lastMessage;

  @override
  Future<Map<String, Object?>> request({
    required String namespace,
    required Map<String, Object?> message,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    lastMessage = message;
    return <String, Object?>{'type': 'MEDIA_STATUS'};
  }
}

void main() {
  test('LOAD includes audio and subtitle tracks and active IDs', () async {
    final transport = _FakeTransport();
    final loader = GoogleCastTrackedMediaLoader(transport: transport);

    await loader.load(
      media: const GoogleCastMedia(
        contentId: 'http://192.168.1.5:8080/movie.mp4',
        contentType: 'video/mp4',
      ),
      applicationSessionId: 4,
      tracks: const <GoogleCastLoadTrack>[
        GoogleCastLoadTrack(
          trackId: 1,
          type: 'AUDIO',
          contentId: 'audio:1',
          contentType: 'audio/mp4',
          language: 'ur',
        ),
        GoogleCastLoadTrack(
          trackId: 2,
          type: 'TEXT',
          contentId: 'http://192.168.1.5:8080/sub.vtt',
          contentType: 'text/vtt',
          language: 'ur',
          subtype: 'SUBTITLES',
        ),
      ],
      activeTrackIds: const <int>[1, 2],
      startTimeSeconds: 12.5,
    );

    final message = transport.lastMessage!;
    expect(message['type'], 'LOAD');
    expect(message['currentTime'], 12.5);
    expect(message['activeTrackIds'], <int>[1, 2]);
    final media = message['media']! as Map<String, Object?>;
    expect((media['tracks']! as List).length, 2);
  });

  test('rejects duplicate track IDs', () async {
    final loader = GoogleCastTrackedMediaLoader(transport: _FakeTransport());
    expect(
      () => loader.load(
        media: const GoogleCastMedia(
          contentId: 'https://example.test/video.mp4',
          contentType: 'video/mp4',
        ),
        applicationSessionId: 2,
        tracks: const <GoogleCastLoadTrack>[
          GoogleCastLoadTrack(
            trackId: 1,
            type: 'AUDIO',
            contentId: 'a',
            contentType: 'audio/aac',
          ),
          GoogleCastLoadTrack(
            trackId: 1,
            type: 'TEXT',
            contentId: 'b.vtt',
            contentType: 'text/vtt',
          ),
        ],
      ),
      throwsArgumentError,
    );
  });

  test('rejects active IDs not present in LOAD tracks', () async {
    final loader = GoogleCastTrackedMediaLoader(transport: _FakeTransport());
    expect(
      () => loader.load(
        media: const GoogleCastMedia(
          contentId: 'https://example.test/video.mp4',
          contentType: 'video/mp4',
        ),
        applicationSessionId: 2,
        tracks: const <GoogleCastLoadTrack>[],
        activeTrackIds: const <int>[8],
      ),
      throwsArgumentError,
    );
  });

  test('supported command bit check', () {
    const commands =
        GoogleCastMediaCommand.pause |
        GoogleCastMediaCommand.seek |
        GoogleCastMediaCommand.playbackRate;
    expect(
      GoogleCastMediaCommand.supports(commands, GoogleCastMediaCommand.seek),
      isTrue,
    );
    expect(
      GoogleCastMediaCommand.supports(
        commands,
        GoogleCastMediaCommand.queueNext,
      ),
      isFalse,
    );
  });
}
