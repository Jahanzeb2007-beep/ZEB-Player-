import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'cast_link.dart';
import 'cast_models.dart';
import '../../core/stability/ignored_error.dart';

/// One connection to Kodi / LibreELEC / OSMC (open-source media centres, no Chromecast).
/// Uses Kodi's own JSON-RPC over HTTP (Settings > Services > Control > "Allow remote control
/// via HTTP" must be on; default port 8080). Pure Dart. Kodi plays the video from the phone's
/// small file server, so nothing is installed on the TV box.
class KodiSession implements CastLink {
  KodiSession(this.device);

  final CastDevice device;
  final _events = StreamController<CastEvent>.broadcast();
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5);
  Timer? _poll;
  bool _closed = false, _ready = false, _busy = false;
  int _fails = 0, _id = 0;
  DateTime _loadedAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _posMs = 0, _durMs = 0;
  bool _hadMedia = false;

  @override
  Stream<CastEvent> get events => _events.stream;
  @override
  bool get isOpen => !_closed && _ready;

  Uri get _endpoint => Uri(
    scheme: 'http',
    host: device.host,
    port: device.port,
    path: '/jsonrpc',
  );

  @override
  Future<void> connect() async {
    try {
      final r = await _rpc('JSONRPC.Ping');
      if (r != 'pong') throw CastException('lost', 'not Kodi');
    } on CastException {
      _teardown();
      rethrow;
    }
    _ready = true;
    _poll = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    unawaited(_readVolume());
  }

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
    _hadMedia = false;
    _loadedAt = DateTime.now();
    _emit(CastPlayerState.loading, 0, 0);
    await _rpc('Player.Open', {
      'item': {'file': url},
    });
    // Kodi needs a moment before the player exists.
    int? pid;
    for (var i = 0; i < 12 && pid == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (_closed) return;
      pid = await _activePlayer();
    }
    if (pid == null) return;
    if (subtitleUrl != null) {
      try {
        await _rpc('Player.AddSubtitle', {
          'playerid': pid,
          'subtitle': subtitleUrl,
        });
        await _rpc('Player.SetSubtitle', {
          'playerid': pid,
          'subtitle': subtitleOn ? 'on' : 'off',
        });
      } on Object catch (_) {
        // an older Kodi has no AddSubtitle: the video still plays
      }
    }
    if (startSec > 2) {
      try {
        await seek(Duration(milliseconds: (startSec * 1000).round()));
      } on Object catch (caught) {
        ignoredError('kodi_session.load', caught);
      }
    }
  }

  @override
  Future<void> play() => _playPause(true);
  @override
  Future<void> pause() => _playPause(false);

  Future<void> _playPause(bool play) async {
    final pid = await _activePlayer();
    if (pid == null) return;
    await _rpc('Player.PlayPause', {'playerid': pid, 'play': play});
  }

  @override
  Future<void> seek(Duration to) async {
    final pid = await _activePlayer();
    if (pid == null) return;
    await _rpc('Player.Seek', {
      'playerid': pid,
      'value': {'time': timeJson(to)},
    });
  }

  @override
  Future<void> setSubtitles(bool on) async {
    final pid = await _activePlayer();
    if (pid == null) return;
    await _rpc('Player.SetSubtitle', {
      'playerid': pid,
      'subtitle': on ? 'on' : 'off',
    });
  }

  @override
  Future<void> setVolume(double level) async {
    await _rpc('Application.SetVolume', {
      'volume': (level.clamp(0.0, 1.0) * 100).round(),
    });
  }

  @override
  Future<void> setMuted(bool muted) async {
    await _rpc('Application.SetMute', {'mute': muted});
  }

  Future<void> _readVolume() async {
    try {
      final r = await _rpc('Application.GetProperties', {
        'properties': ['volume', 'muted'],
      });
      if (r is Map && r['volume'] is num && !_events.isClosed) {
        _events.add(
          CastEvent.volume((r['volume'] as num) / 100.0, r['muted'] as bool?),
        );
      }
    } on Object catch (caught) {
      ignoredError('kodi_session._readVolume', caught);
    }
  }

  @override
  Future<void> close({bool stopApp = false}) async {
    if (_closed) return;
    if (stopApp) {
      try {
        final pid = await _activePlayer();
        if (pid != null)
          await _rpc('Player.Stop', {
            'playerid': pid,
          }).timeout(const Duration(seconds: 2));
      } on Object catch (caught) {
        ignoredError('kodi_session.close', caught);
      }
    }
    _teardown();
  }

  // ------------------------------------------------------------- polling

  Future<int?> _activePlayer() async {
    final r = await _rpc('Player.GetActivePlayers');
    if (r is List && r.isNotEmpty && r.first is Map) {
      for (final p in r) {
        if (p is Map && p['type'] == 'video' && p['playerid'] is num)
          return (p['playerid'] as num).toInt();
      }
      final first = r.first as Map;
      if (first['playerid'] is num) return (first['playerid'] as num).toInt();
    }
    return null;
  }

  Future<void> _tick() async {
    if (_closed || _busy) return;
    _busy = true;
    try {
      final pid = await _activePlayer();
      _fails = 0;
      if (pid == null) {
        // Nothing playing. Right after a load that is still "starting"; later it is "stopped".
        var state = CastPlayerState.idle;
        var reason = '';
        if (!_hadMedia &&
            DateTime.now().difference(_loadedAt) <
                const Duration(seconds: 10)) {
          state = CastPlayerState.loading;
        } else if (_hadMedia && _durMs > 0 && _posMs >= _durMs - 4000) {
          reason = 'FINISHED';
        }
        _emit(state, _posMs, _durMs, reason);
        return;
      }
      final r = await _rpc('Player.GetProperties', {
        'playerid': pid,
        'properties': ['time', 'totalTime', 'speed'],
      });
      if (r is Map) {
        _posMs = parseTimeJson(r['time']) ?? _posMs;
        final d = parseTimeJson(r['totalTime']);
        if (d != null && d > 0) _durMs = d;
        final speed = (r['speed'] as num?) ?? 1;
        _hadMedia = true;
        _emit(
          speed == 0 ? CastPlayerState.paused : CastPlayerState.playing,
          _posMs,
          _durMs,
        );
      }
    } on Object catch (_) {
      if (++_fails >= 5) _fail('no answer');
    } finally {
      _busy = false;
    }
  }

  void _emit(CastPlayerState s, int pos, int dur, [String reason = '']) {
    if (_events.isClosed) return;
    _events.add(
      CastEvent.media(
        CastMediaStatus(
          state: s,
          positionMs: pos,
          durationMs: dur,
          idleReason: reason,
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
    _poll?.cancel();
    try {
      _http.close(force: true);
    } on Object catch (caught) {
      ignoredError('kodi_session._teardown', caught);
    }
  }

  @override
  Future<void> dispose() async {
    _teardown();
    await _events.close();
  }

  // ------------------------------------------------------------- JSON-RPC

  Future<Object?> _rpc(String method, [Map<String, Object?>? params]) async {
    if (_closed) throw CastException('lost', 'closed');
    final body = utf8.encode(
      jsonEncode({
        'jsonrpc': '2.0',
        'method': method,
        if (params != null) 'params': params,
        'id': ++_id,
      }),
    );
    try {
      final req = await _http
          .postUrl(_endpoint)
          .timeout(const Duration(seconds: 6));
      req.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
      req.headers.contentLength = body.length;
      req.add(body);
      final res = await req.close().timeout(const Duration(seconds: 10));
      final text = utf8.decode(
        await res.fold<List<int>>(<int>[], (a, b) => a..addAll(b)),
        allowMalformed: true,
      );
      if (res.statusCode == 401)
        throw CastException('lost', 'Kodi asks for a user name and password');
      if (res.statusCode != 200)
        throw CastException('lost', '$method ${res.statusCode}');
      final j = jsonDecode(text);
      if (j is Map && j['error'] != null)
        throw CastException('unsupported', '$method ${j['error']}');
      return j is Map ? j['result'] : null;
    } on CastException {
      rethrow;
    } on TimeoutException {
      throw CastException('timeout', method);
    } on Object catch (e) {
      throw CastException('lost', '$e');
    }
  }

  // ------------------------------------------------------------- pure helpers (tested)

  static Map<String, int> timeJson(Duration d) => {
    'hours': d.inHours,
    'minutes': d.inMinutes % 60,
    'seconds': d.inSeconds % 60,
    'milliseconds': d.inMilliseconds % 1000,
  };

  /// Kodi time object -> milliseconds, null when it is not one.
  static int? parseTimeJson(Object? t) {
    if (t is! Map) return null;
    int n(String k) => (t[k] as num?)?.toInt() ?? 0;
    return ((n('hours') * 60 + n('minutes')) * 60 + n('seconds')) * 1000 +
        n('milliseconds');
  }
}
