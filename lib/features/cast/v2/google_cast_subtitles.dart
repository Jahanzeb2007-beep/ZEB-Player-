import 'dart:async';

import 'google_cast_advanced.dart';

/// A text track already reachable by the Cast receiver over HTTP(S).
/// The app is responsible for serving local subtitle files through its existing
/// media server; this class never opens a socket or exposes a local file path.
class GoogleCastTextTrack {
  const GoogleCastTextTrack({
    required this.trackId,
    required this.contentId,
    this.contentType = 'text/vtt',
    this.language = 'und',
    this.name = 'Subtitles',
    this.subtype = 'SUBTITLES',
  });

  final int trackId;
  final String contentId;
  final String contentType;
  final String language;
  final String name;
  final String subtype;

  Map<String, Object?> toJson() => <String, Object?>{
        'trackId': trackId,
        'type': 'TEXT',
        'trackContentId': contentId,
        'trackContentType': contentType,
        'subtype': subtype,
        'name': name,
        'language': language,
      };
}

/// TextTrackStyle values supported by the Cast receiver protocol.
class GoogleCastTextStyle {
  const GoogleCastTextStyle({
    this.foregroundColor,
    this.backgroundColor,
    this.edgeType,
    this.edgeColor,
    this.fontScale = 1.0,
    this.fontFamily,
    this.fontStyle,
  });

  /// Cast RGBA colour string, for example #FFFFFFFF.
  final String? foregroundColor;
  final String? backgroundColor;
  final String? edgeType;
  final String? edgeColor;
  final double fontScale;
  final String? fontFamily;
  final String? fontStyle;

  Map<String, Object?> toJson() {
    if (!fontScale.isFinite || fontScale <= 0) {
      throw ArgumentError.value(fontScale, 'fontScale');
    }
    final result = <String, Object?>{'fontScale': fontScale};
    _addColour(result, 'foregroundColor', foregroundColor);
    _addColour(result, 'backgroundColor', backgroundColor);
    _addColour(result, 'edgeColor', edgeColor);
    if (edgeType != null) result['edgeType'] = edgeType;
    if (fontFamily != null) result['fontFamily'] = fontFamily;
    if (fontStyle != null) result['fontStyle'] = fontStyle;
    return result;
  }

  static void _addColour(
    Map<String, Object?> target,
    String key,
    String? value,
  ) {
    if (value == null) return;
    if (!RegExp(r'^#[0-9A-Fa-f]{8}$').hasMatch(value)) {
      throw ArgumentError.value(value, key, 'Expected #RRGGBBAA');
    }
    target[key] = <String, Object?>{'color': value.toUpperCase()};
  }
}

/// Controls Cast text tracks on an existing media session.
/// Delay is deliberately not exposed as a Cast TextTrackStyle property:
/// Cast has no standard subtitle-delay field in EDIT_TRACKS_INFO.
class GoogleCastSubtitleController {
  GoogleCastSubtitleController({
    required GoogleCastMessageTransport transport,
    required int mediaSessionId,
    Duration timeout = const Duration(seconds: 8),
  })  : _transport = transport,
        _mediaSessionId = mediaSessionId,
        _timeout = timeout;

  final GoogleCastMessageTransport _transport;
  final int _mediaSessionId;
  final Duration _timeout;
  int _requestId = 1;
  bool _closed = false;

  Future<void> setTracks(List<GoogleCastTextTrack> tracks) async {
    _ensureOpen();
    final ids = <int>{};
    for (final track in tracks) {
      if (track.trackId <= 0 ||
          track.contentId.trim().isEmpty ||
          !ids.add(track.trackId)) {
        throw ArgumentError('Tracks need unique positive IDs and content URLs');
      }
    }
    await _send(<String, Object?>{
      'type': 'EDIT_TRACKS_INFO',
      'tracks': tracks.map((track) => track.toJson()).toList(growable: false),
      'activeTrackIds': tracks.map((track) => track.trackId).toList(growable: false),
    });
  }

  /// Pass an empty list to turn subtitles off.
  Future<void> setActiveTrackIds(List<int> trackIds) async {
    _ensureOpen();
    if (trackIds.any((id) => id <= 0) || trackIds.toSet().length != trackIds.length) {
      throw ArgumentError.value(trackIds, 'trackIds');
    }
    await _send(<String, Object?>{
      'type': 'EDIT_TRACKS_INFO',
      'activeTrackIds': List<int>.unmodifiable(trackIds),
    });
  }

  Future<void> setStyle(GoogleCastTextStyle style) async {
    _ensureOpen();
    await _send(<String, Object?>{
      'type': 'EDIT_TRACKS_INFO',
      'textTrackStyle': style.toJson(),
    });
  }

  Future<void> close() async {
    _closed = true;
  }

  Future<void> _send(Map<String, Object?> fields) async {
    _ensureOpen();
    await _transport.request(
      namespace: GoogleCastAdvancedSession.mediaNamespace,
      timeout: _timeout,
      message: <String, Object?>{
        ...fields,
        'mediaSessionId': _mediaSessionId,
        'requestId': _requestId++,
      },
    );
  }

  void _ensureOpen() {
    if (_closed) throw StateError('Google Cast subtitle controller is closed');
  }
}
