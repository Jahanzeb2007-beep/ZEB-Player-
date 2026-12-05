import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'cast_link.dart';
import 'cast_models.dart';
import 'cast_proto.dart';
import '../../core/stability/ignored_error.dart';

/// One connection to one Chromecast (Cast v2 protocol over TLS, port 8009).
/// Written in pure Dart, so it works on Android 5+ with no Google Play services.
/// Uses Google's "Default Media Receiver" (app CC1AD845), the same one every cast-capable
/// player app uses for ordinary video / audio files.
class CastSession implements CastLink {
  CastSession(this.device);

  static const receiverApp = 'CC1AD845';
  static const _nsConn = 'urn:x-cast:com.google.cast.tp.connection';
  static const _nsHb = 'urn:x-cast:com.google.cast.tp.heartbeat';
  static const _nsRecv = 'urn:x-cast:com.google.cast.receiver';
  static const _nsMedia = 'urn:x-cast:com.google.cast.media';
  static const _me = 'sender-zeb';

  final CastDevice device;
  SecureSocket? _sock;
  final _reader = CastFrameReader();
  final _pending = <int, Completer<Map<String, dynamic>>>{};
  final _events = StreamController<CastEvent>.broadcast();
  int _reqId = 0;
  Timer? _hb, _watch;
  DateTime _lastRx = DateTime.now();
  String? _transportId, _sessionId;
  int? _mediaSessionId;
  bool _closed = false, _ready = false;

  @override
  Stream<CastEvent> get events => _events.stream;
  @override
  bool get isOpen => !_closed && _ready;

  /// Id of the media the TV is playing now (null until the TV has reported it, or after a new load).
  int? get mediaSessionId => _mediaSessionId;

  /// Sends one raw Cast message and returns the TV's answer. Used by the Cast v2 helpers
  /// (playback speed, audio track, volume). Receiver / connection messages go to the receiver,
  /// everything else (media) goes to the running receiver app.
  Future<Map<String, dynamic>> rawRequest(
    String namespace,
    Map<String, dynamic> message, {
    Duration timeout = const Duration(seconds: 8),
  }) {
    if (!isOpen) return Future.error(CastException('lost', 'not connected'));
    final toReceiver =
        namespace == _nsRecv || namespace == _nsConn || namespace == _nsHb;
    return _request(
      namespace,
      message,
      dest: toReceiver ? 'receiver-0' : _transportId,
      timeout: timeout,
    );
  }

  /// True only for loopback, link-local and private (LAN) addresses.
  static bool _isLocalNetworkHost(String host) {
    final ip = InternetAddress.tryParse(host);
    if (ip == null)
      return false; // a host name is not trusted: no way to know where it points
    if (ip.isLoopback || ip.isLinkLocal) return true;
    final b = ip.rawAddress;
    if (ip.type == InternetAddressType.IPv4) {
      return b[0] == 10 ||
          (b[0] == 172 && b[1] >= 16 && b[1] <= 31) ||
          (b[0] == 192 && b[1] == 168);
    }
    return b.isNotEmpty && (b[0] & 0xFE) == 0xFC; // IPv6 unique-local fc00::/7
  }

  // ------------------------------------------------------------- connect

  /// Opens the socket, joins (or starts) the receiver app. Throws [CastException].
  @override
  Future<void> connect() async {
    try {
      await _connect();
    } on Object catch (_) {
      _teardown(); // never leave a half-open socket behind
      rethrow;
    }
  }

