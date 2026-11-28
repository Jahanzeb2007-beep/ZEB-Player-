import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/audio_fx.dart';
import '../../engines/auto_engine.dart' show VideoProfile;
import '../../engines/player_engine.dart';
import '../../engines/zeb_engine.dart';
import '../clips/clip_sheet.dart';
import 'subtitles.dart';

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
  bool controls = true, locked = false, switching = false, failedAll = false;
  bool _remembered = false, _applied = false;
  DateTime _touched = DateTime.now();
  Duration resume = Duration.zero;
  Duration? _lastPos, a, b, seekPreview, recStart;
  int _waited = 0, _stall = 0, _tickN = 0, sdk = 21;
  String? hud;
  double brightness = .5, volume = .5;
  final clips = <Clip>[];

  // gesture scratch
  String? _g;
  double _gDx = 0;
  Duration _gStart = Duration.zero;
  bool _gLeft = true;
  Offset _tapAt = Offset.zero;

  String get key => 'pos:${widget.video.uri}';

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _init();
  }

  Future<void> _init() async {
    final p = prefs = await SharedPreferences.getInstance();
    resume = Duration(milliseconds: p.getInt(key) ?? 0);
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
    try {
      sdk = await _sys.invokeMethod<int>('sdk') ?? 21;
      brightness = (await _sys.invokeMethod<double>('getBrightness')) ?? .5;
      volume = (await _sys.invokeMethod<double>('getVolume')) ?? .5;
      await _sys.invokeMethod('keepOn', {'on': true});
      await _sys.invokeMethod('autoPip', {'on': autoPip});
      if (bgPlay) await _sys.invokeMethod('bgStart', {'title': widget.video.name});
    } catch (_) {}
    // Notification Play/Pause/Stop buttons (only relevant while bg_play is on;
    // harmless no-op otherwise since nothing calls this channel then).
    _remote.setMethodCallHandler((call) async {
      final e = engine;
      if (e == null) return;
      switch (call.method) {
        case 'toggle':
          e.setPlaying(!e.playing);
        case 'stop':
          if (mounted) Navigator.of(context).maybePop();
      }
    });
    prof = await ZebEngine.analyze(widget.video);
    queue = await ZebEngine.plan(widget.video, prof, fx);
    _autoSubtitle();
    if (!mounted) return;
    await _next();
    timer = Timer.periodic(const Duration(milliseconds: 500), (_) => _tick());
  }

  Future<void> _autoSubtitle() async {
    try {
      final t = await _media.invokeMethod<String>('findSubtitle', {'path': widget.video.path});
      if (t != null && t.isNotEmpty && mounted) setState(() => cues = parseSubtitles(t));
    } catch (_) {}
  }

  Future<void> _next() async {
    if (queue.isEmpty) {
      if (mounted) setState(() { engine = null; failedAll = true; });
      return;
    }
    await _use(queue.removeAt(0));
  }

  Future<void> _use(EngineKind k) async {
    switching = true;
    final old = engine;
    if (old != null && old.ready) resume = old.position;
    setState(() => engine = null);
    await old?.dispose();
    if (!mounted) return;
    _waited = 0; _stall = 0; _lastPos = null; _remembered = false; _applied = false;
    setState(() { kind = k; engine = ZebEngine.open(k, widget.video, fx); });
    switching = false;
  }

  void _fail() {
    final k = kind;
    if (k != null) ZebEngine.markBad(widget.video, k);
    _next();
  }

  void _tick() {
    final e = engine;
    if (e == null || switching || !mounted) return;
    if (e.ready) {
      if (!_applied) {
        _applied = true;
        if (resume > Duration.zero) { e.seek(resume); resume = Duration.zero; }
        if (speed != 1) e.setSpeed(speed);
        e.setEmbeddedSubtitles(subsOn);
      } else {
        final pos = e.position;
        if (++_tickN % 4 == 0) prefs?.setInt(key, pos.inMilliseconds);
        if (e.playing && seekPreview == null) {
          if (_lastPos != null && pos == _lastPos) {
            if (++_stall >= 10) { _fail(); return; } // silent switch to the next engine
          } else { _stall = 0; }
        }
        _lastPos = pos;
        if (!_remembered && e.playing && pos > const Duration(seconds: 4)) {
          _remembered = true;
          if (kind != null) ZebEngine.remember(widget.video, kind!);
        }
        if (a != null && b != null && pos >= b!) e.seek(a!);
      }
    } else if (e.failed || ++_waited > 24) {
      _fail();
      return;
    }
    if (controls && DateTime.now().difference(_touched).inSeconds >= 4 && e.playing) controls = false;
    setState(() {});
  }

  @override
  void dispose() {
    _remote.setMethodCallHandler(null);
    timer?.cancel(); sleepTimer?.cancel(); hudTimer?.cancel();
    final pos = engine?.ready == true ? engine!.position : null;
    if (pos != null) prefs?.setInt(key, pos.inMilliseconds);
    engine?.dispose();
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
    e.seek(clamped);
    _showHud('${sec > 0 ? '+' : ''}$sec s');
  }

  Future<void> _setSpeed(double s) async {
    speed = s;
    await engine?.setSpeed(s);
    setState(() {});
  }

  Future<void> _fxChanged() async {
    await fx.save();
    final e = engine;
    if (e == null) return;
    if (!fx.active || e.supportsAudioFx) {
      await e.applyAudio(fx);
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
    if (p != null) { engine?.seek(p); seekPreview = null; }
    _g = null;
    setState(() {});
  }

  void _onDoubleTap(double w) {
    final e = engine;
    if (e == null || !gDtap) return;
    final x = _tapAt.dx;
    if (x < w / 3) { _seekRel(-10); }
    else if (x > 2 * w / 3) { _seekRel(10); }
    else { e.setPlaying(!e.playing); }
  }

  // ---------- sheets ----------
  Future<void> _sheet(Widget Function(StateSetter) body) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => StatefulBuilder(builder: (c, set) => SafeArea(child: Padding(padding: const EdgeInsets.all(16), child: SingleChildScrollView(child: body(set))))),
      );

  void _speedSheet() => _sheet((set) => Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('Speed'),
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
          const Expanded(child: Text('Subtitles')),
          Switch(value: subsOn, onChanged: (v) { _toggleSubs(v); set(() {}); }),
        ]),
        Text(cues.isEmpty ? 'No subtitle file loaded.' : '${cues.length} lines loaded.', style: const TextStyle(fontSize: 12)),
        OutlinedButton.icon(
          icon: const Icon(Icons.folder_open),
          label: const Text('Load subtitle file (SRT, VTT, ASS)'),
          onPressed: () async {
            final text = await _media.invokeMethod<String>('pickSubtitle');
            if (text != null && mounted) { setState(() { cues = parseSubtitles(text); subsOn = true; }); set(() {}); }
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
            if (text != null && mounted) { setState(() { cues2 = parseSubtitles(text); subs2On = true; }); set(() {}); }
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
    engine?.setEmbeddedSubtitles(v);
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
            label: Text(m == 0 ? 'Timer off' : '$m min'),
            onPressed: () {
              sleepTimer?.cancel();
              if (m > 0) {
                sleepTimer = Timer(Duration(minutes: m), () {
                  engine?.setPlaying(false);
                  if (mounted) _showHud('Sleep timer: paused');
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

  void _clipSheet() => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => ClipSheet(video: widget.video, clips: clips),
      );

  void _toggleRecord() {
    final e = engine;
    if (e == null || !e.ready) return;
    if (recStart == null) {
      setState(() => recStart = e.position);
      _showHud('Recording clip... tap again to stop');
    } else {
      final s = recStart!, end = e.position;
      setState(() => recStart = null);
      if (end - s < const Duration(seconds: 1)) { _showHud('Clip too short'); return; }
      clips.add(Clip(s, end));
      _clipSheet();
    }
  }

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
              Center(child: failedAll ? const Text('Cannot play this video') : const CircularProgressIndicator()),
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
              Positioned(
                right: 12, top: 40,
                child: GestureDetector(
                  onLongPress: () => setState(() => locked = false),
                  child: const Chip(avatar: Icon(Icons.lock, size: 16), label: Text('Locked - hold to unlock')),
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
            Expanded(child: Text(widget.video.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
            // One tap = subtitles ON/OFF (never opens a file picker). Long-press = subtitle options.
            GestureDetector(
              onLongPress: _subSheet,
              child: IconButton(
                icon: Icon(subsOn ? Icons.subtitles : Icons.subtitles_off),
                onPressed: () { _toggleSubs(!subsOn); _showHud(subsOn ? 'Subtitles on' : 'Subtitles off'); },
              ),
            ),
            IconButton(icon: const Icon(Icons.aspect_ratio), onPressed: _aspectSheet),
            IconButton(
              tooltip: recStart == null ? 'Start recording clip' : 'Stop recording clip',
              icon: Icon(
                recStart == null ? Icons.fiber_manual_record : Icons.stop_circle,
                color: Colors.redAccent,
                size: recStart == null ? 22 : 26,
              ),
              onPressed: _toggleRecord,
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'sub': _subSheet();
                  case 'audio': _audioSheet();
                  case 'speed': _speedSheet();
                  case 'sleep': _sleepSheet();
                  case 'ab': setState(() {
                      final p = engine?.position;
                      if (a == null) { a = p; } else if (b == null) { b = p; } else { a = null; b = null; }
                    });
                  case 'lock': setState(() { locked = true; controls = false; });
                  case 'info': _infoSheet();
                  case 'clips': _clipSheet();
                  case 'pip': _pip();
                }
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: 'sub', child: Text('Subtitles')),
                const PopupMenuItem(value: 'audio', child: Text('Audio Studio')),
                const PopupMenuItem(value: 'speed', child: Text('Speed')),
                const PopupMenuItem(value: 'sleep', child: Text('Sleep timer')),
                PopupMenuItem(value: 'ab', child: Text(a == null ? 'A-B repeat: set A' : b == null ? 'A-B repeat: set B' : 'A-B repeat: clear')),
                const PopupMenuItem(value: 'lock', child: Text('Child lock')),
                const PopupMenuItem(value: 'clips', child: Text('Recording / clips')),
                const PopupMenuItem(value: 'info', child: Text('Media info')),
                if (sdk >= 26) const PopupMenuItem(value: 'pip', child: Text('Picture-in-picture')),
              ],
            ),
          ]),
        ),
      ),
      // Recording indicator: small chip under the top bar, only while a clip is being recorded.
      // The record toggle itself now lives in the top bar as a small icon (no large overlay on the video).
      if (recStart != null && e != null)
        Positioned(
          top: 58, right: 14,
          child: Chip(
            avatar: const Icon(Icons.fiber_manual_record, color: Colors.redAccent, size: 14),
            label: Text(fmtDur(e.position - recStart!)),
            backgroundColor: Colors.black54,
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
              IconButton(icon: const Icon(Icons.lock_outline), onPressed: () => setState(() { locked = true; controls = false; })),
              IconButton(icon: const Icon(Icons.replay_10), onPressed: () => _seekRel(-10)),
              IconButton(
                iconSize: 40,
                icon: Icon(e?.playing == true ? Icons.pause_circle : Icons.play_circle),
                onPressed: e == null ? null : () { _touch(); e.setPlaying(!e.playing); },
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
