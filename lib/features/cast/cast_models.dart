// Shared types of the Chromecast module (Part 5). Pure Dart: no Flutter, no plugins.

enum CastPhase { idle, connecting, connected, error }

enum CastPlayerState { idle, loading, buffering, playing, paused }

/// What went wrong, as a short code. The UI turns the code into text (en / ur / hi).
enum CastError {
  none,
  permission,
  noWifi,
  timeout,
  lost,
  unsupported,
  notFile,
  generic
}

class CastException implements Exception {
  CastException(this.code, [this.detail = '']);
  final String code;
  final String detail;
  @override
  String toString() =>
      'CastException($code${detail.isEmpty ? '' : ': $detail'})';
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
    this.dlna = false,
    this.kodi = false,
    this.browser = false,
    this.roku = false,
    this.avControlUrl = '',
    this.renderControlUrl = '',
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

  /// A DLNA / UPnP "MediaRenderer" (many TVs and Android boxes that have NO Chromecast
  /// receiver). It plays the video but has no Chromecast-only extras (subtitle style, tracks).
  final bool dlna;

  /// Kodi / LibreELEC / OSMC (open-source media centres): controlled through Kodi's own
  /// JSON-RPC over HTTP. They have no Chromecast.
  final bool kodi;

  /// "Any TV with a web browser": the TV opens a page served by the phone; no protocol,
  /// no app, works on smart TVs, set-top boxes and open-source systems with a browser.
  final bool browser;

  /// A Roku stick, box or TV: controlled through Roku's own HTTP interface (port 8060).
  final bool roku;

  /// Full URLs of the DLNA AVTransport and RenderingControl services (DLNA only).
  final String avControlUrl, renderControlUrl;

  bool get isAudioOnly => !videoOut;

  @override
  bool operator ==(Object other) =>
      other is CastDevice &&
      other.id == id &&
      other.host == host &&
      other.port == port &&
      other.dlna == dlna &&
      other.kodi == kodi &&
      other.browser == browser &&
      other.roku == roku;
  @override
  int get hashCode => Object.hash(id, host, port, dlna, kodi, browser, roku);
  @override
  String toString() => 'CastDevice($name @ $host:$port)';
}

/// An audio or text track the TV reports for the playing media.
class CastTrack {
  const CastTrack(
      {required this.id,
      required this.type,
      this.name = '',
      this.language = ''});
  final int id;

  /// "AUDIO", "TEXT" or "VIDEO".
  final String type;
  final String name, language;

  String get label {
    final n = name.trim();
    final l = language.trim();
    if (n.isNotEmpty &&
        l.isNotEmpty &&
        !n.toLowerCase().contains(l.toLowerCase())) return '$n ($l)';
    if (n.isNotEmpty) return n;
    return l.isNotEmpty ? l : 'Track $id';
  }
}

/// How subtitles look on the TV (Chromecast only). Colours are 0xRRGGBB.
class CastSubStyle {
  const CastSubStyle(
      {this.scale = 1.0,
      this.textColor = 0xFFFFFF,
      this.bgColor = 0x000000,
      this.bgOpacity = 0.55});
  final double scale;
  final int textColor;
  final int bgColor;

  /// 0 = no background box, 1 = solid.
  final double bgOpacity;

  CastSubStyle copyWith(
          {double? scale, int? textColor, int? bgColor, double? bgOpacity}) =>
      CastSubStyle(
        scale: scale ?? this.scale,
        textColor: textColor ?? this.textColor,
        bgColor: bgColor ?? this.bgColor,
        bgOpacity: bgOpacity ?? this.bgOpacity,
      );

  static String _hex(int rgb, int alpha) =>
      '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}${alpha.toRadixString(16).padLeft(2, '0').toUpperCase()}';

  /// The `textTrackStyle` object of the Cast protocol.
  Map<String, dynamic> toJson() => {
        'foregroundColor': _hex(textColor, 255),
        'backgroundColor':
            _hex(bgColor, (bgOpacity.clamp(0.0, 1.0) * 255).round()),
        'edgeType': bgOpacity < 0.2 ? 'OUTLINE' : 'NONE',
        'edgeColor': '#000000FF',
        'fontScale': scale.clamp(0.5, 2.5),
        'windowType': 'NONE',
      };
}

class CastMediaStatus {
  const CastMediaStatus({
    this.state = CastPlayerState.idle,
    this.positionMs = 0,
    this.durationMs = 0,
    this.idleReason = '',
    this.mediaSessionId,
    this.audioTracks = const [],
    this.activeTrackIds = const [],
    required this.at,
  });

  /// Audio tracks the TV says it can switch between (often empty for plain files).
  final List<CastTrack> audioTracks;
  final List<int> activeTrackIds;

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
