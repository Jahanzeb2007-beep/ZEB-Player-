import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../engines/auto_engine.dart' show VideoProfile;
import '../../../engines/player_engine.dart' show Video;
import '../../smart/smart_sensors.dart';
import '../cast_discovery.dart' show CastNet;
import '../cast_models.dart';
import '../cast_session.dart';
import '../dlna_discovery.dart' as v1;
import 'browser_link_server.dart';
import 'cast_health_monitor.dart';
import 'cast_log.dart';
import 'cast_queue.dart';
import 'cast_remux_wrapper.dart';
import 'cast_transcode_wrapper.dart';
import 'cast_v2_models.dart';
import 'dlna_discovery.dart' as v2;
import 'dlna_session.dart' as v2s;
import 'format_doctor.dart';
import 'google_cast_advanced.dart';
import 'google_cast_audio_speed.dart';
import 'google_cast_connection_lifecycle.dart';
import 'google_cast_device_discovery.dart';
import 'google_cast_media_tracks.dart';
import 'protocol_selector.dart';
import 'roku_ecp_session.dart';
import 'room_aware_volume.dart';
import 'sleep_smart_cast.dart';
import 'tv_quirks.dart';
import 'tv_session.dart';
import 'video_transcode_policy.dart';

/// What [CastV2Hub.prepare] decided about a video before it is sent to the TV.
class CastPrepared {
  const CastPrepared({
    this.file,
    this.report,
    this.converted = false,
    this.convertFailed = false,
  });

  /// A converted copy to serve instead of the original (null = serve the original).
  final File? file;
  final DoctorReport? report;
  final bool converted, convertFailed;
}

/// One place that joins the Cast v2 helper files to the working Cast controller.
/// The controller keeps doing the casting; the hub adds: a format check + automatic
/// conversion, a log for support, connection quality, a play queue, per-TV memory, room-aware
/// volume, "pause when I fall asleep", automatic TV type detection, a quick scan and a backup
/// page for old TV browsers.
class CastV2Hub {
  CastV2Hub();

  final CastLog log = CastLog();
  final CastHealthMonitor health = CastHealthMonitor();
  final CastQueue queue = CastQueue();
  final FormatDoctor doctor = const FormatDoctor();
  final CastRemuxWrapper remux = CastRemuxWrapper(MethodChannelRemuxPlatform());
  final CastTranscodeWrapper transcoder = CastTranscodeWrapper(
    MethodChannelTranscodePlatform(),
  );
  final VideoTranscodePolicy _tcPolicy = const VideoTranscodePolicy();
  final List<String> steps = <String>[];

  DoctorReport? lastReport;
  String _lastCodec = '';
  String? _remuxJob;
  String? _transcodeJob;
  int _lastCommands = 0;
  TvQuirkStore? _quirkStore;
  final Map<String, Video> _videos = <String, Video>{};

  // ------------------------------------------------------------------ log + health

  void step(String s) {
    steps.add(s);
    if (steps.length > 12) steps.removeAt(0);
  }

  String diagnostics(CastDevice? d) => log.report(
    device: d?.name ?? 'none',
    protocol: d == null ? 'none' : _protocolOf(d).name,
    steps: steps,
  );

  void noteRoundTrip(Duration d) => health.recordRoundTrip(d);

  void noteStatus(CastMediaStatus before, CastMediaStatus now) {
    if (now.state == CastPlayerState.buffering &&
        before.state != CastPlayerState.buffering)
      health.recordBuffering();
  }

  CastHealthSnapshot snapshot() => health.snapshot();

  /// Writes what the TV says it can do into the support log (once per change).
  void noteCommands(int cmds) {
    if (cmds == 0 || cmds == _lastCommands) return;
    _lastCommands = cmds;
    final rate = GoogleCastMediaCommand.supports(
      cmds,
      GoogleCastMediaCommand.playbackRate,
    );
    log.add('info', 'TV commands=$cmds playbackRate=$rate');
  }

  // ------------------------------------------------------------------ queue

  String _idOf(Video v) => v.path.isNotEmpty ? v.path : v.uri;

  /// Adds [v] to the end of the queue (once). Returns true when it was added.
  bool queueAdd(Video v) {
    final id = _idOf(v);
    if (id.isEmpty || queue.items.any((x) => x.id == id)) return false;
    _videos[id] = v;
    queue.add(CastQueueItem(id: id, url: id, title: v.title));
    return true;
  }

