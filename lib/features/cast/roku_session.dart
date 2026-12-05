import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'cast_link.dart';
import 'cast_models.dart';
import '../../core/stability/ignored_error.dart';

/// One connection to a Roku (stick, box or Roku TV) through Roku's own control interface
/// (ECP, plain HTTP on port 8060). Pure Dart, no plugin.
///
/// What Roku allows: play a video / song from a web address (the phone's small file server),
/// play / pause, stop, volume keys (Roku TVs), and reports of position and state.
/// What Roku does NOT allow from a phone: exact seek (skips of about 10 s are used instead),
/// subtitles, audio-track choice, speed. Those buttons simply do nothing on a Roku.
/// The Roku setting "Control by mobile apps" must not be "Disabled".
class RokuSession implements CastLink {
  RokuSession(this.device);

  final CastDevice device;
  final _events = StreamController<CastEvent>.broadcast();
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5);
  Timer? _poll;
  bool _closed = false, _ready = false, _busy = false, _hadMedia = false;
  int _fails = 0, _posMs = 0, _durMs = 0;
  DateTime _loadedAt = DateTime.fromMillisecondsSinceEpoch(0);
  CastPlayerState _state = CastPlayerState.idle;
  double _vol = 0.5;
  bool _muted = false;

  @override
  Stream<CastEvent> get events => _events.stream;
  @override
  bool get isOpen => !_closed && _ready;

  Uri get _base => Uri(
    scheme: 'http',
    host: device.host,
    port: device.port == 8009 ? 8060 : device.port,
  );

  // ------------------------------------------------------------- connect

  @override
  Future<void> connect() async {
    try {
      await _get('/query/device-info');
    } on CastException {
      _teardown();
      rethrow;
    }
    _ready = true;
    _poll = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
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
    _hadMedia = false;
    _posMs = 0;
    _durMs = 0;
    _loadedAt = DateTime.now();
    _emit(CastPlayerState.loading, 0, 0);
    final query = playQuery(
      url: url,
      contentType: contentType,
      title: title ?? '',
    );
    try {
      await _post('/input/15985?$query');
    } on CastException {
      // Older Roku software: start the media player channel with the same details.
      await _post('/launch/2213?$query');
    }
    if (startSec > 10) {
      // Continue where the phone was: wait until the Roku really plays, then skip ahead.
      for (var i = 0; i < 25; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 600));
        if (_closed) return;
        if (_state == CastPlayerState.playing) break;
      }
      if (_state == CastPlayerState.playing) {
        try {
          await seek(Duration(milliseconds: (startSec * 1000).round()));
        } on Object catch (caught) {
          ignoredError('roku_session.load', caught);
        }
      }
    }
  }

  @override
  Future<void> play() async {
    if (_state == CastPlayerState.paused) await _key('Play');
  }

  @override
  Future<void> pause() async {
    if (_state == CastPlayerState.playing ||
        _state == CastPlayerState.buffering)
      await _key('Play');
  }

  /// Roku has no "go to second X" command. The Right / Left keys skip about 10 seconds each in
  /// its media player, so a jump is done as that many presses (close, not exact).
  @override
  Future<void> seek(Duration to) async {
    final n = seekSteps(to.inMilliseconds - _posMs);
    if (n == 0) return;
    final key = n > 0 ? 'Right' : 'Left';
    for (var i = 0; i < n.abs(); i++) {
      if (_closed) return;
      await _key(key);
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
  }

  /// How many 10-second key presses a jump of [deltaMs] needs (negative = back), at most 60.
  static int seekSteps(int deltaMs) => (deltaMs / 10000).round().clamp(-60, 60);

  @override
  Future<void> setSubtitles(bool on) async {}

  @override
  Future<void> setVolume(double level) async {
    final v = level.clamp(0.0, 1.0);
    final up = v > _vol;
    if (v != _vol) await _key(up ? 'VolumeUp' : 'VolumeDown');
    _vol = v;
  }

  @override
  Future<void> setMuted(bool muted) async {
    if (muted == _muted) return;
    await _key('VolumeMute');
    _muted = muted;
  }

  @override
  Future<void> close({bool stopApp = false}) async {
    if (_closed) return;
    if (stopApp) {
      try {
        await _key('Home').timeout(const Duration(seconds: 2));
      } on Object catch (caught) {
        ignoredError('roku_session.close', caught);
      }
    }
    _teardown();
  }

  // ------------------------------------------------------------- polling

  Future<void> _tick() async {
    if (_closed || _busy) return;
    _busy = true;
    try {
      final xml = await _get('/query/media-player');
      _fails = 0;
      final p = parsePlayer(xml);
      _posMs = p.positionMs ?? _posMs;
      if ((p.durationMs ?? 0) > 0) _durMs = p.durationMs!;
      var state = switch (p.state) {
        'play' => CastPlayerState.playing,
        'pause' => CastPlayerState.paused,
        'buffer' || 'open' || 'startup' => CastPlayerState.buffering,
        _ => CastPlayerState.idle,
      };
      if (state == CastPlayerState.playing || state == CastPlayerState.paused)
        _hadMedia = true;
      var reason = '';
      if (state == CastPlayerState.idle) {
        if (!_hadMedia &&
            DateTime.now().difference(_loadedAt) <
                const Duration(seconds: 15)) {
          state = CastPlayerState.loading; // Roku is still opening the video
        } else if (_durMs > 0 && _posMs >= _durMs - 5000) {
          reason = 'FINISHED';
        }
      }
      _state = state;
      _emit(state, _posMs, _durMs, reason);
    } on Object catch (_) {
      if (++_fails >= 5) _fail('no answer');
    } finally {
      _busy = false;
    }
  }

  void _emit(CastPlayerState s, int pos, int dur, [String reason = '']) {
    _state = s;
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
      ignoredError('roku_session._teardown', caught);
    }
  }

  @override
  Future<void> dispose() async {
    _teardown();
    await _events.close();
  }

  // ------------------------------------------------------------- HTTP (ECP)

  Future<void> _key(String name) => _post('/keypress/$name');

  Future<String> _get(String path) async {
    if (_closed) throw CastException('lost', 'closed');
    try {
      final req = await _http
          .getUrl(_base.resolve(path))
          .timeout(const Duration(seconds: 5));
      final res = await req.close().timeout(const Duration(seconds: 6));
      final bytes = await res
          .fold<List<int>>(<int>[], (a, b) => a..addAll(b))
          .timeout(const Duration(seconds: 6));
      final text = utf8.decode(bytes, allowMalformed: true);
      if (res.statusCode == 403)
        throw CastException(
          'unsupported',
          'Roku: Control by mobile apps is off',
        );
      if (res.statusCode >= 400)
        throw CastException('lost', 'GET $path ${res.statusCode}');
      return text;
    } on CastException {
      rethrow;
    } on TimeoutException {
      throw CastException('timeout', path);
    } on Object catch (e) {
      throw CastException('lost', '$e');
    }
  }

  Future<void> _post(String path) async {
    if (_closed) throw CastException('lost', 'closed');
    try {
      final req = await _http
          .postUrl(_base.resolve(path))
          .timeout(const Duration(seconds: 5));
      req.headers.contentLength = 0;
      final res = await req.close().timeout(const Duration(seconds: 8));
      await res.drain<void>();
      if (res.statusCode == 403)
        throw CastException(
          'unsupported',
          'Roku: Control by mobile apps is off',
        );
      if (res.statusCode >= 400)
        throw CastException('unsupported', 'POST $path ${res.statusCode}');
    } on CastException {
      rethrow;
    } on TimeoutException {
      throw CastException('timeout', path);
    } on Object catch (e) {
      throw CastException('lost', '$e');
    }
  }

  // ------------------------------------------------------------- pure helpers (tested)

  /// Roku's name for the file kind: mp4, mkv, mov, hls (video) or mp3, m4a, ... (music).
  static String formatFor(String contentType, String url) {
    final ct = contentType.toLowerCase();
    if (ct.contains('mpegurl')) return 'hls';
    if (ct.contains('matroska')) return 'mkv';
    if (ct.contains('quicktime')) return 'mov';
    if (ct.contains('mpeg') && ct.startsWith('audio')) return 'mp3';
    if (ct == 'audio/mp4') return 'm4a';
    if (ct.startsWith('audio/')) return ct.substring(6).replaceAll('x-', '');
    return 'mp4';
  }

  /// The query part of the "play this address" request.
  static String playQuery({
    required String url,
    required String contentType,
    required String title,
  }) {
    final audio = contentType.toLowerCase().startsWith('audio/');
    final fmt = formatFor(contentType, url);
    String e(String s) => Uri.encodeQueryComponent(s);
    return audio
        ? 't=a&u=${e(url)}&songName=${e(title)}&songFormat=${e(fmt)}'
        : 't=v&u=${e(url)}&videoName=${e(title)}&videoFormat=${e(fmt)}';
  }

  /// Reads `<player state="play"> ... <position>1234 ms</position><duration>...` from
  /// `/query/media-player`.
  static ({String state, int? positionMs, int? durationMs}) parsePlayer(
    String xml,
  ) {
    final st =
        RegExp(
          '<player[^>]*\\sstate="([^"]*)"',
          caseSensitive: false,
        ).firstMatch(xml)?.group(1) ??
        'close';
    int? ms(String tag) {
      final m = RegExp(
        '<$tag>\\s*(\\d+)\\s*ms\\s*</$tag>',
        caseSensitive: false,
      ).firstMatch(xml);
      return m == null ? null : int.tryParse(m.group(1)!);
    }

    return (
      state: st.toLowerCase(),
      positionMs: ms('position'),
      durationMs: ms('duration'),
    );
  }
}