  Future<void> _connect() async {
    try {
      _sock = await SecureSocket.connect(
        device.host,
        device.port,
        // Cast devices use their own certificate; there is no public CA to check. So a bad certificate is
        // accepted ONLY when the device is on the local network. Any other address is refused.
        onBadCertificate: (_) => _isLocalNetworkHost(device.host),
        timeout: const Duration(seconds: 6),
      );
    } on TimeoutException {
      throw CastException('timeout', 'connect');
    } on Object catch (e) {
      throw CastException('lost', '$e');
    }
    try {
      _sock!.setOption(SocketOption.tcpNoDelay, true);
    } on Object catch (caught) {
      ignoredError('cast_session._connect', caught);
    }
    _lastRx = DateTime.now();
    _sock!.listen(
      _onData,
      onError: (_) => _fail('socket error'),
      onDone: () => _fail('socket closed'),
      cancelOnError: true,
    );
    _send(_nsConn, {'type': 'CONNECT'}, dest: 'receiver-0');
    _hb = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _send(_nsHb, {'type': 'PING'}, dest: 'receiver-0'),
    );
    _watch = Timer.periodic(const Duration(seconds: 3), (_) {
      if (DateTime.now().difference(_lastRx) > const Duration(seconds: 16))
        _fail('no answer');
    });

