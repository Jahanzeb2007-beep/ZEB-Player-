import 'google_cast_advanced.dart';

/// Audio track metadata advertised to the Cast receiver as part of LOAD.
class GoogleCastAudioTrack {
  const GoogleCastAudioTrack({
    required this.trackId,
    this.language = 'und',
    this.name,
  });

  final int trackId;
  final String language;
  final String? name;

  Map<String, Object?> toJson() {
    if (trackId <= 0) throw ArgumentError.value(trackId, 'trackId');
    return <String, Object?>{
      'trackId': trackId,
      'type': 'AUDIO',
      'language': language,
      if (name != null) 'name': name,
    };
  }
}

/// Cast audio track selection. The track list must be supplied in the media
/// LOAD request; this helper only changes the active IDs after LOAD.
class GoogleCastAudioTrackController {
  GoogleCastAudioTrackController({
    required GoogleCastMessageTransport transport,
    required int mediaSessionId,
    Duration timeout = const Duration(seconds: 8),
  }) : _transport = transport,
       _mediaSessionId = mediaSessionId,
       _timeout = timeout;

  final GoogleCastMessageTransport _transport;
  final int _mediaSessionId;
  final Duration _timeout;
  int _requestId = 1;
  bool _closed = false;

  /// [activeTrackIds] must include every track that should remain active,
  /// including any currently selected subtitle track.
  Future<void> selectAudioTrack({
    required int audioTrackId,
    List<int> activeTrackIds = const <int>[],
  }) async {
    _ensureOpen();
    if (audioTrackId <= 0) {
      throw ArgumentError.value(audioTrackId, 'audioTrackId');
    }
    final ids = <int>{...activeTrackIds, audioTrackId};
    if (ids.any((id) => id <= 0)) {
      throw ArgumentError.value(activeTrackIds, 'activeTrackIds');
    }
    await _transport.request(
      namespace: GoogleCastAdvancedSession.mediaNamespace,
      timeout: _timeout,
      message: <String, Object?>{
        'type': 'EDIT_TRACKS_INFO',
        'mediaSessionId': _mediaSessionId,
        'activeTrackIds': ids.toList(growable: false),
        'requestId': _requestId++,
      },
    );
  }

  Future<void> close() async {
    _closed = true;
  }

  void _ensureOpen() {
    if (_closed) throw StateError('Google Cast audio controller is closed');
  }
}

/// Playback-rate control using the Cast SET_PLAYBACK_RATE media message.
/// Receiver support is discoverable through MediaStatus.supportedMediaCommands;
/// callers should check the PLAYBACK_RATE command bit before offering this.
class GoogleCastPlaybackRateController {
  GoogleCastPlaybackRateController({
    required GoogleCastMessageTransport transport,
    required int mediaSessionId,
    Duration timeout = const Duration(seconds: 8),
  }) : _transport = transport,
       _mediaSessionId = mediaSessionId,
       _timeout = timeout;

  final GoogleCastMessageTransport _transport;
  final int _mediaSessionId;
  final Duration _timeout;
  int _requestId = 1;
  bool _closed = false;

  Future<void> setRate(double rate) async {
    _ensureOpen();
    if (!rate.isFinite || rate <= 0 || rate > 4) {
      throw ArgumentError.value(
        rate,
        'rate',
        'Expected a finite rate > 0 and <= 4',
      );
    }
    await _transport.request(
      namespace: GoogleCastAdvancedSession.mediaNamespace,
      timeout: _timeout,
      message: <String, Object?>{
        'type': 'SET_PLAYBACK_RATE',
        'mediaSessionId': _mediaSessionId,
        'playbackRate': rate,
        'requestId': _requestId++,
      },
    );
  }

  Future<void> close() async {
    _closed = true;
  }

  void _ensureOpen() {
    if (_closed)
      throw StateError('Google Cast playback-rate controller is closed');
  }
}