  /// Marks [v] as the one playing now (adds it first when needed).
  void queueSelect(Video v) {
    queueAdd(v);
    final i = queue.items.indexWhere((x) => x.id == _idOf(v));
    if (i >= 0) queue.select(i);
  }

  int get queueLength => queue.items.length;
  int get _queueIndex {
    final cur = queue.current;
    return cur == null ? -1 : queue.items.indexWhere((x) => x.id == cur.id);
  }

  bool get hasNext => _queueIndex >= 0 && _queueIndex + 1 < queue.items.length;
  bool get hasPrevious => _queueIndex > 0;

  Video? queueNext() {
    final it = queue.next();
    return it == null ? null : _videos[it.id];
  }

  Video? queuePrevious() {
    final it = queue.previous();
    return it == null ? null : _videos[it.id];
  }

  // ------------------------------------------------------------------ what each TV taught us

  Future<TvQuirkStore?> _store() async {
    try {
      return _quirkStore ??= TvQuirkStore(
        await SharedPreferences.getInstance(),
      );
    } on Object {
      return null;
    }
  }

  String _key(CastDevice d) => d.host.isNotEmpty ? d.host : d.id;

  TvProtocol _protocolOf(CastDevice d) {
    if (d.roku) return TvProtocol.roku;
    if (d.dlna) return TvProtocol.dlna;
    if (d.browser) return TvProtocol.browserLink;
    return TvProtocol.cast;
  }

  Future<TvQuirkRecord?> quirk(CastDevice d) async {
    final s = await _store();
    if (s == null) return null;
    final k = _key(d);
    for (final r in await s.all()) {
      if (r.key == k) return r;
    }
    return null;
  }

  /// Remembers which way worked for this TV, and (after a failed play) which video codec it refused.
  Future<void> remember(CastDevice d, {bool failed = false}) async {
    final s = await _store();
    if (s == null) return;
    final r = await quirk(d) ?? TvQuirkRecord(key: _key(d));
    r.workingProtocol = _protocolOf(d);
    if (failed &&
        _lastCodec.isNotEmpty &&
        !r.failedCodecs.contains(_lastCodec)) {
      r.failedCodecs = <String>[...r.failedCodecs, _lastCodec];
    }
    await s.save(r);
  }

  // ------------------------------------------------------------------ format check + conversion

  static const Set<String> _directExt = {
    'mp4',
    'm4v',
    'webm',
    'mp3',
    'm4a',
    'aac',
    'ogg',
    'oga',
    'wav',
    'flac',
    'opus',
    '3gp',
  };

  MediaFacts _facts(Video v, VideoProfile? p) {
    final name = (v.path.isNotEmpty ? v.path : v.name).toLowerCase();
    final dot = name.lastIndexOf('.');
    final ext = dot < 0 ? '' : name.substring(dot + 1);
    String? vc, ac;
    var depth = 8;
    if (p != null && p.known) {
      final vm = p.videoMime.toLowerCase(), am = p.audioMime.toLowerCase();
      if (vm.contains('av01') || vm.contains('av1')) {
        vc = 'av1';
      } else if (vm.contains('hevc') || vm.contains('hvc1')) {
        vc = 'hevc';
      } else if (vm.contains('avc')) {
        vc = 'h264';
      } else if (vm.contains('vp9')) {
        vc = 'vp9';
      } else {
        vc = vm;
      }
      if (am.contains('eac3')) {
        ac = 'eac3';
      } else if (am.contains('ac3') || am.contains('ac-3')) {
        ac = 'ac3';
      } else if (am.contains('dts')) {
        ac = 'dts';
      } else if (am.contains('true')) {
        ac = 'truehd';
      } else if (am.contains('flac')) {
        ac = 'flac';
      } else if (am.contains('opus')) {
        ac = 'opus';
      } else if (am.contains('mp4a') || am.contains('aac')) {
        ac = 'aac';
      } else {
        ac = am;
      }
      if (p.hdr.isNotEmpty && p.hdr.toUpperCase() != 'SDR') depth = 10;
    }
    return MediaFacts(
      container: ext,
      videoCodec: vc,
      audioCodec: ac,
      bitDepth: depth,
      width: p?.width,
      height: p?.height,
      sizeBytes: v.size,
      isNetwork: v.path.isEmpty,
    );
  }