    var status = await _request(_nsRecv, {
      'type': 'GET_STATUS',
    }, dest: 'receiver-0');
    var app = _findApp(status);
    if (app == null) {
      await _request(
        _nsRecv,
        {'type': 'LAUNCH', 'appId': receiverApp},
        dest: 'receiver-0',
        timeout: const Duration(seconds: 15),
      );
      for (var i = 0; i < 12 && app == null; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
        status = await _request(_nsRecv, {
          'type': 'GET_STATUS',
        }, dest: 'receiver-0');
        app = _findApp(status);
      }
    }
    if (app == null) {
      throw CastException('timeout', 'receiver app did not start');
    }
    _transportId = app['transportId'] as String;
    _sessionId = app['sessionId'] as String?;
    _send(_nsConn, {'type': 'CONNECT'}, dest: _transportId);
    _ready = true;
    _emitVolume(status);
    // Ask what is playing already (useful when joining again after a Wi-Fi drop).
    unawaited(
      _request(_nsMedia, {
        'type': 'GET_STATUS',
      }, dest: _transportId).then((_) {}, onError: (_) {}),
    );
  }

  Map<String, dynamic>? _findApp(Map<String, dynamic> status) {
    final apps = (status['status'] is Map
        ? (status['status'] as Map)['applications']
        : null);
    if (apps is! List) return null;
    for (final a in apps) {
      if (a is Map && a['appId'] == receiverApp && a['transportId'] is String)
        return a.cast<String, dynamic>();
    }
    return null;
  }

  // ------------------------------------------------------------- commands

  @override
  Future<void> load({
    required String url,
    required String contentType,
    String? title,
    String streamType = 'BUFFERED',
    double startSec = 0,
    String? subtitleUrl,
    String subtitleLang = 'und',
    bool subtitleOn = true,
    CastSubStyle? subtitleStyle,
  }) async {
    final media = <String, dynamic>{
      'contentId': url,
      'streamType': streamType,
      'contentType': contentType,
      if (title != null && title.isNotEmpty)
        'metadata': {'metadataType': 0, 'title': title},
      if (subtitleUrl != null)
        'tracks': [
          {
            'trackId': 1,
            'type': 'TEXT',
            'trackContentId': subtitleUrl,
            'trackContentType': 'text/vtt',
            'subtype': 'SUBTITLES',
            'name': 'Subtitles',
            'language': subtitleLang,
          },
        ],
      if (subtitleUrl != null && subtitleStyle != null)
        'textTrackStyle': subtitleStyle.toJson(),
    };
    _mediaSessionId = null;
    await _request(
      _nsMedia,
      {
        'type': 'LOAD',
        'sessionId': _sessionId,
        'media': media,
        'autoplay': true,
        'currentTime': startSec,
        'activeTrackIds': (subtitleUrl != null && subtitleOn) ? [1] : <int>[],
      },
      dest: _transportId,
      timeout: const Duration(seconds: 30),
    );
  }

  @override
  Future<void> play() => _mediaCmd('PLAY');
  @override
  Future<void> pause() => _mediaCmd('PAUSE');
  @override
  Future<void> seek(Duration to) =>
      _mediaCmd('SEEK', {'currentTime': to.inMilliseconds / 1000.0});

  /// Subtitle track (id 1) on / off. Any audio track the owner picked stays selected.
  @override
  Future<void> setSubtitles(bool on) => _mediaCmd('EDIT_TRACKS_INFO', {
    'activeTrackIds': [..._audioActive, if (on) 1],
  });

  /// Playback speed on the TV. A TV that cannot do it answers with an error (shown as such).
  Future<void> setRate(double rate) =>
      _mediaCmd('SET_PLAYBACK_RATE', {'playbackRate': rate});

  /// Subtitle size / colour / background on the TV, applied at once.
  Future<void> setSubtitleStyle(CastSubStyle style) =>
      _mediaCmd('EDIT_TRACKS_INFO', {'textTrackStyle': style.toJson()});

  /// Switches the audio track (ids come from the TV's own track list).
  Future<void> setAudioTrack(int trackId, {required bool subtitlesOn}) =>
      _mediaCmd('EDIT_TRACKS_INFO', {
        'activeTrackIds': [trackId, if (subtitlesOn) 1],
      });

  List<int> _audioActive = const [];

  @override
  Future<void> setVolume(double level) => _request(_nsRecv, {
    'type': 'SET_VOLUME',
    'volume': {'level': level.clamp(0.0, 1.0)},
  }, dest: 'receiver-0');
  @override
  Future<void> setMuted(bool muted) => _request(_nsRecv, {
    'type': 'SET_VOLUME',
    'volume': {'muted': muted},
  }, dest: 'receiver-0');

  Future<void> _mediaCmd(String type, [Map<String, dynamic> extra = const {}]) {
    final id = _mediaSessionId;
    if (id == null)
      return Future.error(CastException('generic', 'no media session'));
    return _request(_nsMedia, {
      'type': type,
      'mediaSessionId': id,
      ...extra,
    }, dest: _transportId);
  }

  /// Ends the connection. [stopApp] also closes the receiver app, so the TV goes back to its home.
  @override
  Future<void> close({bool stopApp = false}) async {
    if (_closed) return;
    if (stopApp && _sessionId != null) {
      _send(_nsRecv, {
        'type': 'STOP',
        'sessionId': _sessionId,
        'requestId': ++_reqId,
      }, dest: 'receiver-0');
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    _teardown();
  }

  // ------------------------------------------------------------- plumbing

  Future<Map<String, dynamic>> _request(
    String ns,
    Map<String, dynamic> payload, {
    String? dest,
    Duration timeout = const Duration(seconds: 8),
  }) {
    if (_closed) return Future.error(CastException('lost', 'closed'));
    final id = ++_reqId;
    final c = Completer<Map<String, dynamic>>();
    _pending[id] = c;
    _send(ns, {...payload, 'requestId': id}, dest: dest);
    return c.future.timeout(
      timeout,
      onTimeout: () {
        _pending.remove(id);
        throw CastException('timeout', '${payload['type']}');
      },
    );
  }

  void _send(String ns, Map<String, dynamic> payload, {String? dest}) {
    final s = _sock;
    if (s == null || _closed) return;
    try {
      s.add(
        CastProto.encodeFrame(
          CastMessage(
            source: _me,
            destination: dest ?? 'receiver-0',
            namespace: ns,
            payload: jsonEncode(payload),
          ),
        ),
      );
    } on Object catch (_) {
      _fail('write failed');
    }
  }

  void _onData(Uint8List chunk) {
    _lastRx = DateTime.now();
    try {
      for (final f in _reader.add(chunk)) {
        final m = CastProto.decode(f);
        if (m != null) _handle(m);
      }
    } on FormatException {
      _fail('bad data');
    }
  }

  void _handle(CastMessage m) {
    Map<String, dynamic> j;
    try {
      final d = jsonDecode(m.payload);
      if (d is! Map) return;
      j = d.cast<String, dynamic>();
    } on Object catch (_) {
      return;
    }
    final type = j['type'] as String? ?? '';
    if (m.namespace == _nsHb) {
      if (type == 'PING') _send(_nsHb, {'type': 'PONG'}, dest: m.source);
      return;
    }
    if (m.namespace == _nsConn && type == 'CLOSE') {
      _fail('receiver closed');
      return;
    }
    const failTypes = {
      'LOAD_FAILED',
      'LOAD_CANCELLED',
      'INVALID_REQUEST',
      'INVALID_PLAYER_STATE',
    };
    final rid = j['requestId'];
    if (rid is int && rid != 0) {
      final c = _pending.remove(rid);
      if (c != null && !c.isCompleted) {
        if (failTypes.contains(type)) {
          c.completeError(CastException('unsupported', type));
          if (type == 'LOAD_FAILED' || type == 'LOAD_CANCELLED')
            _events.add(CastEvent.loadFailed(type));
        } else {
          c.complete(j);
        }
      }
    } else if (failTypes.contains(type)) {
      _events.add(CastEvent.loadFailed(type));
    }
    if (type == 'RECEIVER_STATUS') {
      _emitVolume(j);
      if (_ready && _findApp(j) == null) _fail('app closed on TV');
    } else if (type == 'MEDIA_STATUS') {
      final list = j['status'];
      if (list is List && list.isNotEmpty && list.first is Map)
        _emitMedia((list.first as Map).cast<String, dynamic>());
    }
  }

  void _emitVolume(Map<String, dynamic> j) {
    final st = j['status'];
    final v = st is Map ? st['volume'] : null;
    if (v is Map)
      _events.add(
        CastEvent.volume((v['level'] as num?)?.toDouble(), v['muted'] as bool?),
      );
  }

  void _emitMedia(Map<String, dynamic> s) {
    _mediaSessionId = (s['mediaSessionId'] as num?)?.toInt() ?? _mediaSessionId;
    final reason = (s['idleReason'] as String?) ?? '';
    final state = switch (s['playerState']) {
      'PLAYING' => CastPlayerState.playing,
      'PAUSED' => CastPlayerState.paused,
      'BUFFERING' => CastPlayerState.buffering,
      'LOADING' => CastPlayerState.loading,
      _ => CastPlayerState.idle,
    };
    final media = s['media'];
    final dur = media is Map ? (media['duration'] as num?)?.toDouble() : null;
    final audio = <CastTrack>[];
    if (media is Map && media['tracks'] is List) {
      for (final t in media['tracks'] as List) {
        if (t is Map && t['type'] == 'AUDIO' && t['trackId'] is num) {
          audio.add(
            CastTrack(
              id: (t['trackId'] as num).toInt(),
              type: 'AUDIO',
              name: (t['name'] as String?) ?? '',
              language: (t['language'] as String?) ?? '',
            ),
          );
        }
      }
    }
    final active = <int>[
      if (s['activeTrackIds'] is List)
        for (final v in s['activeTrackIds'] as List)
          if (v is num) v.toInt(),
    ];
    _audioActive = [
      for (final t in audio)
        if (active.contains(t.id)) t.id,
    ];
    _events.add(
      CastEvent.media(
        CastMediaStatus(
          state: state,
          positionMs: (((s['currentTime'] as num?)?.toDouble() ?? 0) * 1000)
              .round(),
          durationMs: dur != null ? (dur * 1000).round() : 0,
          idleReason: reason,
          mediaSessionId: _mediaSessionId,
          audioTracks: audio,
          activeTrackIds: active,
          at: DateTime.now(),
        ),
      ),
    );
  }

  void _fail(String why) {
    if (_closed) return;
    _teardown();
    if (!_events.isClosed) _events.add(CastEvent.closed(why));
  }

  void _teardown() {
    _closed = true;
    _ready = false;
    _hb?.cancel();
    _watch?.cancel();
    for (final c in _pending.values) {
      if (!c.isCompleted) c.completeError(CastException('lost', 'closed'));
    }
    _pending.clear();
    try {
      _sock?.destroy();
    } on Object catch (caught) {
      ignoredError('cast_session._teardown', caught);
    }
    _sock = null;
  }

  @override
  Future<void> dispose() async {
    _teardown();
    await _events.close();
  }
}
