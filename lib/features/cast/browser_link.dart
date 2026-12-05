import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'cast_link.dart';
import 'cast_media_server.dart';
import 'cast_models.dart';
import '../../core/stability/ignored_error.dart';

/// "Any TV with a web browser". No Chromecast, no DLNA, no app on the TV: the owner types a
/// short address into the TV's browser; the phone serves a small player page there and
/// controls it (play, pause, seek, volume, subtitles). Works on smart TVs, set-top boxes and
/// open-source systems that have a browser. Pure Dart + one plain-JavaScript page (ES5, so
/// old TV browsers can run it).
class BrowserLinkHub {
  BrowserLinkHub(this.server) : token = _makeToken() {
    unawaited(
      _first.future.catchError((_) {}),
    ); // closing before the TV came must not raise an unhandled error
  }

  final CastMediaServer server;

  /// Secret part of the address. Short enough to type with a TV remote.
  final String token;

  String get prefix => '/tv/$token';
  String get address => 'http://${server.ip}:${server.port}$prefix';

  final _cmds = <Map<String, Object?>>[];
  int _seq = 0;
  DateTime? lastSeen;
  String? tvIp;
  final _first = Completer<void>();
  final _reports = StreamController<Map<String, String>>.broadcast();
  bool _closed = false;

  Future<void> get firstContact => _first.future;
  Stream<Map<String, String>> get reports => _reports.stream;

  static String _makeToken() {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final r = math.Random.secure();
    return List.generate(6, (_) => chars[r.nextInt(chars.length)]).join();
  }

  void start() => server.registerRoute('/tv/', handle);

  void close() {
    _closed = true;
    server.unregisterRoute('/tv/');
    if (!_reports.isClosed) unawaited(_reports.close());
    if (!_first.isCompleted)
      _first.completeError(CastException('lost', 'closed'));
  }

  /// Queues a command for the page (it picks it up on its next poll, within a second).
  void send(String cmd, [Map<String, Object?> args = const {}]) {
    _cmds.add({'n': ++_seq, 'c': cmd, ...args});
    if (_cmds.length > 50) _cmds.removeRange(0, _cmds.length - 50);
  }

  Future<void> handle(HttpRequest r) async {
    final res = r.response;
    try {
      final seg = r.uri.pathSegments; // tv, token, [part]
      if (_closed || seg.length < 2 || seg[1] != token) {
        res.statusCode = HttpStatus.notFound;
        await res.close();
        return;
      }
      res.headers.set('Cache-Control', 'no-store');
      final part = seg.length > 2 ? seg[2] : '';
      if (part == 'poll') {
        tvIp ??= r.connectionInfo?.remoteAddress.address;
        lastSeen = DateTime.now();
        if (!_first.isCompleted) _first.complete();
        final q = r.uri.queryParameters;
        if (!_reports.isClosed) _reports.add(q);
        final after = int.tryParse(q['a'] ?? '') ?? 0;
        final out = _cmds.where((c) => (c['n'] as int) > after).toList();
        final body = utf8.encode(jsonEncode({'cmds': out}));
        res.headers.set('Content-Type', 'application/json; charset=utf-8');
        res.headers.contentLength = body.length;
        res.add(body);
        await res.close();
        return;
      }
      if (part.isEmpty) {
        tvIp ??= r.connectionInfo?.remoteAddress.address;
        final body = utf8.encode(pageHtml);
        res.headers.set('Content-Type', 'text/html; charset=utf-8');
        res.headers.contentLength = body.length;
        if (r.method != 'HEAD') res.add(body);
        await res.close();
        return;
      }
      res.statusCode = HttpStatus.notFound;
      await res.close();
    } on Object catch (_) {
      try {
        await res.close();
      } on Object catch (caught) {
        ignoredError('browser_link.handle', caught);
      }
    }
  }

