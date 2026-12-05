import 'dart:async';

/// Minimal boundary to the app's existing pure-Dart Cast v2 connection.
/// Implement this with the existing Cast message transport; this file does not
/// open sockets or replace the existing Cast engine.
abstract interface class GoogleCastMessageTransport {
  Future<Map<String, Object?>> request({
    required String namespace,
    required Map<String, Object?> message,
    Duration timeout = const Duration(seconds: 8),
  });
}

class GoogleCastMedia {
  const GoogleCastMedia({
    required this.contentId,
    required this.contentType,
    this.title,
    this.subtitle,
    this.streamType = 'BUFFERED',
    this.durationSeconds,
    this.metadataType = 0,
  });

  final String contentId;
  final String contentType;
  final String? title;
  final String? subtitle;
  final String streamType;
  final double? durationSeconds;
  final int metadataType;

  Map<String, Object?> toJson() {
    final metadata = <String, Object?>{'metadataType': metadataType};
    if (title != null) metadata['title'] = title;
    if (subtitle != null) metadata['subtitle'] = subtitle;
    final media = <String, Object?>{
      'contentId': contentId,
      'contentType': contentType,
      'streamType': streamType,
      'metadata': metadata,
    };
    if (durationSeconds != null) media['duration'] = durationSeconds;
    return media;
  }
}

class GoogleCastStatus {
  const GoogleCastStatus({
    required this.playerState,
    required this.currentTime,
    required this.volume,
    required this.muted,
    this.duration,
    this.mediaSessionId,
  });

  final String playerState;
  final double currentTime;
  final double? duration;
  final double volume;
  final bool muted;
  final int? mediaSessionId;

  bool get isPlaying => playerState == 'PLAYING';
  bool get isPaused => playerState == 'PAUSED';

  factory GoogleCastStatus.fromJson(Map<String, Object?> json) {
    final status =
        (json['status'] as Map?)?.cast<String, Object?>() ?? const {};
    final media =
        (status['media'] as Map?)?.cast<String, Object?>() ?? const {};
    final volume =
        (status['volume'] as Map?)?.cast<String, Object?>() ?? const {};
    final rawTime = status['currentTime'];
    final rawDuration = media['duration'];
    final rawSession = status['mediaSessionId'];
    return GoogleCastStatus(
      playerState: status['playerState'] as String? ?? 'UNKNOWN',
      currentTime: rawTime is num ? rawTime.toDouble() : 0,
      duration: rawDuration is num ? rawDuration.toDouble() : null,
      volume: (volume['level'] as num?)?.toDouble() ?? 1,
      muted: volume['muted'] as bool? ?? false,
      mediaSessionId: rawSession is num ? rawSession.toInt() : null,
    );
  }
}

/// Advanced Default Media Receiver controls over the existing Cast transport.
/// The caller supplies the receiver application session ID after launching or
/// joining the Default Media Receiver (app ID  CC1AD845).
class GoogleCastAdvancedSession {
  GoogleCastAdvancedSession({
    required GoogleCastMessageTransport transport,
    required int mediaSessionId,
    Duration requestTimeout = const Duration(seconds: 8),
  }) : _transport = transport,
       _mediaSessionId = mediaSessionId,
       _requestTimeout = requestTimeout;

  static const String receiverNamespace = 'urn:x-cast:com.google.cast.receiver';
  static const String mediaNamespace = 'urn:x-cast:com.google.cast.media';
  static const String defaultMediaReceiverAppId = 'CC1AD845';

  final GoogleCastMessageTransport _transport;
  final int _mediaSessionId;
  final Duration _requestTimeout;
  int _requestId = 1;
  bool _closed = false;

  Future<void> load(GoogleCastMedia media, {double startTime = 0}) async {
    _ensureOpen();
    if (media.contentId.trim().isEmpty || media.contentType.trim().isEmpty) {
      throw ArgumentError('contentId and contentType must not be empty');
    }
    await _sendMedia('LOAD', <String, Object?>{
      'autoplay': true,
      'currentTime': startTime < 0 ? 0 : startTime,
      'media': media.toJson(),
    });
  }

  Future<void> play() => _sendMedia('PLAY');
  Future<void> pause() => _sendMedia('PAUSE');
  Future<void> stop() => _sendMedia('STOP');

  Future<void> seek(Duration position) async {
    final seconds = position.inMilliseconds / 1000;
    await _sendMedia('SEEK', <String, Object?>{
      'currentTime': seconds < 0 ? 0.0 : seconds,
      'resumeState': 'PLAYBACK_START',
    });
  }

  Future<void> setVolume(double level) async {
    _ensureOpen();
    if (!level.isFinite) throw ArgumentError.value(level, 'level');
    final clamped = level.clamp(0.0, 1.0).toDouble();
    await _transport.request(
      namespace: receiverNamespace,
      timeout: _requestTimeout,
      message: <String, Object?>{
        'type': 'SET_VOLUME',
        'volume': <String, Object?>{'level': clamped},
        'requestId': _nextRequestId(),
      },
    );
  }

  Future<void> setMuted(bool muted) async {
    _ensureOpen();
    await _transport.request(
      namespace: receiverNamespace,
      timeout: _requestTimeout,
      message: <String, Object?>{
        'type': 'SET_VOLUME',
        'volume': <String, Object?>{'muted': muted},
        'requestId': _nextRequestId(),
      },
    );
  }

  Future<GoogleCastStatus> getStatus() async {
    _ensureOpen();
    final response = await _transport.request(
      namespace: mediaNamespace,
      timeout: _requestTimeout,
      message: <String, Object?>{
        'type': 'GET_STATUS',
        'mediaSessionId': _mediaSessionId,
        'requestId': _nextRequestId(),
      },
    );
    return GoogleCastStatus.fromJson(response);
  }

  Future<void> close() async {
    _closed = true;
  }

  Future<void> _sendMedia(
    String type, [
    Map<String, Object?> extra = const {},
  ]) async {
    _ensureOpen();
    await _transport.request(
      namespace: mediaNamespace,
      timeout: _requestTimeout,
      message: <String, Object?>{
        'type': type,
        'mediaSessionId': _mediaSessionId,
        'requestId': _nextRequestId(),
        ...extra,
      },
    );
  }

  int _nextRequestId() => _requestId++;

  void _ensureOpen() {
    if (_closed) throw StateError('Google Cast session is closed');
  }
}