  /// Checks the video against the TV and, for a Chromecast that cannot play the file as it is,
  /// makes a TV-friendly copy (container change, or audio to AAC) before sending.
  /// Never throws: when conversion is not possible the original file is sent.
  Future<CastPrepared> prepare(
    Video v,
    CastDevice d,
    VideoProfile? profile, {
    required bool convert,
    void Function(double progress)? onProgress,
    TvLimits? tvLimits,
  }) async {
    final facts = _facts(v, profile);
    _lastCodec = (facts.videoCodec ?? '').toLowerCase();
    final q = await quirk(d);
    final failed = q?.failedCodecs ?? const <String>[];
    final chromecast = !(d.dlna || d.roku || d.kodi || d.browser);
    final ext = (facts.container ?? '').toLowerCase();
    final containerOk = !chromecast || ext.isEmpty || _directExt.contains(ext);
    final report = doctor.diagnose(
      facts,
      tvSupportsContainer: containerOk,
      tvSupportsVideo:
          (_lastCodec.isEmpty || !failed.contains(_lastCodec)) &&
          (tvLimits?.fits(facts) ?? true),
      tvCapabilitiesKnown: tvLimits != null,
    );
    lastReport = report;
    log.add(
      'info',
      'format check ${report.verdict.name}/${report.path.name}: ${report.reason}',
    );
    final needs =
        report.path == FormatPath.remux ||
        report.path == FormatPath.audioTranscode;
    // A video the TV cannot decode at all (AV1, 10-bit HEVC, a codec that failed before):
    // re-encode it to H.264 on the phone when the phone has an H.264 encoder.
    if (convert &&
        chromecast &&
        v.path.isNotEmpty &&
        report.path == FormatPath.incompatible) {
      return _transcode(v, report, facts, failed, onProgress, tvLimits);
    }
    if (!convert || !chromecast || v.path.isEmpty || !needs)
      return CastPrepared(report: report);
    return _convert(v, report, onProgress);
  }

  Future<CastPrepared> _convert(
    Video v,
    DoctorReport report,
    void Function(double progress)? onProgress,
  ) async {
    final src = v.path;
    final base = src
        .split('/')
        .last
        .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final dst =
        '${Directory.systemTemp.path}/zeb_cast_${v.modifiedAt}_${v.size}_$base.mp4';
    final out = File(dst);
    StreamSubscription<RemuxProgress>? sub;
    try {
      if (await out.exists() && await out.length() > 0) {
        log.add('info', 'reusing converted copy');
        return CastPrepared(file: out, report: report, converted: true);
      }
      sub = remux.progress.listen((e) {
        _remuxJob = e.jobId;
        onProgress?.call(e.progress);
      }, onError: (Object _) {});
      String path;
      try {
        path = report.path == FormatPath.audioTranscode
            ? await remux.audioToAac(src, dst)
            : await remux.remux(src, dst);
      } on RemuxException catch (e) {
        if (report.path == FormatPath.remux &&
            e.message.contains('audioToAac')) {
          log.add('info', 'audio needs AAC: ${e.message}');
          path = await remux.audioToAac(src, dst);
        } else {
          rethrow;
        }
      }
      final f = File(path);
      if (!await f.exists() || await f.length() == 0)
        throw RemuxException('empty output');
      log.add('info', 'converted ok');
      return CastPrepared(file: f, report: report, converted: true);
    } on Object catch (e) {
      // Also lands here before the native converter is installed (MissingPluginException).
      log.add('warn', 'convert failed: $e');
      try {
        if (await out.exists()) await out.delete();
      } on Object {
        // nothing to clean
      }
      return CastPrepared(report: report, convertFailed: true);
    } finally {
      _remuxJob = null;
      await sub?.cancel();
    }
  }

