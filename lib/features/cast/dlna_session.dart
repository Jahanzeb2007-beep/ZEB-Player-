import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'cast_link.dart';
import 'cast_models.dart';
import 'v2/dlna_didl.dart';
import '../../core/stability/ignored_error.dart';

/// One connection to a DLNA / UPnP TV (UPnP AVTransport + RenderingControl over SOAP).
/// Pure Dart. Used for TVs and boxes that have no Chromecast receiver. Subtitles, subtitle
/// style and audio-track choice are Chromecast-only; here the TV plays the video itself.
class DlnaSession implements CastLink {
  DlnaSession(this.device);

  static const _avType = 'urn:schemas-upnp-org:service:AVTransport:1';
  static const _rcType = 'urn:schemas-upnp-org:service:RenderingControl:1';

  final CastDevice device;
  final _events = StreamController<CastEvent>.broadcast();
  final HttpClient _http = HttpClient()
    ..connectionTimeout = const Duration(seconds: 5);
  Timer? _poll;
  bool _closed = false, _ready = false, _busy = false;
  int _fails = 0;
  DateTime _loadedAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _posMs = 0, _durMs = 0;
  bool _hadMedia = false;

  @override
  Stream<CastEvent> get events => _events.stream;
  @override
  bool get isOpen => !_closed && _ready;

  // ------------------------------------------------------------- connect

  @override
  Future<void> connect() async {
    try {
      await _av('GetTransportInfo', {});
    } on CastException {
      _teardown();
      rethrow;
    }
    _ready = true;
    _poll = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    unawaited(_readVolume());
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
    _loadedAt = DateTime.now();
    _emit(CastPlayerState.loading, 0, 0);
    try {
      await _av('Stop', {});
    } on Object catch (caught) {
      ignoredError('dlna_session.load', caught);
    }
    await _av('SetAVTransportURI', {
      'CurrentURI': url,
      'CurrentURIMetaData': didl(url, contentType, title ?? ''),
    });
    await _av('Play', {'Speed': '1'});
    if (startSec > 2) {
      // Most TVs accept a seek only once they are really playing.
      for (var i = 0; i < 12; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        if (_closed) return;
        try {
          final st = _tag(
            await _av('GetTransportInfo', {}),
            'CurrentTransportState',
          );
          if (st == 'PLAYING') break;
        } on Object catch (caught) {
          ignoredError('dlna_session.load', caught);
        }
      }
      try {
        await seek(Duration(milliseconds: (startSec * 1000).round()));
      } on Object catch (caught) {
        ignoredError('dlna_session.load', caught);
      }
    }
  }

  @override
  Future<void> play() => _av('Play', {'Speed': '1'}).then((_) {});
  @override
  Future<void> pause() => _av('Pause', {}).then((_) {});
  @override
  Future<void> seek(Duration to) =>
      _av('Seek', {'Unit': 'REL_TIME', 'Target': hms(to)}).then((_) {});
  @override
  Future<void> setSubtitles(bool on) async {}

  @override
  Future<void> setVolume(double level) => _rc('SetVolume', {
    'Channel': 'Master',
    'DesiredVolume': '${(level.clamp(0.0, 1.0) * 100).round()}',
  }).then((_) {});
  @override
  Future<void> setMuted(bool muted) => _rc('SetMute', {
    'Channel': 'Master',
    'DesiredMute': muted ? '1' : '0',
  }).then((_) {});

  Future<void> _readVolume() async {
    try {
      final v = int.tryParse(
        _tag(await _rc('GetVolume', {'Channel': 'Master'}), 'CurrentVolume'),
      );
      if (v != null && !_events.isClosed)
        _events.add(CastEvent.volume(v / 100.0, null));
    } on Object catch (caught) {
      ignoredError('dlna_session._readVolume', caught);
    }
  }

  @override
  Future<void> close({bool stopApp = false}) async {
    if (_closed) return;
    if (stopApp) {
      try {
        await _av('Stop', {}).timeout(const Duration(seconds: 2));
      } on Object catch (caught) {
        ignoredError('dlna_session.close', caught);
      }
    }
    _teardown();
  }

  // ------------------------------------------------------------- polling

