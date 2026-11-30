import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../engines/player_engine.dart' show Video;
import 'cast_discovery.dart';
import 'cast_media_server.dart';
import 'cast_models.dart';
import 'cast_session.dart';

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
  final _server = CastMediaServer();
  CastSession? _session;
  StreamSubscription<CastEvent>? _evSub;
  StreamSubscription<List<CastDevice>>? _devSub;
  Timer? _scanStop;
  Video? _video;
  String? _lanIp;
  bool _userClosing = false, _permDenied = false;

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
    await _devSub?.cancel();
    _devSub = _disc.stream.listen((l) {
      devices = l;
      notifyListeners();
    });
    try {
      await _disc.start(bindIp: ip);
    } catch (_) {
      scanning = false;
      error = CastError.generic;
      notifyListeners();
      return;
    }
    _scanStop?.cancel();
    _scanStop = Timer(const Duration(seconds: 12), stopScan);
  }

  Future<void> stopScan() async {
    _scanStop?.cancel();
    if (!scanning) return;
    await _disc.stop();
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
    final s = CastSession(d);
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
    _video = v;
    error = CastError.none;
    status = CastMediaStatus(state: CastPlayerState.loading, at: DateTime.now());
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
        _server.allowOnly(d.host);
        type = CastMime.forName(v.path);
        url = _server.addFile(f, type);
        sub = await _subtitleFor(v.path);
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
        subtitleOn: subsOn,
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

  /// movie.srt / movie.vtt next to the video. Local files only (no online subtitle search).
  Future<String?> _subtitleFor(String path) async {
    try {
      final dot = path.lastIndexOf('.');
      if (dot < 0) return null;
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
    } catch (_) {}
    return null;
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
        final m = e.media!;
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
      final s = CastSession(d);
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