  /// Re-encodes the video to H.264 (phone encoder) when the policy says the TV needs it.
  /// Never throws: on any problem the original file is sent (convertFailed = true).
  Future<CastPrepared> _transcode(
    Video v,
    DoctorReport report,
    MediaFacts facts,
    List<String> failedCodecs,
    void Function(double progress)? onProgress, [
    TvLimits? tvLimits,
  ]) async {
    StreamSubscription<TranscodeProgress>? sub;
    File? out;
    try {
      final caps = await transcoder.capabilities();
      final plan = _tcPolicy.decide(
        facts: facts,
        failedCodecs: failedCodecs,
        caps: caps,
        tv: tvLimits,
      );
      log.add('info', 'transcode check: ${plan.reason}');
      if (!plan.needed) return CastPrepared(report: report);

      final src = v.path;
      final base = src
          .split('/')
          .last
          .replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
      final dst =
          '${Directory.systemTemp.path}/zeb_cast_tc_${v.modifiedAt}_${v.size}_${plan.maxHeight}_$base.mp4';
      out = File(dst);
      if (await out.exists() && await out.length() > 0) {
        log.add('info', 'reusing transcoded copy');
        return CastPrepared(file: out, report: report, converted: true);
      }
      sub = transcoder.progress.listen((e) {
        _transcodeJob = e.jobId;
        onProgress?.call(e.progress);
      }, onError: (Object _) {});
      final path = await transcoder.transcode(
        src,
        dst,
        maxHeight: plan.maxHeight,
        videoBitrate: plan.videoBitrate,
      );
      final f = File(path);
      if (!await f.exists() || await f.length() == 0)
        throw TranscodeException('empty output');
      log.add('info', 'transcoded ok to H.264 (${plan.maxHeight}p)');
      return CastPrepared(file: f, report: report, converted: true);
    } on Object catch (e) {
      // Also lands here before the native transcoder is installed (MissingPluginException).
      log.add('warn', 'transcode failed: $e');
      try {
        if (out != null && await out.exists()) await out.delete();
      } on Object {
        // nothing to clean
      }
      return CastPrepared(report: report, convertFailed: true);
    } finally {
      _transcodeJob = null;
      await sub?.cancel();
    }
  }

  Future<void> cancelConversion() async {
    final id = _remuxJob;
    if (id != null) {
      try {
        await remux.cancel(id);
      } on Object {
        // already finished
      }
    }
    final tid = _transcodeJob;
    if (tid != null) {
      try {
        await transcoder.cancel(tid);
      } on Object {
        // already finished
      }
    }
  }

  // ------------------------------------------------------------------ Chromecast helpers

  GoogleCastMessageTransport _transportFor(CastSession s) => _CastTransport(s);

  Future<void> setRate(CastSession s, double rate) async {
    final id = s.mediaSessionId;
    if (id == null) throw CastException('generic', 'no media session');
    await GoogleCastPlaybackRateController(
      transport: _transportFor(s),
      mediaSessionId: id,
    ).setRate(rate);
  }

  Future<void> selectAudio(
    CastSession s,
    int trackId, {
    required List<int> keep,
  }) async {
    final id = s.mediaSessionId;
    if (id == null) throw CastException('generic', 'no media session');
    await GoogleCastAudioTrackController(
      transport: _transportFor(s),
      mediaSessionId: id,
    ).selectAudioTrack(audioTrackId: trackId, activeTrackIds: keep);
  }

  Future<void> setVolumeOn(CastSession s, double level) =>
      GoogleCastAdvancedSession(
        transport: _transportFor(s),
        mediaSessionId: s.mediaSessionId ?? 0,
      ).setVolume(level);

  // ------------------------------------------------------------------ TV list (de-duplicated)

  final _ListTransport _discTransport = _ListTransport();
  late final GoogleCastDeviceDiscovery discovery = GoogleCastDeviceDiscovery(
    _discTransport,
  );
  final Map<String, CastDevice> _byId = <String, CastDevice>{};

  /// Gives the Chromecasts found so far to the v2 list keeper (one entry per TV, sorted).
  void pushChromecasts(List<CastDevice> list) {
    final disc = discovery;
    _byId.clear();
    final out = <GoogleCastDiscoveredDevice>[];
    for (final d in list) {
      final id = d.id.isNotEmpty ? d.id : d.host;
      _byId[id] = d;
      out.add(
        GoogleCastDiscoveredDevice(
          id: id,
          name: d.name.isNotEmpty ? d.name : d.host,
          model: d.model,
          ipAddress: d.host,
        ),
      );
    }
    _discTransport.push(out);
    if (!disc.isDiscovering) unawaited(disc.start());
  }

  Stream<List<CastDevice>> get chromecastUpdates => discovery.updates.map(
    (l) => <CastDevice>[
      for (final x in l)
        if (_byId[x.id] != null) _byId[x.id]!,
    ],
  );

  Future<void> stopDiscovery() => discovery.stop();

