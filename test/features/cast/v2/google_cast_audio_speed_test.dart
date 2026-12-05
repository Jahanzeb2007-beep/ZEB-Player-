import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/google_cast_advanced.dart';
import 'package:zeb_player/features/cast/v2/google_cast_audio_speed.dart';

class _FakeTransport implements GoogleCastMessageTransport {
  final List<Map<String, Object?>> messages = <Map<String, Object?>>[];

  @override
  Future<Map<String, Object?>> request({
    required String namespace,
    required Map<String, Object?> message,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    messages.add(message);
    return <String, Object?>{'type': 'MEDIA_STATUS'};
  }
}

void main() {
  test(
    'audio selection preserves explicitly supplied active subtitle IDs',
    () async {
      final transport = _FakeTransport();
      final controller = GoogleCastAudioTrackController(
        transport: transport,
        mediaSessionId: 10,
      );

      await controller.selectAudioTrack(
        audioTrackId: 4,
        activeTrackIds: const <int>[2],
      );

      expect(transport.messages.single['type'], 'EDIT_TRACKS_INFO');
      expect(transport.messages.single['activeTrackIds'], <int>[2, 4]);
    },
  );

  test('audio track metadata uses AUDIO track type', () {
    const track = GoogleCastAudioTrack(
      trackId: 7,
      language: 'ur',
      name: 'Urdu audio',
    );
    expect(track.toJson(), <String, Object?>{
      'trackId': 7,
      'type': 'AUDIO',
      'language': 'ur',
      'name': 'Urdu audio',
    });
  });

  test('playback rate sends SET_PLAYBACK_RATE', () async {
    final transport = _FakeTransport();
    final controller = GoogleCastPlaybackRateController(
      transport: transport,
      mediaSessionId: 11,
    );

    await controller.setRate(1.25);

    expect(transport.messages.single['type'], 'SET_PLAYBACK_RATE');
    expect(transport.messages.single['playbackRate'], 1.25);
    expect(transport.messages.single['mediaSessionId'], 11);
  });

  test('playback rate rejects invalid values', () async {
    final controller = GoogleCastPlaybackRateController(
      transport: _FakeTransport(),
      mediaSessionId: 11,
    );
    expect(() => controller.setRate(0), throwsArgumentError);
    expect(() => controller.setRate(double.nan), throwsArgumentError);
    expect(() => controller.setRate(5), throwsArgumentError);
  });

  test('closed controller rejects later commands', () async {
    final controller = GoogleCastPlaybackRateController(
      transport: _FakeTransport(),
      mediaSessionId: 11,
    );
    await controller.close();
    expect(() => controller.setRate(1.5), throwsStateError);
  });
}
