import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import '../../engines/player_engine.dart' show Video;
import '../player/auto_subtitle_generator.dart';
import '../player/subtitles.dart' show Cue;
import 'browser_link.dart';
import 'cast_cues.dart';
import 'cast_discovery.dart';
import 'cast_link.dart';
import 'cast_media_server.dart';
import 'cast_models.dart';
import 'cast_session.dart';
import 'dlna_discovery.dart';
import 'dlna_session.dart';
import 'kodi_session.dart';
import 'roku_discovery.dart';
import 'roku_session.dart';

/// One place that owns casting: finding TVs, the connection, the phone-side file server and
/// the playback state. The Cast button and sheet only read it and call it.
/// Casting is OFF until the owner taps the Cast button; nothing starts at app launch.
class CastController extends ChangeNotifier {
  CastController._();
  static final CastController instance = CastController._();
  static const _native = MethodChannel('zeb/cast');

  CastPhase phase = CastPhase.idle;
  CastError error = CastError.none;
  bool scanning = false, reconnecting = false;
  List<CastDevice> devices = const [];
  CastDevice? device;
  CastMediaStatus status = CastMediaStatus.empty();
  double volume = 1;
  bool muted = false;
  String nowTitle = '';
  bool subtitleAvailable = false, subtitlesOn = true;

  /// Where the TV was when casting ended (the player continues from here on the phone).
  Duration lastPosition = Duration.zero;

  bool get connected => phase == CastPhase.connected;
  bool get connecting => phase == CastPhase.connecting;

  final _disc = CastDiscovery();
  final _dlnaDisc = DlnaDiscovery();
  final _rokuDisc = RokuDiscovery();
  StreamSubscription<List<CastDevice>>? _rokuSub;
  List<CastDevice> _rokuList = const [];
  final _server = CastMediaServer();
  CastLink? _session;
  StreamSubscription<CastEvent>? _evSub;
  StreamSubscription<List<CastDevice>>? _devSub;
  StreamSubscription<List<CastDevice>>? _dlnaSub;
  // Every way of finding TVs adds to these; the list shown is the merge of all three.
  List<CastDevice> _mdnsList = const [], _nsdList = const [], _dlnaList = const [];
  int _scanId = 0;

  /// How subtitles look on the TV (Chromecast). Kept for the whole casting session.
  CastSubStyle subStyle = const CastSubStyle();

  /// Phone-made subtitles (offline speech model: English, Urdu or Hindi) pushed to the TV, as WebVTT.
  String? _cuesVtt;
  bool get hasPhoneSubtitles => _cuesVtt != null;

  /// The TV connected through Chromecast (not DLNA): subtitle style and tracks work.
  bool get isChromecast => _session is CastSession;

  /// What the connected TV can do beyond play / pause / seek / volume.
  bool get canSendSubtitles => _session != null && _session is! DlnaSession && _session is! RokuSession;

  /// The TV connected is a Roku (play / pause / stop / volume keys; no exact seek, no subtitles).
  bool get isRoku => _session is RokuSession;
  bool get canSetSpeed => _session is CastSession || _session is BrowserLinkSession;

  /// "Any TV with a web browser": address the owner types into the TV's browser while waiting.
  String? browserAddress;
  BrowserLinkSession? _pendingBrowser;
  double speed = 1.0;
  String speedNote = '';
  List<CastDevice> _kodiList = const [];
  Timer? _scanStop;
  Video? _video;
  String? _lanIp;
  bool _userClosing = false, _permDenied = false;