  // ------------------------------------------------------------------ keep-alive / rejoin

  _LifeTransport? _life;
  GoogleCastConnectionLifecycle? lifecycle;

  /// [open] opens the link to the TV (throws when it fails). The lifecycle calls it again,
  /// up to 3 times, after the connection is lost.
  void attachLifecycle({required Future<void> Function() open}) {
    final t = _LifeTransport(open);
    _life = t;
    lifecycle = GoogleCastConnectionLifecycle(
      transport: t,
      retryDelay: const Duration(seconds: 3),
    );
  }

  void connectionLost(String why) => _life?.lost(why);

  // ------------------------------------------------------------------ room-aware volume + sleep

  RoomAwareVolume? _room;
  SleepSmartCast? _sleep;
  StreamSubscription<SmartEvent>? _noiseSub, _motionSub;
  bool roomAware = false, sleepAware = false;
  DateTime? _stillSince;
  bool _sleepFired = false;
  double _preFade = 1;
  double Function()? _getVolume;
  Future<void> Function(double)? _setTvVolume;
  Future<void> Function()? _pauseTv;
  Duration Function()? _position;
  void Function(Duration)? _offer;

  /// Connects the volume / sleep helpers to the controller's own controls.
  void bind({
    required double Function() getVolume,
    required Future<void> Function(double v) setTvVolume,
    required Future<void> Function() pauseTv,
    required Duration Function() position,
    required void Function(Duration at) offerResume,
  }) {
    _getVolume = getVolume;
    _setTvVolume = setTvVolume;
    _pauseTv = pauseTv;
    _position = position;
    _offer = offerResume;
    _room = RoomAwareVolume(_VolumeOut(setTvVolume));
    _sleep = SleepSmartCast(_SleepActions(this));
  }

  /// The owner moved the TV volume by hand: the helper leaves it alone for a while.
  void userChangedVolume(double v) => _room?.userChangedVolume(v);

  Future<void> setRoomAware(bool on) async {
    roomAware = on;
    _room?.enabled = on;
    await _noiseSub?.cancel();
    _noiseSub = null;
    if (on) {
      try {
        _room?.userChangedVolume(_getVolume?.call() ?? 0.4);
        await SmartSensors.instance.acquire('cast_noise', mic: true);
        _noiseSub = SmartSensors.instance.events.listen((e) {
          final r = _room;
          if (e is MicEvent && e.db.isFinite && r != null)
            unawaited(r.onNoise(e.db));
        });
      } on Object {
        roomAware = false;
        _room?.enabled = false;
      }
    } else {
      try {
        await SmartSensors.instance.release('cast_noise');
      } on Object {
        // sensor already off
      }
    }
  }

  Future<void> setSleepAware(bool on) async {
    sleepAware = on;
    _sleep?.enabled = on;
    await _motionSub?.cancel();
    _motionSub = null;
    _stillSince = null;
    _sleepFired = false;
    if (on) {
      try {
        await SmartSensors.instance.acquire('cast_sleep', motion: true);
        _motionSub = SmartSensors.instance.events.listen(_onMotion);
      } on Object {
        sleepAware = false;
        _sleep?.enabled = false;
      }
    } else {
      _sleep?.onAwake();
      try {
        await SmartSensors.instance.release('cast_sleep');
      } on Object {
        // sensor already off
      }
    }
  }

  void _onMotion(SmartEvent e) {
    if (e is! MotionEvent) return;
    if (!e.still) {
      _stillSince = null;
      _sleepFired = false;
      _sleep?.onAwake();
      return;
    }
    final now = DateTime.now();
    final since = _stillSince ??= now;
    if (!_sleepFired && now.difference(since) >= const Duration(minutes: 5)) {
      _sleepFired = true;
      _sleep?.onSleepDetected(() async => _position?.call() ?? Duration.zero);
    }
  }

  Future<void> _fade() async {
    final set = _setTvVolume;
    final start = _getVolume?.call() ?? 1.0;
    _preFade = start;
    if (set == null) return;
    for (var i = 1; i <= 5; i++) {
      await set(start * (1 - (i / 5) * 0.9));
      await Future<void>.delayed(const Duration(milliseconds: 600));
    }
  }

  /// After "resume": the volume goes back to what it was before the fade.
  Future<void> restoreVolume() async => _setTvVolume?.call(_preFade);