  /// The TV's page. Plain ES5 (no arrow functions, let, fetch) so old TV browsers work.
  static const pageHtml = r'''<!DOCTYPE html>
<html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>ZEB Player</title>
<style>html,body{margin:0;height:100%;background:#000;color:#fff;font-family:sans-serif}
#v{position:fixed;left:0;top:0;width:100%;height:100%;background:#000}
#m{position:fixed;left:0;right:0;top:42%;text-align:center;font-size:30px;line-height:1.4}</style></head>
<body><video id="v" playsinline></video><div id="m">ZEB Player<br>Connected. Waiting for the phone&hellip;</div>
<script>
(function () {
  var base = location.pathname.replace(/\/+$/, '');
  var v = document.getElementById('v'), m = document.getElementById('m');
  var after = 0, loadedStart = 0, wantSubs = true, hasTrack = false;
  function msg(t) { m.innerHTML = t; m.style.display = t ? 'block' : 'none'; }
  function num(x) { return (typeof x === 'number' && isFinite(x)) ? x : 0; }
  function setSubs(on) {
    wantSubs = on;
    try { if (v.textTracks && v.textTracks.length) { v.textTracks[0].mode = on ? 'showing' : 'hidden'; } } catch (e) { if (window.console) { console.log(String(e)); } }
  }
  function load(c) {
    while (v.firstChild) { v.removeChild(v.firstChild); }
    hasTrack = false;
    loadedStart = num(c.start);
    v.src = c.url;
    if (c.sub) {
      var t = document.createElement('track');
      t.kind = 'subtitles'; t.src = c.sub; t.label = 'Subtitles'; t.srclang = c.lang || 'und';
      v.appendChild(t); hasTrack = true;
    }
    msg('');
    v.load();
    wantSubs = c.on !== false;
  }
  v.addEventListener('loadedmetadata', function () {
    if (loadedStart > 1) { try { v.currentTime = loadedStart; } catch (e) { if (window.console) { console.log(String(e)); } } }
    loadedStart = 0;
    setSubs(wantSubs);
    var p = v.play(); if (p && p['catch']) { p['catch'](function () { msg('Press OK on the remote to start'); }); }
  });
  v.addEventListener('playing', function () { msg(''); });
  document.body.addEventListener('click', function () { try { v.play(); } catch (e) { if (window.console) { console.log(String(e)); } } msg(''); });
  function run(c) {
    try {
      if (c.c === 'load') { load(c); }
      else if (c.c === 'play') { v.play(); }
      else if (c.c === 'pause') { v.pause(); }
      else if (c.c === 'seek') { v.currentTime = num(c.t); }
      else if (c.c === 'vol') { v.volume = Math.max(0, Math.min(1, num(c.v))); }
      else if (c.c === 'mute') { v.muted = !!c.m; }
      else if (c.c === 'subs') { setSubs(!!c.on); }
      else if (c.c === 'rate') { v.playbackRate = c.r || 1; }
      else if (c.c === 'stop') { v.pause(); v.removeAttribute('src'); v.load(); msg('ZEB Player<br>Stopped'); }
    } catch (e) { if (window.console) { console.log(String(e)); } }
  }
  function tick() {
    var q = 'a=' + after + '&t=' + num(v.currentTime) + '&d=' + num(v.duration) +
      '&p=' + (v.paused ? 1 : 0) + '&e=' + (v.ended ? 1 : 0) +
      '&w=' + ((v.readyState < 3 && !v.paused && !v.ended && v.currentSrc) ? 1 : 0) +
      '&x=' + (v.error ? v.error.code : 0) + '&vol=' + num(v.volume) + '&mu=' + (v.muted ? 1 : 0) +
      '&s=' + (v.currentSrc ? 1 : 0);
    var x = new XMLHttpRequest();
    x.open('GET', base + '/poll?' + q, true);
    x.timeout = 5000;
    x.onreadystatechange = function () {
      if (x.readyState !== 4) { return; }
      if (x.status === 200) {
        try {
          var j = JSON.parse(x.responseText);
          for (var i = 0; i < j.cmds.length; i++) { after = j.cmds[i].n; run(j.cmds[i]); }
        } catch (e) { if (window.console) { console.log(String(e)); } }
      }
      setTimeout(tick, 700);
    };
    x.ontimeout = function () { setTimeout(tick, 1500); };
    x.send(null);
  }
  tick();
})();
</script></body></html>''';
}