  /// Never tells the screens to rebuild in the middle of a build (that is what made the red
  /// "_dependents.isEmpty" error when the Cast sheet opened and started the search).
  @override
  void notifyListeners() {
    if (SchedulerBinding.instance.schedulerPhase == SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => super.notifyListeners());
    } else {
      super.notifyListeners();
    }
  }

  /// Position now: the last TV report plus the time since, while it plays.
  Duration get position {
    final s = status;
    var ms = s.positionMs;
    if (s.state == CastPlayerState.playing) ms += DateTime.now().difference(s.at).inMilliseconds;
    if (s.durationMs > 0) ms = math.min(ms, s.durationMs);
    return Duration(milliseconds: math.max(0, ms));
  }

  // ---------------------------------------------------------------- finding TVs

  Future<void> startScan() async {
    if (scanning || connecting) return;
    scanning = true;
    devices = const [];
    _mdnsList = _nsdList = _dlnaList = _kodiList = _rokuList = const [];
    final scan = ++_scanId;
    if (!connected) error = CastError.none;
    notifyListeners();
    _permDenied = !(await _prepare());
    final ip = await CastNet.lanIp();
    if (ip == null) {
      scanning = false;
      error = CastError.noWifi;
      await _lockOff();
      notifyListeners();
      return;
    }
    _lanIp = ip;
    // 1) Chromecast through our own mDNS question
    await _devSub?.cancel();
    _devSub = _disc.stream.listen((l) {
      _mdnsList = l;
      _merge();
    });
    // 2) DLNA / UPnP TVs and boxes (no Chromecast receiver needed)
    await _dlnaSub?.cancel();
    _dlnaSub = _dlnaDisc.stream.listen((l) {
      _dlnaList = l;
      _merge();
    });
    // 2b) Roku sticks, boxes and TVs (their own control interface)
    await _rokuSub?.cancel();
    _rokuSub = _rokuDisc.stream.listen((l) {
      _rokuList = l;
      _merge();
    });
    var started = false;
    try {
      await _disc.start(bindIp: ip);
      started = true;
    } catch (_) {}
    try {
      await _dlnaDisc.start(bindIp: ip);
      started = true;
    } catch (_) {}
    try {
      await _rokuDisc.start(bindIp: ip);
    } catch (_) {}
    // 3) Chromecast through Android's own service discovery (works where 1 is not answered)
    unawaited(_nsdScan(scan));
    unawaited(_kodiScan(scan));
    if (!started) {
      scanning = false;
      error = CastError.generic;
      notifyListeners();
      return;
    }
    _scanStop?.cancel();
    _scanStop = Timer(const Duration(seconds: 12), stopScan);
  }

  Future<void> _nsdScan(int scan) async {
    try {
      final raw = await _native.invokeListMethod<Map>('nsdScan', {'ms': 8000});
      if (scan != _scanId) return;
      final list = <CastDevice>[];
      for (final m in raw ?? const <Map>[]) {
        final host = '${m['host'] ?? ''}';
        if (host.isEmpty) continue;
        final ca = int.tryParse('${m['ca'] ?? ''}') ?? 1;
        final name = '${m['name'] ?? host}';
        final id = '${m['id'] ?? ''}';
        list.add(CastDevice(
          id: id.isNotEmpty ? id : name,
          name: name,
          host: host,
          port: (m['port'] as num?)?.toInt() ?? 8009,
          model: '${m['model'] ?? ''}',
          videoOut: (ca & 1) != 0 || (ca & 4) == 0,
        ));
      }
      _nsdList = list;
      _merge();
    } catch (_) {
      // not Android, or discovery refused: the other two ways still work
    }
  }

  /// Kodi / LibreELEC / OSMC announce themselves too (zeroconf); needs "Allow remote control
  /// via HTTP" on in Kodi. Found ones appear in the list; others can be typed by address.
  Future<void> _kodiScan(int scan) async {
    try {
      final raw = await _native.invokeListMethod<Map>('nsdScan', {'ms': 8000, 'type': '_xbmc-jsonrpc-h._tcp'});
      if (scan != _scanId) return;
      final list = <CastDevice>[];
      for (final m in raw ?? const <Map>[]) {
        final host = '${m['host'] ?? ''}';
        if (host.isEmpty) continue;
        list.add(CastDevice(
          id: 'kodi:$host',
          name: '${m['name'] ?? host}',
          host: host,
          port: (m['port'] as num?)?.toInt() ?? 8080,
          model: 'Kodi',
          kodi: true,
        ));
      }
      _kodiList = list;
      _merge();
    } catch (_) {}
  }

  /// One list. A TV found twice (two ways) shows once; a TV that speaks Chromecast is listed
  /// as Chromecast, because that gives the most features.
  void _merge() {
    final byHost = <String, CastDevice>{};
    for (final d in [..._mdnsList, ..._nsdList]) {
      final old = byHost[d.host];
      // keep the one with the friendlier data
      byHost[d.host] = (old == null || (old.model.isEmpty && d.model.isNotEmpty)) ? d : old;
    }
    final out = <CastDevice>[...byHost.values];
    // A Roku is listed once, as Roku (its own interface gives play / pause / position).
    final rokuHosts = _rokuList.map((d) => d.host).toSet();
    for (final d in _dlnaList) {
      if (!byHost.containsKey(d.host) && !rokuHosts.contains(d.host)) out.add(d);
    }
    for (final d in _rokuList) {
      if (!byHost.containsKey(d.host)) out.add(d);
    }
    for (final d in _kodiList) {
      out.add(d); // a Kodi box may also speak Chromecast or DLNA; it is listed separately
    }
    out.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    devices = out;
    notifyListeners();
  }

  Future<void> stopScan() async {
    _scanStop?.cancel();
    if (!scanning) return;
    await _disc.stop();
    await _dlnaDisc.stop();
    await _rokuDisc.stop();
    scanning = false;
    if (devices.isEmpty && _permDenied) error = CastError.permission;
    if (!connected && !connecting) await _lockOff();
    notifyListeners();
  }

  /// Wi-Fi multicast lock + the Android "Nearby devices" permission (asked now, in the
  /// system's own dialog, only when the owner opens Cast). Returns false when refused.
  Future<bool> _prepare() async {
    try { await _native.invokeMethod('multicastOn'); } catch (_) {}
    try {
      return (await _native.invokeMethod<bool>('permission')) ?? true;
    } catch (_) {
      return true; // not Android / older Android: nothing to ask
    }
  }

  Future<void> _lockOff() async {
    try { await _native.invokeMethod('multicastOff'); } catch (_) {}
  }

  Future<void> openAppSettings() async {
    try { await const MethodChannel('zeb/system').invokeMethod('openAppSettings'); } catch (_) {}
  }

  // ---------------------------------------------------------------- connecting

  Future<bool> connectManual(String text, {Video? video, Duration start = Duration.zero, bool subsOn = true}) {
    final ip = InternetAddress.tryParse(text.trim());
    if (ip == null || ip.type != InternetAddressType.IPv4) {
      error = CastError.generic;
      notifyListeners();
      return Future.value(false);
    }
    return connectTo(CastDevice(id: ip.address, name: ip.address, host: ip.address, manual: true), video: video, start: start, subsOn: subsOn);
  }

  /// Connects to [d]. With [video] it also sends it to the TV, starting at [start].
  Future<bool> connectTo(CastDevice d, {Video? video, Duration start = Duration.zero, bool subsOn = true}) async {
    if (connecting) return false;
    if (connected && device == d && _session?.isOpen == true) {
      return video == null ? true : loadVideo(video, start: start, subsOn: subsOn);
    }
    await stopScan();
    await _closeSession(stopApp: false);
    _userClosing = false;
    phase = CastPhase.connecting;
    device = d;
    error = CastError.none;
    status = CastMediaStatus.empty();
    notifyListeners();
    final CastLink s = _newLink(d);
    try {
      await s.connect();
    } on CastException catch (e) {
      await s.dispose();
      return _failConnect(e.code == 'timeout' ? CastError.timeout : CastError.lost);
    } catch (_) {
      await s.dispose();
      return _failConnect(CastError.generic);
    }
    _session = s;
    _evSub = s.events.listen(_onEvent);
    phase = CastPhase.connected;
    notifyListeners();
    return video == null ? true : loadVideo(video, start: start, subsOn: subsOn);
  }

  CastLink _newLink(CastDevice d) =>
      d.kodi ? KodiSession(d) : (d.roku ? RokuSession(d) : (d.dlna ? DlnaSession(d) : CastSession(d)));

  /// Kodi by address: "192.168.1.30" or "192.168.1.30:8080" (8080 is Kodi's usual web port).
  Future<bool> connectKodi(String text, {Video? video, Duration start = Duration.zero, bool subsOn = true}) {
    final parts = text.trim().split(':');
    final ip = InternetAddress.tryParse(parts.first.trim());
    final port = parts.length > 1 ? int.tryParse(parts[1].trim()) : 8080;
    if (ip == null || ip.type != InternetAddressType.IPv4 || port == null || port <= 0 || port > 65535) {
      error = CastError.generic;
      notifyListeners();
      return Future.value(false);
    }
    return connectTo(
      CastDevice(id: 'kodi:${ip.address}', name: 'Kodi ${ip.address}', host: ip.address, port: port, model: 'Kodi', kodi: true, manual: true),
      video: video,
      start: start,
      subsOn: subsOn,
    );
  }

  /// "Any TV with a web browser": no protocol at all. The owner types a short address into the
  /// TV's browser; the phone shows it in the sheet ([browserAddress]) and waits.
  Future<bool> connectBrowser({Video? video, Duration start = Duration.zero, bool subsOn = true}) async {
    if (connecting) return false;
    await stopScan();
    await _closeSession(stopApp: false);
    _userClosing = false;
    final ip = _lanIp ?? await CastNet.lanIp();
    if (ip == null) {
      error = CastError.noWifi;
      phase = CastPhase.error;
      notifyListeners();
      return false;
    }
    _lanIp = ip;
    await _server.start(ip);
    _server.allowAll();
    final hub = BrowserLinkHub(_server)..start();
    final s = BrowserLinkSession(hub);
    _pendingBrowser = s;
    phase = CastPhase.connecting;
    device = const CastDevice(id: 'browser', name: 'TV browser', host: '', browser: true);
    error = CastError.none;
    status = CastMediaStatus.empty();
    browserAddress = hub.address;
    notifyListeners();
    try {
      await s.connect();
    } on CastException catch (e) {
      _pendingBrowser = null;
      browserAddress = null;
      await s.dispose();
      return _failConnect(e.code == 'timeout' ? CastError.timeout : CastError.lost);
    } catch (_) {
      _pendingBrowser = null;
      browserAddress = null;
      await s.dispose();
      return _failConnect(CastError.generic);
    }
    _pendingBrowser = null;
    browserAddress = null;
    final tv = hub.tvIp ?? '';
    device = CastDevice(id: 'browser', name: tv.isEmpty ? 'TV browser' : 'TV browser ($tv)', host: tv, browser: true);
    _session = s;
    _evSub = s.events.listen(_onEvent);
    phase = CastPhase.connected;
    notifyListeners();
    return video == null ? true : loadVideo(video, start: start, subsOn: subsOn);
  }

  /// Stops waiting for the TV's browser (the owner changed their mind).
  Future<void> cancelBrowserWait() async {
    final s = _pendingBrowser;
    _pendingBrowser = null;
    browserAddress = null;
    await s?.dispose();
    await disconnect(stopApp: false);
  }

  Future<bool> _failConnect(CastError e) async {
    phase = CastPhase.error;
    error = e;
    device = null;
    await _lockOff();
    notifyListeners();
    return false;
  }

  // ---------------------------------------------------------------- sending a video

  Future<bool> loadVideo(Video v, {Duration start = Duration.zero, bool subsOn = true}) async {
    final s = _session, d = device;
    if (s == null || d == null || !s.isOpen) {
      error = CastError.lost;
      notifyListeners();
      return false;
    }
    // Subtitles pushed from the phone belong to ONE video: a different video drops them.
    if (_video != null && _video!.uri != v.uri) {
      _cuesVtt = null;
      _cuesLang = 'und';
    }
    _video = v;
    error = CastError.none;
    status = CastMediaStatus(state: CastPlayerState.loading, at: DateTime.now());
    speed = 1.0;
    speedNote = '';
    notifyListeners();
    try {
      String url, type;
      String? sub;
      final f = v.path.isNotEmpty ? File(v.path) : null;
      if (f != null && await f.exists()) {
        final ip = _lanIp ?? await CastNet.lanIp();
        if (ip == null) return _loadFail(CastError.noWifi);
        _lanIp = ip;
        await _server.start(ip);
        if (d.host.isNotEmpty) _server.allowOnly(d.host);
        type = CastMime.forName(v.path);
        url = _server.addFile(f, type);
        sub = (d.dlna || d.roku) ? null : await _subtitleFor(v);
      } else if (v.uri.startsWith('http://') || v.uri.startsWith('https://')) {
        url = v.uri; // a web stream: the TV fetches it directly, the phone is not in the middle
        type = CastMime.forName(Uri.tryParse(url)?.path ?? '');
      } else {
        return _loadFail(CastError.notFile);
      }
      await s.load(
        url: url,
        contentType: type,
        title: v.title,
        streamType: (type == 'application/x-mpegURL' && v.durationMs == 0) ? 'LIVE' : 'BUFFERED',
        startSec: start.inMilliseconds / 1000.0,
        subtitleUrl: sub,
        subtitleLang: _cuesLang,
        subtitleOn: subsOn,
        subtitleStyle: subStyle,
      );
      nowTitle = v.title;
      subtitleAvailable = sub != null;
      subtitlesOn = subsOn;
      notifyListeners();
      return true;
    } on CastException catch (e) {
      return _loadFail(e.code == 'unsupported' ? CastError.unsupported : (e.code == 'timeout' ? CastError.timeout : CastError.lost));
    } catch (_) {
      return _loadFail(CastError.generic);
    }
  }

  bool _loadFail(CastError e) {
    error = e;
    status = CastMediaStatus.empty();
    notifyListeners();
    return false;
  }

  String _cuesLang = 'und';

  /// Subtitles for the TV, best first:
  ///  1. the phone-made subtitles the owner pushed with [sendPhoneSubtitles]
  ///  2. movie.srt / movie.vtt next to the video
  ///  3. the subtitles this app already generated offline for this video (English, Urdu or Hindi)
  Future<String?> _subtitleFor(Video v) async {
    try {
      final pushed = _cuesVtt;
      if (pushed != null) return _server.addText(pushed, 'text/vtt', 'vtt');
      final path = v.path;
      final dot = path.lastIndexOf('.');
      if (dot > 0) {
        final base = path.substring(0, dot);
        for (final ext in const ['srt', 'vtt', 'SRT', 'VTT']) {
          final f = File('$base.$ext');
          if (!await f.exists()) continue;
          final bytes = await f.readAsBytes();
          String text;
          try { text = utf8.decode(bytes); } on FormatException { text = latin1.decode(bytes); }
          final vtt = ext.toLowerCase() == 'srt' ? CastMime.srtToVtt(text) : text;
          return _server.addText(vtt, 'text/vtt', 'vtt');
        }
      }
      final saved = await AutoSubtitleGenerator.loadSavedSrt(v.uri);
      if (saved != null && saved.trim().isNotEmpty) {
        return _server.addText(CastMime.srtToVtt(saved), 'text/vtt', 'vtt');
      }
    } catch (_) {}
    return null;
  }

  /// Sends the subtitles that are on the phone right now (made offline by the speech model,
  /// in any language, or translated) to the TV. The video restarts on the TV at the same
  /// second, because a Chromecast takes a new subtitle track only with a new load.
  Future<bool> sendPhoneSubtitles(List<Cue> cues, {String lang = 'und'}) async {
    final v = _video;
    if (v == null || cues.isEmpty || !canSendSubtitles) return false;
    _cuesVtt = cuesToVtt(cues);
    _cuesLang = lang;
    return loadVideo(v, start: position, subsOn: true);
  }

  /// Subtitle size / colour / background on the TV. Applied at once, no restart.
  Future<void> setSubStyle(CastSubStyle style) async {
    subStyle = style;
    notifyListeners();
    final s = _session;
    if (s is CastSession) {
      try { await s.setSubtitleStyle(style); } catch (e) { debugPrint('cast style: $e'); }
    }
  }

  /// Playback speed on the TV (Chromecast and TV-browser). A TV that refuses shows a note.
  Future<void> setSpeed(double rate) async {
    final s = _session;
    speedNote = '';
    try {
      if (s is CastSession) {
        await s.setRate(rate);
      } else if (s is BrowserLinkSession) {
        await s.setRate(rate);
      } else {
        return;
      }
      speed = rate;
    } on CastException {
      speedNote = 'unsupported';
    } catch (e) {
      debugPrint('cast speed: $e');
    }
    notifyListeners();
  }

  /// Switches the audio track the TV reports (only when the TV lists two or more).
  Future<void> setAudioTrack(int id) async {
    final s = _session;
    if (s is! CastSession) return;
    try { await s.setAudioTrack(id, subtitlesOn: subtitlesOn && subtitleAvailable); } catch (e) { debugPrint('cast audio: $e'); }
  }

  // ---------------------------------------------------------------- controls

  Future<void> togglePlay() async {
    final s = _session;
    if (s == null) return;
    try {
      if (status.state == CastPlayerState.idle && _video != null) {
        final again = status.idleReason == 'FINISHED' ? Duration.zero : lastPosition;
        await loadVideo(_video!, start: again, subsOn: subtitlesOn);
      } else if (status.state == CastPlayerState.playing || status.state == CastPlayerState.buffering) {
        await s.pause();
      } else {
        await s.play();
      }
    } catch (e) {
      debugPrint('cast togglePlay: $e');
    }
  }

  Future<void> seekTo(Duration to) async {
    try { await _session?.seek(to); } catch (e) { debugPrint('cast seek: $e'); }
  }

  Future<void> seekRel(int seconds) {
    final max = status.durationMs > 0 ? status.durationMs : 1 << 40;
    return seekTo(Duration(milliseconds: (position.inMilliseconds + seconds * 1000).clamp(0, max).toInt()));
  }

  Future<void> setVolume(double v) async {
    volume = v.clamp(0.0, 1.0);
    notifyListeners();
    try { await _session?.setVolume(volume); } catch (e) { debugPrint('cast volume: $e'); }
  }

  Future<void> toggleMute() async {
    muted = !muted;
    notifyListeners();
    try { await _session?.setMuted(muted); } catch (e) { debugPrint('cast mute: $e'); }
  }

  Future<void> setSubtitles(bool on) async {
    subtitlesOn = on;
    notifyListeners();
    try { await _session?.setSubtitles(on); } catch (e) { debugPrint('cast subtitles: $e'); }
  }

  /// Ends casting. [stopApp] also closes the receiver app on the TV (back to its home screen).
  Future<void> disconnect({bool stopApp = true}) async {
    _userClosing = true;
    final p = position;
    if (p > Duration.zero) lastPosition = p;
    await _closeSession(stopApp: stopApp);
    await _server.stop();
    await _lockOff();
    phase = CastPhase.idle;
    status = CastMediaStatus.empty();
    device = null;
    nowTitle = '';
    error = CastError.none;
    reconnecting = false;
    _video = null;
    _cuesVtt = null;
    _cuesLang = 'und';
    notifyListeners();
  }

  Future<void> _closeSession({required bool stopApp}) async {
    await _evSub?.cancel();
    _evSub = null;
    final s = _session;
    _session = null;
    if (s == null) return;
    try { await s.close(stopApp: stopApp); } catch (_) {}
    await s.dispose();
  }

  // ---------------------------------------------------------------- events from the TV

  void _onEvent(CastEvent e) {
    switch (e.type) {
      case CastEventType.media:
        var m = e.media!;
        // The TV lists the tracks only in some status messages: keep the last list.
        if (m.audioTracks.isEmpty && status.audioTracks.isNotEmpty && m.mediaSessionId == status.mediaSessionId) {
          m = CastMediaStatus(
            state: m.state,
            positionMs: m.positionMs,
            durationMs: m.durationMs,
            idleReason: m.idleReason,
            mediaSessionId: m.mediaSessionId,
            audioTracks: status.audioTracks,
            activeTrackIds: m.activeTrackIds,
            at: m.at,
          );
        }
        status = m;
        if (m.positionMs > 0) lastPosition = Duration(milliseconds: m.positionMs);
        if (m.idleReason == 'ERROR') error = CastError.unsupported;
        notifyListeners();
      case CastEventType.volume:
        if (e.volume != null) volume = e.volume!;
        if (e.muted != null) muted = e.muted!;
        notifyListeners();
      case CastEventType.loadFailed:
        error = CastError.unsupported;
        notifyListeners();
      case CastEventType.closed:
        if (!_userClosing) unawaited(_reconnect());
    }
  }

  /// The Wi-Fi dropped or the TV slept for a moment: try to rejoin up to 3 times.
  /// The TV keeps playing meanwhile, so rejoining picks the same show up again.
  Future<void> _reconnect() async {
    final d = device;
    if (d == null || reconnecting) return;
    if (d.browser) {
      // The TV page has to be opened again by the owner: nothing to rejoin from here.
      await _evSub?.cancel();
      _evSub = null;
      final old = _session;
      _session = null;
      await old?.dispose();
      phase = CastPhase.error;
      error = CastError.lost;
      device = null;
      await _server.stop();
      await _lockOff();
      notifyListeners();
      return;
    }
    reconnecting = true;
    phase = CastPhase.connecting;
    await _evSub?.cancel();
    _evSub = null;
    final old = _session;
    _session = null;
    if (old != null) await old.dispose();
    notifyListeners();
    for (var i = 0; i < 3; i++) {
      await Future<void>.delayed(Duration(seconds: 2 + i * 2));
      if (_userClosing) {
        reconnecting = false;
        return;
      }
      final CastLink s = _newLink(d);
      try {
        await s.connect();
        _session = s;
        _evSub = s.events.listen(_onEvent);
        phase = CastPhase.connected;
        reconnecting = false;
        error = CastError.none;
        notifyListeners();
        return;
      } catch (_) {
        await s.dispose();
      }
    }
    reconnecting = false;
    phase = CastPhase.error;
    error = CastError.lost;
    device = null;
    await _server.stop();
    await _lockOff();
    notifyListeners();
  }
}