  // ------------------------------------------------------------------ which kind of TV is this?

  /// The owner typed an address. Chromecast, Roku or DLNA? Tries them in order (the way that
  /// worked last time for this address goes first) and returns a device ready to connect to,
  /// or null when nothing answered.
  Future<CastDevice?> detectDevice(String ip) async {
    v2.DlnaEndpoint? found;
    final factories = <TvSessionFactory>[
      _Probe(
        TvProtocol.cast,
        (d) => _FnSession(TvProtocol.cast, d, () async {
          final s = await Socket.connect(
            ip,
            8009,
            timeout: const Duration(seconds: 3),
          );
          s.destroy();
        }),
      ),
      _Probe(TvProtocol.roku, (d) => RokuEcpSession(d)),
      _Probe(
        TvProtocol.dlna,
        (d) => _FnSession(TvProtocol.dlna, d, () async {
          final eps = await const v2.DlnaDiscovery().discover();
          final hit = eps.where((e) => e.host == ip).toList();
          if (hit.isEmpty) throw StateError('not a DLNA renderer');
          final s = v2s.DlnaSession(d, hit.first);
          try {
            final r = await s.connect();
            if (!r.isSuccess) throw StateError('DLNA description unreadable');
            found = hit.first;
          } finally {
            await s.dispose();
          }
        }),
      ),
    ];
    final q = await quirk(CastDevice(id: ip, name: ip, host: ip));
    final first = q?.workingProtocol;
    final order = <TvProtocol>{
      if (first != null) first,
      TvProtocol.cast,
      TvProtocol.roku,
      TvProtocol.dlna,
    }.toList();
    final r = await ProtocolSelector(factories).connect(
      TvDevice(id: ip, name: ip, host: ip),
      order: order,
    );
    final session = r.value;
    if (!r.isSuccess || session == null) {
      log.add('warn', 'detect $ip: ${r.error}');
      return null;
    }
    final p = session.protocol;
    await session.dispose();
    log.add('info', 'detect $ip: ${p.name}');
    switch (p) {
      case TvProtocol.roku:
        return CastDevice(
          id: 'roku:$ip',
          name: 'Roku $ip',
          host: ip,
          port: 8060,
          model: 'Roku',
          roku: true,
          manual: true,
        );
      case TvProtocol.dlna:
        final ep = found;
        return ep == null ? null : _describe(ep.location);
      default:
        return CastDevice(id: ip, name: ip, host: ip, manual: true);
    }
  }

  /// One quick look for DLNA TVs on the Wi-Fi (used when the normal search found nothing).
  Future<List<CastDevice>> quickScan() async {
    final eps = await const v2.DlnaDiscovery().discover();
    final list = await Future.wait(eps.map((e) => _describe(e.location)));
    final out = <CastDevice>[];
    for (final d in list) {
      if (d != null && !out.any((x) => x.host == d.host)) out.add(d);
    }
    log.add('info', 'quick scan found ${out.length}');
    return out;
  }

  static List<TvDevice> asTv(List<CastDevice> l) => <TvDevice>[
    for (final d in l)
      TvDevice(
        id: d.id,
        name: d.name,
        host: d.host,
        port: d.port,
        protocol: TvProtocol.dlna,
      ),
  ];

  Future<CastDevice?> _describe(Uri loc) async {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      final req = await c.getUrl(loc).timeout(const Duration(seconds: 4));
      final res = await req.close().timeout(const Duration(seconds: 4));
      final body = await utf8.decoder
          .bind(res)
          .join()
          .timeout(const Duration(seconds: 4));
      return v1.DlnaDiscovery.parseDescription(body, loc.toString());
    } on Object {
      return null;
    } finally {
      c.close(force: true);
    }
  }

  // ------------------------------------------------------------------ backup page for old TV browsers

  BrowserLinkServer? _backup;

  Future<void> stopBackupPage() async {
    final s = _backup;
    _backup = null;
    await s?.dispose();
  }

  /// A plain player page (works in very old TV browsers). Only the TV at [tvIp] may open it.
  Future<Uri?> startBackupPage(String tvIp, String videoUrl) async {
    await stopBackupPage();
    final lan = await CastNet.lanIp();
    if (lan == null) return null;
    final s = BrowserLinkServer(allowedTvIp: tvIp);
    final u = await s.start();
    _backup = s;
    return u.replace(
      host: lan,
      queryParameters: <String, String>{'src': videoUrl},
    );
  }

  // ------------------------------------------------------------------ end of casting

  Future<void> onDisconnect() async {
    queue.clear();
    _videos.clear();
    health.reset();
    await stopBackupPage();
    await setRoomAware(false);
    await setSleepAware(false);
  }
}

