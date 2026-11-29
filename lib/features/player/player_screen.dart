import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/audio_fx.dart';
import '../../engines/auto_engine.dart' show VideoProfile;
import '../../engines/player_engine.dart';
import '../../data/services/playback_recorder.dart';
import '../../engines/zeb_engine.dart';
import 'subtitles.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/stability/stability_runtime.dart';
import '../../core/stability/engine_guard.dart';
import '../../core/stability/playback_tuning_constants.dart';

enum AspectMode { fit, fill, r16x9, stretch, reel }

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.video});
  final Video video;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  static const _sys = MethodChannel('zeb/system');
  static const _media = MethodChannel('zeb/media');
  static const _remote = MethodChannel('zeb/remote');

  PlayerEngine? engine;
  EngineKind? kind;
  List<EngineKind> queue = [];
  VideoProfile prof = VideoProfile.empty();
  AudioFx fx = const AudioFx();
  List<Cue> cues = [];
  SharedPreferences? prefs;
  Timer? timer, sleepTimer, hudTimer;

  // Subtitles
  bool subsOn = true, subBg = true;
  double subSize = 20;
  int subColor = 0xFFFFFFFF, subDelayMs = 0;

  // Dual subtitles: an optional second track (e.g. a translation) shown
  // above the primary line at the same time. Off by default; the user loads
  // a second file explicitly from the Subtitles sheet.
  List<Cue> cues2 = [];
  bool subs2On = false;

  // Gestures and options (all switchable in Settings)
  bool gSeek = true, gBright = true, gVol = true, gDtap = true, gZoom = true, bgPlay = false, autoPip = false;

  AspectMode mode = AspectMode.fit;
  double zoom = 1, _baseZoom = 1, speed = 1;
  bool menuOpen = false;
  bool controls = true, locked = false, switching = false, failedAll = false;
  // While the screen is locked nothing is drawn. One tap shows only a lock icon for a moment;
  // tapping that icon unlocks.
  bool _lockIconShown = false;
  Timer? _lockIconTimer;
  bool _remembered = false, _applied = false, _fallbackInProgress = false;
  final EngineAttemptTracker _attemptedEngines = EngineAttemptTracker();
  DateTime _touched = DateTime.now();
  Duration resume = Duration.zero;
  Duration? _lastPos, a, b, seekPreview;
  int _waited = 0, _stall = 0, _tickN = 0, sdk = 21;
  String? hud;
  double brightness = .5, volume = .5;

  // gesture scratch
  String? _g;
  double _gDx = 0;
  Duration _gStart = Duration.zero;
  bool _gLeft = true;
  Offset _tapAt = Offset.zero;

  String get key => 'pos:${widget.video.uri}';
  late final PlaybackRecorder rec = PlaybackRecorder(uriOrPath: widget.video.path.isNotEmpty ? widget.video.path : widget.video.uri);
  bool _recBegun = false;

  @override
  void initState() {
    super.initState();
    StabilityRuntime.onMemoryPressure = _onMemoryPressure;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _init();
  }

  Future<void> _init() async {
    final p = prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    resume = Duration(milliseconds: p.getInt(key) ?? 0);
    final dbResume = await rec.resumeMs(); // User Data database (rename-proof)
    if (!mounted) return;
    if (dbResume != null) resume = Duration(milliseconds: dbResume);
    subsOn = p.getBool('subs_on') ?? true;
    subBg = p.getBool('sub_bg') ?? true;
    subSize = p.getDouble('sub_size') ?? 20;
    subColor = p.getInt('sub_color') ?? 0xFFFFFFFF;
    subDelayMs = p.getInt('sub_delay') ?? 0;
    gSeek = p.getBool('g_seek') ?? true;
    gBright = p.getBool('g_bright') ?? true;
    gVol = p.getBool('g_vol') ?? true;
    gDtap = p.getBool('g_dtap') ?? true;
    gZoom = p.getBool('g_zoom') ?? true;
    bgPlay = p.getBool('bg_play') ?? false;
    autoPip = p.getBool('auto_pip') ?? false;
    fx = await AudioFx.load();
    if (!mounted) return;
    try {
      sdk = await _sys.invokeMethod<int>('sdk') ?? 21;
      brightness = (await _sys.invokeMethod<double>('getBrightness')) ?? .5;
      volume = (await _sys.invokeMethod<double>('getVolume')) ?? .5;
      await _sys.invokeMethod('keepOn', {'on': true});
      await _sys.invokeMethod('autoPip', {'on': autoPip});
      if (bgPlay) await _sys.invokeMethod('bgStart', {'title': widget.video.name});
    } catch (_) {}
    if (!mounted) return;
    // Notification Play/Pause/Stop buttons (only relevant while bg_play is on;
    // harmless no-op otherwise since nothing calls this channel then).
    _remote.setMethodCallHandler((call) async {
      final e = engine;
      if (e == null) return;
      switch (call.method) {
        case 'toggle':
          EngineGuard.run(e.runtimeType.toString(), 'remote-toggle', () => e.setPlaying(!e.playing));
        case 'stop':
          if (mounted) Navigator.of(context).maybePop();
      }
    });
    prof = await ZebEngine.analyze(widget.video);
    if (!mounted) return;
    queue = await ZebEngine.plan(widget.video, prof, fx);
    if (!mounted) return;
    _autoSubtitle();
    if (!mounted) return;
    await _next();
    if (!mounted) return;
    timer = Timer.periodic(Duration(milliseconds: PlaybackTuningConstants.playerTickMs), (_) => _tick());
  }

  Future<List<Cue>> _parseSubtitleCached(String raw) async {
    final key = '${raw.length}:${raw.hashCode}';
    final cached = StabilityCaches.subtitles.get(key);
    if (cached is List<Cue>) return cached;
    final parsed = raw.length > 64 * 1024 ? await parseSubtitlesOffThread(raw) : parseSubtitles(raw);
    StabilityCaches.subtitles.put(key, parsed);
    return parsed;
  }

  Future<void> _autoSubtitle() async {
    try {
      final t = await _media.invokeMethod<String>('findSubtitle', {'path': widget.video.path});
      if (t != null && t.isNotEmpty && mounted) {
        final parsed = await _parseSubtitleCached(t);
        if (mounted) setState(() => cues = parsed);
      }
    } catch (e) { debugPrint('Subtitle load failed: $e'); }
  }

  Future<void> _next() async {
    while (queue.isNotEmpty) {
      final candidate = queue.removeAt(0);
      if (_attemptedEngines.contains(candidate.name)) continue;
      await _use(candidate);
      return;
    }
    if (mounted) setState(() { engine = null; failedAll = true; });
  }

  void _onMemoryPressure() {
    final current = engine;
    if (current != null) {
      EngineGuard.run(current.runtimeType.toString(), 'memory-pressure-tune', current.applyPowerTuning);
    }
  }

  Future<void> _use(EngineKind k) async {
    if (!_attemptedEngines.begin(k.name)) return;
    switching = true;
    final old = engine;
    try { if (old != null && old.ready) resume = old.position; } catch (_) {}
    setState(() => engine = null);
    if (old != null) await EngineGuard.run(old.runtimeType.toString(), 'switch-dispose', old.dispose);
    if (!mounted) return;
    _waited = 0; _stall = 0; _lastPos = null; _remembered = false; _applied = false;
    final opened = await EngineGuard.capture<PlayerEngine>(k.name, 'open', () async => ZebEngine.open(k, widget.video, fx));
    if (!mounted) { if (opened != null) await EngineGuard.run(opened.runtimeType.toString(), 'late-dispose', opened.dispose); return; }
    if (opened == null) { switching = false; await _next(); return; }
    setState(() { kind = k; engine = opened; });
    switching = false;
  }

  String _codecSig() => '${prof.videoMime}|${prof.audioMime}|${prof.container}';

  void _fail() {
    if (_fallbackInProgress || switching || !mounted) return;
    _fallbackInProgress = true;
    final k = kind;
    if (k != null) {
      ZebEngine.markBad(widget.video, k);
      rec.engineResult(k.name, false, codecSignature: _codecSig());
    }
    _next().whenComplete(() { _fallbackInProgress = false; });
  }

  void _tick() {
    final e = engine;
    if (e == null || switching || !mounted) return;
    try {
    if (e.ready) {
      if (!_applied) {
        _applied = true;
        if (resume > Duration.zero) { EngineGuard.run(e.runtimeType.toString(), 'seek-resume', () => e.seek(resume)); resume = Duration.zero; }
        if (speed != 1) EngineGuard.run(e.runtimeType.toString(), 'set-speed', () => e.setSpeed(speed));
        EngineGuard.run(e.runtimeType.toString(), 'embedded-subtitles', () => e.setEmbeddedSubtitles(subsOn));
      } else {
        final pos = e.position;
        if (++_tickN % 4 == 0) prefs?.setInt(key, pos.inMilliseconds);
        if (_tickN % 20 == 0) rec.tick(pos, e.duration, playing: e.playing);
        if (e.playing && seekPreview == null) {
          if (_lastPos != null && pos == _lastPos) {
            if (++_stall >= PlaybackTuningConstants.repeatedStallTicks) { _fail(); return; } // silent switch to the next engine
          } else { _stall = 0; }
        }
        _lastPos = pos;
        if (!_remembered && e.playing && pos > const Duration(seconds: 4)) {
          _remembered = true;
          if (kind != null) {
            ZebEngine.remember(widget.video, kind!);
            rec.engineResult(kind!.name, true, codecSignature: _codecSig());
            if (!_recBegun) { _recBegun = true; rec.begin(engine: kind!.name); }
          }
        }
        if (a != null && b != null && pos >= b!) EngineGuard.run(e.runtimeType.toString(), 'loop-seek', () => e.seek(a!));
      }
    } else if (e.failed || ++_waited > PlaybackTuningConstants.startupWaitTicks) {
      _fail();
      return;
    }
    if (controls && !menuOpen && DateTime.now().difference(_touched).inSeconds >= 4 && e.playing) controls = false;
    setState(() {});
    } catch (error) {
      debugPrint('ZEB player engine tick failed: $error');
      _fail();
    }
  }

  @override
  void dispose() {
    _remote.setMethodCallHandler(null);
    StabilityRuntime.onMemoryPressure = null;
    timer?.cancel(); sleepTimer?.cancel(); hudTimer?.cancel(); _lockIconTimer?.cancel();
    Duration? pos;
    try { if (engine?.ready == true) pos = engine!.position; } catch (_) { pos = null; }
    if (pos != null) prefs?.setInt(key, pos.inMilliseconds);
    if (pos != null) rec.end(pos);
    final closingEngine = engine;
    engine = null;
    if (closingEngine != null) EngineGuard.run(closingEngine.runtimeType.toString(), 'dispose', closingEngine.dispose);
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _sys.invokeMethod('keepOn', {'on': false}).catchError((_) {});
    _sys.invokeMethod('autoPip', {'on': false}).catchError((_) {});
    _sys.invokeMethod('bgStop').catchError((_) {});
    super.dispose();
  }

  // ---------- helpers ----------
  void _touch() { _touched = DateTime.now(); }
  void _showHud(String t) {
    hudTimer?.cancel();
    setState(() => hud = t);
    hudTimer = Timer(const Duration(milliseconds: 900), () { if (mounted) setState(() => hud = null); });
  }

  void _seekRel(int sec) {
    final e = engine;
    if (e == null || !e.ready) return;
    final t = e.position + Duration(seconds: sec);
    final clamped = Duration(milliseconds: t.inMilliseconds.clamp(0, math.max(0, e.duration.inMilliseconds)));
    EngineGuard.run(e.runtimeType.toString(), 'gesture-seek', () => e.seek(clamped));
    _showHud('${sec > 0 ? '+' : ''}$sec s');
  }

  Future<void> _setSpeed(double s) async {
    speed = s;
    final current = engine;
    if (current != null) await EngineGuard.run(current.runtimeType.toString(), 'set-speed', () => current.setSpeed(s));
    setState(() {});
  }

  Future<void> _fxChanged() async {
    await fx.save();
    final e = engine;
    if (e == null) return;
    if (!fx.active || e.supportsAudioFx) {
      await EngineGuard.run(e.runtimeType.toString(), 'apply-audio', () => e.applyAudio(fx));
    } else {
      // The current engine cannot apply audio filters: silently move to one that can.
      queue = await ZebEngine.plan(widget.video, prof, fx);
      await _next();
    }
  }

  // ---------- gestures ----------
  void _onScaleStart(ScaleStartDetails d, double w) {
    _baseZoom = zoom; _g = null; _gDx = 0;
    _gStart = engine?.position ?? Duration.zero;
    _gLeft = d.localFocalPoint.dx < w / 2;
  }

  void _onScaleUpdate(ScaleUpdateDetails d, Size s) {
    final e = engine;
    if (e == null || !e.ready) return;
    if (d.pointerCount >= 2) {
      if (gZoom) setState(() => zoom = (_baseZoom * d.scale).clamp(1.0, 4.0));
      return;
    }
    _gDx += d.focalPointDelta.dx;
    if (_g == null) {
      final dy = (d.localFocalPoint.dy - (s.height / 2)).abs();
      if (d.focalPointDelta.distance < 0.5 && dy >= 0) return;
      _g = d.focalPointDelta.dx.abs() > d.focalPointDelta.dy.abs() ? 'seek' : 'vert';
    }
    if (_g == 'seek' && gSeek) {
      final ms = (_gStart.inMilliseconds + _gDx * 120).round().clamp(0, e.duration.inMilliseconds);
      setState(() => seekPreview = Duration(milliseconds: ms));
    } else if (_g == 'vert') {
      final delta = -d.focalPointDelta.dy / (s.height * .8);
      if (_gLeft && gBright) {
        brightness = (brightness + delta).clamp(0.02, 1.0);
        _sys.invokeMethod('setBrightness', {'v': brightness});
        _showHud('Brightness ${(brightness * 100).round()}%');
      } else if (!_gLeft && gVol) {
        volume = (volume + delta).clamp(0.0, 1.0);
        _sys.invokeMethod('setVolume', {'v': volume});
        _showHud('Volume ${(volume * 100).round()}%');
      }
    }
  }

  void _onScaleEnd(ScaleEndDetails d) {
    final p = seekPreview;
    if (p != null) { final current = engine; if (current != null) EngineGuard.run(current.runtimeType.toString(), 'preview-seek', () => current.seek(p)); seekPreview = null; }
    _g = null;
    setState(() {});
  }

  void _onDoubleTap(double w) {
    final e = engine;
    if (e == null || !gDtap) return;
    final x = _tapAt.dx;
    if (x < w / 3) { _seekRel(-10); }
    else if (x > 2 * w / 3) { _seekRel(10); }
    else { EngineGuard.run(e.runtimeType.toString(), 'toggle', () => e.setPlaying(!e.playing)); }
  }

  // ---------- screen size (one tap) ----------
  /// One tap on the screen button: enlarge the picture to fill the whole screen; tap again and
  /// it goes back to its original (normal) shape. No menu. Long-press opens the old options.
  void _toggleEnlarge() {
    _touch();
    final t = UiStrings.of(context);
    final wasReel = mode == AspectMode.reel;
    final enlarge = mode == AspectMode.fit;
    setState(() { mode = enlarge ? AspectMode.fill : AspectMode.fit; zoom = 1; });
    if (wasReel) SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _showHud(enlarge ? t.enlarged : t.original);
  }

  // ---------- lock ----------
  void _lock() => setState(() { locked = true; controls = false; _lockIconShown = false; });

  void _unlock() {
    _lockIconTimer?.cancel();
    setState(() { locked = false; _lockIconShown = false; controls = true; });
    _touch();
  }

  void _peekLockIcon() {
    _lockIconTimer?.cancel();
    setState(() => _lockIconShown = true);
    _lockIconTimer = Timer(const Duration(seconds: 3), () { if (mounted) setState(() => _lockIconShown = false); });
  }

  // ---------- sheets ----------
  Future<void> _sheet(Widget Function(StateSetter) body) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => StatefulBuilder(builder: (c, set) => SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: SingleChildScrollView(child: body(set))))),
      );

  void _speedSheet() => _sheet((set) => Column(mainAxisSize: MainAxisSize.min, children: [
        Text(UiStrings.of(context).speed),
        Wrap(spacing: 8, children: [
          for (final s in const [0.25, 0.5, 0.75, 1.0, 1.25, 1.5, 2.0, 3.0, 4.0])
            ChoiceChip(label: Text('${s}x'), selected: speed == s, onSelected: (_) { _setSpeed(s); set(() {}); }),
        ]),
      ]));

  void _aspectSheet() => _sheet((set) => Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Screen'),
        Wrap(spacing: 8, children: [
          for (final m in const [
            (AspectMode.fit, 'Fit'), (AspectMode.fill, 'Fill'), (AspectMode.r16x9, '16:9'), (AspectMode.stretch, 'Stretch'),
          ])
            ChoiceChip(label: Text(m.$2), selected: mode == m.$1, onSelected: (_) { setState(() { mode = m.$1; zoom = 1; }); set(() {}); }),
          ChoiceChip(
            label: const Text('Reel 9:16'),
            selected: mode == AspectMode.reel,
            onSelected: (_) {
              setState(() { mode = AspectMode.reel; zoom = 1; });
              SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
              set(() {});
            },
          ),
          ActionChip(
            avatar: const Icon(Icons.tv, size: 18),
            label: const Text('TV (landscape)'),
            onPressed: () {
              setState(() { mode = AspectMode.fit; zoom = 1; });
              SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
              Navigator.pop(context);
            },
          ),
        ]),
      ]));

  void _subSheet() => _sheet((set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(UiStrings.of(context).subtitles)),
          Switch(value: subsOn, onChanged: (v) { _toggleSubs(v); set(() {}); }),
        ]),
        Text(cues.isEmpty ? 'No subtitle file loaded.' : '${cues.length} lines loaded.', style: const TextStyle(fontSize: 12)),
        OutlinedButton.icon(
          icon: const Icon(Icons.folder_open),
          label: const Text('Load subtitle file (SRT, VTT, ASS)'),
          onPressed: () async {
            final text = await _media.invokeMethod<String>('pickSubtitle');
            if (text != null && mounted) { final parsed = await _parseSubtitleCached(text); if (!mounted) return; setState(() { cues = parsed; subsOn = true; }); set(() {}); }
          },
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Expanded(child: Text('Dual subtitles (second language)')),
          Switch(
            value: subs2On,
            onChanged: cues2.isEmpty ? null : (v) { setState(() => subs2On = v); set(() {}); },
          ),
        ]),
        Text(cues2.isEmpty ? 'No second subtitle track loaded.' : '${cues2.length} lines loaded.', style: const TextStyle(fontSize: 12)),
        OutlinedButton.icon(
          icon: const Icon(Icons.library_add),
          label: const Text('Load second subtitle track'),
          onPressed: () async {
            final text = await _media.invokeMethod<String>('pickSubtitle');
            if (text != null && mounted) { final parsed = await _parseSubtitleCached(text); if (!mounted) return; setState(() { cues2 = parsed; subs2On = true; }); set(() {}); }
          },
        ),
        Text('Size ${subSize.round()}'),
        Slider(min: 12, max: 44, value: subSize, onChanged: (v) { setState(() => subSize = v); set(() {}); },
            onChangeEnd: (v) => prefs?.setDouble('sub_size', v)),
        Text('Delay ${(subDelayMs / 1000).toStringAsFixed(1)} s'),
        Slider(min: -10000, max: 10000, divisions: 200, value: subDelayMs.toDouble(),
            onChanged: (v) { setState(() => subDelayMs = v.round()); set(() {}); },
            onChangeEnd: (v) => prefs?.setInt('sub_delay', v.round())),
        Wrap(spacing: 8, children: [
          for (final c in const [0xFFFFFFFF, 0xFFFFEB3B, 0xFF80DEEA, 0xFFA5D6A7])
            GestureDetector(
              onTap: () { setState(() => subColor = c); prefs?.setInt('sub_color', c); set(() {}); },
              child: CircleAvatar(backgroundColor: Color(c), radius: 14, child: subColor == c ? const Icon(Icons.check, size: 16, color: Colors.black) : null),
            ),
        ]),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Dark background'), value: subBg,
            onChanged: (v) { setState(() => subBg = v); prefs?.setBool('sub_bg', v); set(() {}); }),
      ]));

  void _toggleSubs(bool v) {
    setState(() => subsOn = v);
    prefs?.setBool('subs_on', v);
    final current = engine;
    if (current != null) EngineGuard.run(current.runtimeType.toString(), 'toggle-subtitles', () => current.setEmbeddedSubtitles(v));
  }

  void _audioSheet() => _sheet((set) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Audio Studio'),
        Wrap(spacing: 8, children: [
          for (final p in AudioFx.profiles)
            ChoiceChip(
              label: Text(p == 'off' ? 'Off' : p[0].toUpperCase() + p.substring(1)),
              selected: fx.profile == p,
              onSelected: (_) { fx = fx.copyWith(profile: p); set(() {}); _fxChanged(); },
            ),
        ]),
        Text('Volume boost ${fx.boost}%'),
        Slider(min: 100, max: 200, divisions: 20, value: fx.boost.toDouble(),
            onChanged: (v) { fx = fx.copyWith(boost: v.round()); set(() {}); },
            onChangeEnd: (_) => _fxChanged()),
        const Text('Equalizer (60, 230, 910, 3.6k, 14k Hz)', style: TextStyle(fontSize: 12)),
        for (var i = 0; i < 5; i++)
          Slider(min: -12, max: 12, divisions: 24, value: fx.bands[i],
              onChanged: (v) { final l = [...fx.bands]; l[i] = v; fx = fx.copyWith(bands: l); set(() {}); },
              onChangeEnd: (_) => _fxChanged()),
        const Text('Audio effects are applied by the player automatically; the best engine is chosen for you.', style: TextStyle(fontSize: 11)),
      ]));

  void _sleepSheet() => _sheet((set) => Wrap(spacing: 8, children: [
        for (final m in const [0, 15, 30, 45, 60])
          ActionChip(
            label: Text(m == 0 ? UiStrings.of(context).timerOff : '$m ${UiStrings.of(context).minShort}'),
            onPressed: () {
              sleepTimer?.cancel();
              if (m > 0) {
                sleepTimer = Timer(Duration(minutes: m), () {
                  final current = engine;
                  if (current != null) EngineGuard.run(current.runtimeType.toString(), 'pause', () => current.setPlaying(false));
                  if (mounted) _showHud(UiStrings.of(context).sleepPaused);
                });
              }
              Navigator.pop(context);
            },
          ),
      ]));

  void _infoSheet() => _sheet((set) {
        final rows = <(String, String)>[
          ('Video codec', prof.videoMime.replaceFirst('video/', '')),
          ('Resolution', prof.width > 0 ? '${prof.width} x ${prof.height}' : '-'),
          ('Frame rate', prof.fps > 0 ? '${prof.fps.toStringAsFixed(prof.fps % 1 == 0 ? 0 : 2)} FPS' : '-'),
          ('Bitrate', prof.bitrate > 0 ? '${(prof.bitrate / 1e6).toStringAsFixed(2)} Mbps' : '-'),
          ('HDR', prof.hdr),
          ('Hardware decoder', prof.known ? (prof.hwDecoder ? 'Yes' : 'No (software)') : '-'),
          ('Audio', '${prof.audioMime.replaceFirst('audio/', '')}  (${prof.audioTracks} track${prof.audioTracks == 1 ? '' : 's'})'),
          ('Subtitle tracks inside', '${prof.subtitleTracks}'),
          ('Container', prof.container.toUpperCase()),
          ('Duration', fmtDur(Duration(milliseconds: prof.durationMs))),
        ];
        return Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Media Analyzer'),
          for (final r in rows) ListTile(dense: true, title: Text(r.$1), trailing: Text(r.$2)),
        ]);
      });

  Future<void> _pip() async {
    try { await _sys.invokeMethod('pip', {'w': prof.displayAspect >= 1 ? 16 : 9, 'h': prof.displayAspect >= 1 ? 9 : 16}); } catch (_) {}
  }

  // ---------- UI ----------
  Widget _video(Size box) {
    final e = engine!;
    if (mode == AspectMode.stretch) return SizedBox.expand(child: e.view);
    final ar = mode == AspectMode.r16x9 ? 16 / 9 : (mode == AspectMode.reel ? prof.displayAspect : prof.displayAspect);
    final fit = (mode == AspectMode.fill || mode == AspectMode.reel) ? BoxFit.cover : BoxFit.contain;
    return ClipRect(
      child: FittedBox(fit: fit, child: SizedBox(width: ar * 1000, height: 1000, child: e.view)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = engine;
    final pos = seekPreview ?? e?.position ?? Duration.zero;
    final dur = e?.duration ?? Duration.zero;
    final max = dur.inMilliseconds.toDouble();
    final shifted = pos - Duration(milliseconds: subDelayMs);
    final sub = subsOn ? cues.where((c) => shifted >= c.start && shifted <= c.end).map((c) => c.text).join('\n') : '';
    final sub2 = subs2On ? cues2.where((c) => shifted >= c.start && shifted <= c.end).map((c) => c.text).join('\n') : '';
    final isPip = MediaQuery.of(context).size.height < 260;

    return Theme(
      data: ThemeData.dark(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, c.maxHeight);
          return Stack(fit: StackFit.expand, children: [
            if (e != null && e.ready) Transform.scale(scale: zoom, child: _video(size)),
            // Offscreen but alive: lets the engine create its surface while loading.
            if (e != null && !e.ready) Opacity(opacity: 0, child: SizedBox(width: 2, height: 2, child: e.view)),
            if (e == null || !e.ready)
              Center(child: failedAll ? Text(UiStrings.of(context).cannotPlay) : const CircularProgressIndicator()),
            // Gesture layer
            if (!locked)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () { _touch(); setState(() => controls = !controls); },
                  onDoubleTapDown: (d) => _tapAt = d.localPosition,
                  onDoubleTap: () => _onDoubleTap(size.width),
                  onScaleStart: (d) => _onScaleStart(d, size.width),
                  onScaleUpdate: (d) => _onScaleUpdate(d, size),
                  onScaleEnd: _onScaleEnd,
                ),
              ),
            if ((sub.isNotEmpty || sub2.isNotEmpty) && !isPip)
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: controls ? 96 : 28, left: 16, right: 16),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    // Second (dual) track shown smaller, above the main line.
                    if (sub2.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          sub2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: subSize * 0.8, color: Color(subColor).withOpacity(0.85), fontWeight: FontWeight.w500,
                            backgroundColor: subBg ? Colors.black45 : null,
                            shadows: const [Shadow(blurRadius: 4, color: Colors.black)],
                          ),
                        ),
                      ),
                    if (sub.isNotEmpty)
                      Text(
                        sub,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: subSize, color: Color(subColor), fontWeight: FontWeight.w600,
                          backgroundColor: subBg ? Colors.black54 : null,
                          shadows: const [Shadow(blurRadius: 4, color: Colors.black)],
                        ),
                      ),
                  ]),
                ),
              ),
            if (hud != null || seekPreview != null)
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(12)),
                  child: Text(seekPreview != null ? '${fmtDur(seekPreview!)}  (${seekPreview! >= (e?.position ?? Duration.zero) ? '+' : '-'}${fmtDur((seekPreview! - (e?.position ?? Duration.zero)).abs())})' : hud!,
                      style: const TextStyle(fontSize: 20)),
                ),
              ),
            if (locked)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _peekLockIcon,
                  child: AnimatedOpacity(
                    opacity: _lockIconShown ? 1 : 0,
                    duration: const Duration(milliseconds: 180),
                    child: Center(
                      child: IgnorePointer(
                        ignoring: !_lockIconShown,
                        child: Material(
                          color: Colors.black54,
                          shape: const CircleBorder(),
                          child: InkResponse(
                            onTap: _unlock,
                            radius: 40,
                            child: const Padding(padding: EdgeInsets.all(18), child: Icon(Icons.lock, size: 34, color: Colors.white)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (controls && !locked && !isPip) ..._controls(pos, dur, max),
          ]);
        }),
      ),
    );
  }

  List<Widget> _controls(Duration pos, Duration dur, double max) {
    final e = engine;
    return [
      Positioned(
        left: 0, right: 0, top: 0,
        child: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.black87, Colors.transparent])),
          padding: const EdgeInsets.only(top: 28, left: 4, right: 4, bottom: 12),
          child: Row(children: [
            IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
            Expanded(child: Text(widget.video.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
            // One tap = subtitles ON/OFF (never opens a file picker). Long-press = subtitle options.
            GestureDetector(
              onLongPress: _subSheet,
              child: IconButton(
                icon: Icon(subsOn ? Icons.subtitles : Icons.subtitles_off),
                onPressed: () { _toggleSubs(!subsOn); _showHud(subsOn ? UiStrings.of(context).subsOn : UiStrings.of(context).subsOff); },
              ),
            ),
            GestureDetector(
              onLongPress: _aspectSheet,
              child: IconButton(
                icon: Icon(mode == AspectMode.fit ? Icons.fullscreen : Icons.fullscreen_exit),
                onPressed: _toggleEnlarge,
              ),
            ),
            PopupMenuButton<String>(
              // Keep the controls mounted while the menu is open, or the choice is lost.
              onOpened: () { menuOpen = true; _touch(); },
              onCanceled: () { menuOpen = false; _touch(); },
              onSelected: (v) {
                menuOpen = false;
                _touch();
                switch (v) {
                  case 'sub': _subSheet();
                  case 'audio': _audioSheet();
                  case 'speed': _speedSheet();
                  case 'sleep': _sleepSheet();
                  case 'ab': setState(() {
                      final p = engine?.position;
                      if (a == null) { a = p; } else if (b == null) { b = p; } else { a = null; b = null; }
                    });
                  case 'lock': _lock();
                  case 'info': _infoSheet();
                  case 'pip': _pip();
                }
              },
              itemBuilder: (_) {
                final t = UiStrings.of(context);
                return [
                  PopupMenuItem(value: 'sub', child: Text(t.subtitles)),
                  PopupMenuItem(value: 'audio', child: Text(t.audioStudio)),
                  PopupMenuItem(value: 'speed', child: Text(t.speed)),
                  PopupMenuItem(value: 'sleep', child: Text(t.sleepTimer)),
                  PopupMenuItem(value: 'ab', child: Text(a == null ? t.abSetA : b == null ? t.abSetB : t.abClear)),
                  PopupMenuItem(value: 'lock', child: Text(t.childLock)),
                  PopupMenuItem(value: 'info', child: Text(t.mediaInfo)),
                  if (sdk >= 26) PopupMenuItem(value: 'pip', child: Text(t.pip)),
                ];
              },
            ),
          ]),
        ),
      ),
      Positioned(
        left: 0, right: 0, bottom: 0,
        child: Container(
          decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Colors.black87, Colors.transparent])),
          padding: const EdgeInsets.only(bottom: 10, left: 8, right: 8, top: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Text(fmtDur(pos)),
              Expanded(
                child: Slider(
                  max: max > 0 ? max : 1,
                  value: pos.inMilliseconds.toDouble().clamp(0, max > 0 ? max : 1),
                  onChanged: max > 0 ? (v) { _touch(); e?.seek(Duration(milliseconds: v.round())); } : null,
                ),
              ),
              Text(fmtDur(dur)),
            ]),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(icon: const Icon(Icons.lock_outline), onPressed: _lock),
              IconButton(icon: const Icon(Icons.replay_10), onPressed: () => _seekRel(-10)),
              IconButton(
                iconSize: 40,
                icon: Icon(e?.playing == true ? Icons.pause_circle : Icons.play_circle),
                onPressed: e == null ? null : () { _touch(); EngineGuard.run(e.runtimeType.toString(), 'button-toggle', () => e.setPlaying(!e.playing)); },
              ),
              IconButton(icon: const Icon(Icons.forward_10), onPressed: () => _seekRel(10)),
              TextButton(onPressed: _speedSheet, child: Text('${speed}x')),
              IconButton(icon: const Icon(Icons.graphic_eq), onPressed: _audioSheet),
            ]),
            if (a != null) Text('A ${fmtDur(a!)}${b != null ? '  B ${fmtDur(b!)}' : ''}', style: const TextStyle(fontSize: 12)),
          ]),
        ),
      ),
    ];
  }
}

/// 75 s -> 01:15, 3675 s -> 1:01:15.
String fmtDur(Duration d) {
  String two(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  return '${h > 0 ? '$h:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
}
