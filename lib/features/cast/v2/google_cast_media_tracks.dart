import 'google_cast_advanced.dart';

/// One audio or text track supplied in a Cast LOAD request.
class GoogleCastLoadTrack {
  const GoogleCastLoadTrack({
    required this.trackId,
    required this.type,
    required this.contentId,
    required this.contentType,
    this.language = 'und',
    this.name,
    this.subtype,
  });

  final int trackId;
  final String type;
  final String contentId;
  final String contentType;
  final String language;
  final String? name;
  final String? subtype;

  Map<String, Object?> toJson() {
    if (trackId <= 0) throw ArgumentError.value(trackId, 'trackId');
    if (type != 'AUDIO' && type != 'TEXT') {
      throw ArgumentError.value(
        type,
        'type',
        'Only AUDIO and TEXT are supported',
      );
    }
    if (contentId.trim().isEmpty || contentType.trim().isEmpty) {
      throw ArgumentError(
        'Track content ID and content type must not be empty',
      );
    }
    return <String, Object?>{
      'trackId': trackId,
      'type': type,
      'trackContentId': contentId,
      'trackContentType': contentType,
      'language': language,
      if (name != null) 'name': name,
      if (subtype != null) 'subtype': subtype,
    };
  }
}

/// LOAD helper that includes audio/text track metadata from the beginning.
/// Use unique IDs across audio and text tracks.
class GoogleCastTrackedMediaLoader {
  GoogleCastTrackedMediaLoader({
    required GoogleCastMessageTransport transport,
    Duration timeout = const Duration(seconds: 8),
  }) : _transport = transport,
       _timeout = timeout;

  final GoogleCastMessageTransport _transport;
  final Duration _timeout;
  int _requestId = 1;

  Future<Map<String, Object?>> load({
    required GoogleCastMedia media,
    required int applicationSessionId,
    required List<GoogleCastLoadTrack> tracks,
    List<int> activeTrackIds = const <int>[],
    double startTimeSeconds = 0,
    bool autoplay = true,
  }) async {
    if (applicationSessionId <= 0) {
      throw ArgumentError.value(applicationSessionId, 'applicationSessionId');
    }
    if (!startTimeSeconds.isFinite || startTimeSeconds < 0) {
      throw ArgumentError.value(startTimeSeconds, 'startTimeSeconds');
    }
    final ids = tracks.map((track) => track.trackId).toList(growable: false);
    if (ids.toSet().length != ids.length) {
      throw ArgumentError('Track IDs must be unique across all track types');
    }
    final active = activeTrackIds.toSet();
    if (active.length != activeTrackIds.length ||
        active.any((id) => !ids.contains(id))) {
      throw ArgumentError.value(activeTrackIds, 'activeTrackIds');
    }
    final trackJson = tracks
        .map((track) => track.toJson())
        .toList(growable: false);
    final message = <String, Object?>{
      'type': 'LOAD',
      'requestId': _requestId++,
      'autoplay': autoplay,
      'currentTime': startTimeSeconds,
      'media': <String, Object?>{
        ...media.toJson(),
        if (trackJson.isNotEmpty) 'tracks': trackJson,
      },
      if (active.isNotEmpty) 'activeTrackIds': active.toList(growable: false),
    };
    return _transport.request(
      namespace: GoogleCastAdvancedSession.mediaNamespace,
      timeout: _timeout,
      message: message,
    );
  }
}

/// Bit values for common Cast MediaStatus supportedMediaCommands.
class GoogleCastMediaCommand {
  GoogleCastMediaCommand._();

  static const int pause = 1 << 1;
  static const int seek = 1 << 2;
  static const int streamVolume = 1 << 3;
  static const int streamMute = 1 << 4;
  static const int skipForward = 1 << 5;
  static const int skipBackward = 1 << 6;
  static const int queueNext = 1 << 7;
  static const int queuePrevious = 1 << 8;
  static const int playbackRate = 1 << 13;

  static bool supports(int supportedMediaCommands, int command) =>
      (supportedMediaCommands & command) == command;
}