// ==================================================================== small adapters

class _CastTransport implements GoogleCastMessageTransport {
  _CastTransport(this._s);
  final CastSession _s;

  @override
  Future<Map<String, Object?>> request({
    required String namespace,
    required Map<String, Object?> message,
    Duration timeout = const Duration(seconds: 8),
  }) async {
    final r = await _s.rawRequest(namespace, message, timeout: timeout);
    return r.cast<String, Object?>();
  }
}

class _ListTransport implements GoogleCastDiscoveryTransport {
  final StreamController<List<GoogleCastDiscoveredDevice>> _c =
      StreamController<List<GoogleCastDiscoveredDevice>>.broadcast();

  @override
  Stream<List<GoogleCastDiscoveredDevice>> get deviceUpdates => _c.stream;

  // The controller runs the actual searching; this only receives its results.
  @override
  Future<void> startDiscovery() async {}

  @override
  Future<void> stopDiscovery() async {}

  void push(List<GoogleCastDiscoveredDevice> l) {
    if (!_c.isClosed) _c.add(l);
  }
}

class _LifeTransport implements GoogleCastConnectionTransport {
  _LifeTransport(this._open);
  final Future<void> Function() _open;
  final StreamController<GoogleCastConnectionEvent> _events =
      StreamController<GoogleCastConnectionEvent>.broadcast();

  @override
  Stream<GoogleCastConnectionEvent> get connectionEvents => _events.stream;

  @override
  Future<void> connect(String deviceId) async {
    await _open();
    if (!_events.isClosed) _events.add(const GoogleCastConnectionEvent(true));
  }

  // The controller closes the link itself; nothing more to do here.
  @override
  Future<void> disconnect() async {}

  void lost(String why) {
    if (!_events.isClosed)
      _events.add(GoogleCastConnectionEvent(false, reason: why));
  }
}

class _VolumeOut implements TvVolumeOutput {
  _VolumeOut(this._f);
  final Future<void> Function(double) _f;

  @override
  Future<void> setVolume(double volume) => _f(volume);
}

class _SleepActions implements SleepCastActions {
  _SleepActions(this._h);
  final CastV2Hub _h;

  @override
  Future<void> fadeVolume() => _h._fade();

  @override
  Future<void> pause() async => _h._pauseTv?.call();

  @override
  Future<void> offerResume(Duration position) async =>
      _h._offer?.call(position);
}

class _Probe implements TvSessionFactory {
  _Probe(this.protocol, this._make);
  @override
  final TvProtocol protocol;
  final TvSession Function(TvDevice) _make;

  @override
  Future<TvResult<TvSession>> create(TvDevice device) async =>
      TvResult<TvSession>.success(_make(device));
}

/// A session that can only answer "is something there?" (used to tell the TV types apart).
class _FnSession implements TvSession {
  _FnSession(this.protocol, this.device, this._probe);
  @override
  final TvProtocol protocol;
  @override
  final TvDevice device;
  final Future<void> Function() _probe;

  @override
  Set<TvCapability> get capabilities => const <TvCapability>{};

  @override
  Future<TvResult<void>> connect() async {
    try {
      await _probe();
      return const TvResult<void>.success(null);
    } on Object catch (e) {
      return TvResult<void>.failure(
        TvError('probe', 'No answer on ${protocol.name}', cause: e),
      );
    }
  }

  Future<TvResult<T>> _no<T>() async =>
      TvResult<T>.failure(const TvError('probe', 'probe only'));

  @override
  Future<TvResult<void>> play() => _no<void>();
  @override
  Future<TvResult<void>> pause() => _no<void>();
  @override
  Future<TvResult<void>> stop() => _no<void>();
  @override
  Future<TvResult<void>> seek(Duration position) => _no<void>();
  @override
  Future<TvResult<void>> setVolume(double volume) => _no<void>();
  @override
  Future<TvResult<void>> setMuted(bool muted) => _no<void>();
  @override
  Future<TvResult<TvPosition>> getPosition() => _no<TvPosition>();
  @override
  Future<void> dispose() async {}
}
