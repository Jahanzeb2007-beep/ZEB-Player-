/// Shared types of the Chromecast module (Part 5). Pure Dart: no Flutter, no plugins.

enum CastPhase { idle, connecting, connected, error }

enum CastPlayerState { idle, loading, buffering, playing, paused }

/// What went wrong, as a short code. The UI turns the code into text (en / ur / hi).
enum CastError { none, permission, noWifi, timeout, lost, unsupported, notFile, generic }

class CastException implements Exception {
  CastException(this.code, [this.detail = '']);
  final String code;
  final String detail;
  @override
  String toString() => 'CastException($code${detail.isEmpty ? '' : ': $detail'})';
}

class CastDevice {
  const CastDevice({
    required this.id,
    required this.name,
    required this.host,
    this.port = 8009,
    this.model = '',
    this.videoOut = true,
    this.manual = false,
  });

  /// Stable id from the device (mDNS "id" record), or the address for manual entries.
  final String id;

  /// Friendly name the owner gave the TV in the Google Home app ("fn" record).
  final String name;
  final String host;
  final int port;

  /// Model text ("md" record), e.g. "Chromecast", "Google TV Streamer", "Mi TV".
  final String model;

  /// false = speaker / audio-only receiver (capability bit 1 missing).
  final bool videoOut;

  /// Added by typing the address (when the router blocks discovery).
  final bool manual;

  bool get isAudioOnly => !videoOut;

  @override
  bool operator ==(Object o) => o is CastDevice && o.id == id && o.host == host && o.port == port;
  @override
  int get hashCode => Object.hash(id, host, port);
  @override
  String toString() => 'CastDevice($name @ $host:$port)';
}

class CastMediaStatus {
  const CastMediaStatus({
    this.state = CastPlayerState.idle,
    this.positionMs = 0,
    this.durationMs = 0,
    this.idleReason = '',
    this.mediaSessionId,
    required this.at,
  });

  final CastPlayerState state;
  final int positionMs;
  final int durationMs;

  /// "FINISHED", "ERROR", "CANCELLED", "INTERRUPTED" or empty.
  final String idleReason;
  final int? mediaSessionId;

  /// When this status arrived (used to move the position bar between updates).
  final DateTime at;

  static CastMediaStatus empty() => CastMediaStatus(at: DateTime.now());
}

enum CastEventType { media, volume, closed, loadFailed }

class CastEvent {
  const CastEvent.media(this.media)
      : type = CastEventType.media,
        volume = null,
        muted = null,
        message = '';
  const CastEvent.volume(this.volume, this.muted)
      : type = CastEventType.volume,
        media = null,
        message = '';
  const CastEvent.closed(this.message)
      : type = CastEventType.closed,
        media = null,
        volume = null,
        muted = null;
  const CastEvent.loadFailed(this.message)
      : type = CastEventType.loadFailed,
        media = null,
        volume = null,
        muted = null;

  final CastEventType type;
  final CastMediaStatus? media;
  final double? volume;
  final bool? muted;
  final String message;
}