/// One connection to the TV's browser page ([BrowserLinkHub]).
class BrowserLinkSession implements CastLink {
  BrowserLinkSession(this.hub);

  final BrowserLinkHub hub;
  final _events = StreamController<CastEvent>.broadcast();
  StreamSubscription<Map<String, String>>? _sub;
  Timer? _watch;
  bool _closed = false, _ready = false;
  bool _loaded = false;
  int _ver = 0;

  @override
  Stream<CastEvent> get events => _events.stream;
  @override
  bool get isOpen => !_closed && _ready;

  /// Waits (up to 5 minutes) until the TV has opened the address.
  @override
  Future<void> connect() async {
    _sub = hub.reports.listen(_onReport);
    try {
      await hub.firstContact.timeout(const Duration(minutes: 5));
    } on TimeoutException {
      _teardown();
      throw CastException('timeout', 'the TV did not open the address');
    } on CastException {
      _teardown();
      rethrow;
    }
    _ready = true;
    _watch = Timer.periodic(const Duration(seconds: 3), (_) {
      final seen = hub.lastSeen;
      if (seen != null &&
          DateTime.now().difference(seen) > const Duration(seconds: 20))
        _fail('no answer');
    });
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
    _loaded = true;
    hub.send('load', {
      'url': url,
      'start': startSec,
      'sub': subtitleUrl,
      'lang': subtitleLang,
      'on': subtitleOn,
      'v': ++_ver,
    });
    _emit(CastPlayerState.loading, 0, 0);
  }

  @override
  Future<void> play() async => hub.send('play');
  @override
  Future<void> pause() async => hub.send('pause');
  @override
  Future<void> seek(Duration to) async =>
      hub.send('seek', {'t': to.inMilliseconds / 1000.0});
  @override
  Future<void> setSubtitles(bool on) async => hub.send('subs', {'on': on});
  Future<void> setRate(double r) async => hub.send('rate', {'r': r});
  @override
  Future<void> setVolume(double level) async =>
      hub.send('vol', {'v': level.clamp(0.0, 1.0)});
  @override
  Future<void> setMuted(bool muted) async => hub.send('mute', {'m': muted});

  void _onReport(Map<String, String> q) {
    if (!_loaded) return;
    final t = double.tryParse(q['t'] ?? '') ?? 0;
    final d = double.tryParse(q['d'] ?? '') ?? 0;
    final err = int.tryParse(q['x'] ?? '') ?? 0;
    final hasSrc = q['s'] == '1';
    var state = CastPlayerState.playing;
    var reason = '';
    if (!hasSrc) {
      state = CastPlayerState.loading;
    } else if (err > 0) {
      state = CastPlayerState.idle;
      reason = 'ERROR';
    } else if (q['e'] == '1') {
      state = CastPlayerState.idle;
      reason = 'FINISHED';
    } else if (q['w'] == '1') {
      state = CastPlayerState.buffering;
    } else if (q['p'] == '1') {
      state = CastPlayerState.paused;
    }
    if (reason == 'ERROR')
      _events.add(const CastEvent.loadFailed('LOAD_FAILED'));
    final vol = double.tryParse(q['vol'] ?? '');
    if (vol != null && !_events.isClosed)
      _events.add(CastEvent.volume(vol, q['mu'] == '1'));
    _emit(state, (t * 1000).round(), (d * 1000).round(), reason);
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
    _watch?.cancel();
    unawaited(_sub?.cancel());
    hub.close();
  }

  @override
  Future<void> close({bool stopApp = false}) async {
    if (_closed) return;
    if (stopApp) {
      hub.send('stop');
      await Future<void>.delayed(const Duration(milliseconds: 900));
    }
    _teardown();
  }

  @override
  Future<void> dispose() async {
    _teardown();
    await _events.close();
  }
}