  Future<void> _tick() async {
    if (_closed || _busy) return;
    _busy = true;
    try {
      final info = await _av('GetPositionInfo', {});
      final st = _tag(
        await _av('GetTransportInfo', {}),
        'CurrentTransportState',
      );
      _fails = 0;
      _posMs = parseHms(_tag(info, 'RelTime')) ?? _posMs;
      final d = parseHms(_tag(info, 'TrackDuration'));
      if (d != null && d > 0) _durMs = d;
      var state = switch (st) {
        'PLAYING' => CastPlayerState.playing,
        'PAUSED_PLAYBACK' || 'PAUSED_RECORDING' => CastPlayerState.paused,
        'TRANSITIONING' => CastPlayerState.buffering,
        _ => CastPlayerState.idle,
      };
      if (state == CastPlayerState.playing || state == CastPlayerState.paused)
        _hadMedia = true;
      var reason = '';
      if (state == CastPlayerState.idle) {
        if (!_hadMedia &&
            DateTime.now().difference(_loadedAt) < const Duration(seconds: 8)) {
          state = CastPlayerState.loading; // still starting up
        } else if (_durMs > 0 && _posMs >= _durMs - 4000) {
          reason = 'FINISHED';
        }
      }
      _emit(state, _posMs, _durMs, reason);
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
      ignoredError('dlna_session._teardown', caught);
    }
  }

  @override
  Future<void> dispose() async {
    _teardown();
    await _events.close();
  }

  // ------------------------------------------------------------- SOAP

  Future<String> _av(String action, Map<String, String> args) =>
      _soap(device.avControlUrl, _avType, action, {'InstanceID': '0', ...args});

  Future<String> _rc(String action, Map<String, String> args) {
    final url = device.renderControlUrl;
    if (url.isEmpty)
      return Future.error(CastException('unsupported', 'no volume control'));
    return _soap(url, _rcType, action, {'InstanceID': '0', ...args});
  }

  Future<String> _soap(
    String url,
    String type,
    String action,
    Map<String, String> args,
  ) async {
    if (_closed) throw CastException('lost', 'closed');
    final body = soapBody(type, action, args);
    try {
      final req = await _http
          .postUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 6));
      req.headers.set(
        HttpHeaders.contentTypeHeader,
        'text/xml; charset="utf-8"',
      );
      req.headers.set('SOAPAction', '"$type#$action"');
      req.headers.set(HttpHeaders.userAgentHeader, 'ZEB-Player DLNA/1.0');
      final bytes = utf8.encode(body);
      req.headers.contentLength = bytes.length;
      req.add(bytes);
      final res = await req.close().timeout(const Duration(seconds: 10));
      final text = utf8.decode(
        await res.fold<List<int>>(<int>[], (a, b) => a..addAll(b)),
        allowMalformed: true,
      );
      if (res.statusCode != 200) {
        throw CastException(
          res.statusCode == 500 ? 'unsupported' : 'lost',
          '$action ${res.statusCode}',
        );
      }
      return text;
    } on CastException {
      rethrow;
    } on TimeoutException {
      throw CastException('timeout', action);
    } on Object catch (e) {
      throw CastException('lost', '$e');
    }
  }

  // ------------------------------------------------------------- pure helpers (tested)

  static String esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String soapBody(String type, String action, Map<String, String> args) {
    final b = StringBuffer()
      ..write('<?xml version="1.0" encoding="utf-8"?>')
      ..write(
        '<s:Envelope xmlns:s="http://schemas.xmlsoap.org/soap/envelope/" '
        's:encodingStyle="http://schemas.xmlsoap.org/soap/encoding/"><s:Body>',
      )
      ..write('<u:$action xmlns:u="$type">');
    args.forEach((k, v) => b.write('<$k>${esc(v)}</$k>'));
    b
      ..write('</u:$action>')
      ..write('</s:Body></s:Envelope>');
    return b.toString();
  }

  /// DIDL-Lite description of the video (the TV shows the title from it).
  static String didl(String url, String contentType, String title) =>
      DlnaDidl.item(
        DidlItem(
          id: '0',
          parentId: '-1',
          title: title,
          url: url,
          mimeType: contentType,
          isAudio: contentType.startsWith('audio'),
        ),
      );

  static String hms(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.inHours}:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  /// "0:01:05" or "00:01:05.500" -> milliseconds; null for "NOT_IMPLEMENTED" and the like.
  static int? parseHms(String s) {
    final m = RegExp(r'^(\d+):(\d\d):(\d\d)(?:\.(\d+))?').firstMatch(s.trim());
    if (m == null) return null;
    final frac = m.group(4);
    final ms = frac == null ? 0 : (double.parse('0.$frac') * 1000).round();
    return ((int.parse(m.group(1)!) * 3600) +
                (int.parse(m.group(2)!) * 60) +
                int.parse(m.group(3)!)) *
            1000 +
        ms;
  }

  static String _tag(String xml, String name) {
    final m = RegExp(
      '<$name[^>]*>(.*?)</$name>',
      dotAll: true,
      caseSensitive: false,
    ).firstMatch(xml);
    return m == null ? '' : m.group(1)!.trim();
  }
}
