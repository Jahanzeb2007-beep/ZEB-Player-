import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/audio_fx.dart';
import '../../engines/auto_loud.dart';
import '../../engines/auto_engine.dart' show VideoProfile;
import '../../engines/player_engine.dart';
import '../../data/services/playback_recorder.dart';
import '../../data/app_databases.dart';
import '../../data/services/video_library_service.dart';
import '../../engines/zeb_engine.dart';
import 'subtitles.dart';
import 'player_text.dart';
import 'zeb_auto_rotate.dart';
import 'auto_subtitle_generator.dart';
import 'subtitle_translator.dart';
import 'gesture_actions.dart';
import '../cast/cast_controller.dart';
import '../cast/cast_ui.dart';
import '../video_sharpen/smart_sharpen_panel.dart';
import '../video_sharpen/smart_sharpen_settings.dart';
import '../video_denoise/video_denoise_panel.dart';
import '../video_denoise/video_denoise_settings.dart';
import '../video_debanding/video_debanding_panel.dart';
import '../video_debanding/video_debanding_settings.dart';
import '../video_color/video_color_settings.dart';
import '../video_color/video_color_profile_store.dart';
import '../video_color/video_color_panel.dart';
import '../advanced/advanced_video_prefs.dart';
import '../enhance/video_enhance_panel.dart';
import '../enhance/video_enhance_settings.dart';
import '../../core/l10n/ui_strings.dart';
import '../../core/stability/stability_runtime.dart';
import '../../core/stability/crash_breaker.dart';
import '../../core/stability/engine_guard.dart';
import '../../core/stability/zeb_log.dart';
import '../../core/stability/playback_tuning_constants.dart';
import '../smart/awake_position_store.dart';
import '../smart/edge_glow_overlay.dart';
import '../smart/noise_adaptive_controller.dart';
import '../smart/replay_store.dart';
import '../smart/replay_tracker.dart';
import '../smart/sleep_smart_controller.dart';
import '../smart/sleep_smart_ui.dart';
import '../smart/smart_settings.dart';

enum AspectMode { fit, fill, r16x9, stretch, reel }

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key, required this.video, this.playQueue = const [], this.queueIndex = 0, this.startAtMs});
  final Video video;
  final List<Video> playQueue;
  final int queueIndex;
  final int? startAtMs;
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
  // Auto Loud: extra gain added by itself when the phone volume is (nearly) full. Never switches engine.
  bool autoLoudOn = true;
  int _loudBoost = 100;
  bool _loudBusy = false;
  Timer? _loudTimer;
  SmartSharpenSettings sharpenSettings = const SmartSharpenSettings();
  VideoDenoiseSettings denoiseSettings = const VideoDenoiseSettings();
  VideoDebandingSettings debandingSettings = const VideoDebandingSettings();
  VideoColorSettings videoColorSettings = const VideoColorSettings();
  VideoEnhanceSettings enhanceSettings = const VideoEnhanceSettings();
  bool advAllowed = false, colorOn = false;
  bool compareOriginal = false;
  List<Cue> cues = [];
  SharedPreferences? prefs;
  Timer? timer, sleepTimer, hudTimer;

  // Subtitles: ONE switch (the CC button) = ON / OFF. Nothing else.
  // OFF hides the subtitle file next to the video (movie.srt) AND the subtitle
  // track inside the video. Text size / background still come from Settings.
  bool subsOn = true, subBg = true;
  double subSize = 20;
  // Subtitle style (Subtitle settings sheet): delay in ms, ARGB colour, extra lift in pixels.
  int subDelayMs = 0, subColor = 0xFFFFFFFF;
  double subLift = 0;

  // Gestures and options (all switchable in Settings)
  // What each swipe / double-tap does is chosen by the user (Settings > Player > Gesture Studio).
  GestureMap gmap = GestureMap.defaults();
  bool gZoom = true, bgPlay = false, autoPip = false;

  AspectMode mode = AspectMode.fit;
  double zoom = 1, _baseZoom = 1, speed = 1;
  bool menuOpen = false;
  bool appAutoRotateOn = false;
  bool controls = true, locked = false, switching = false, failedAll = false;
  // While the screen is locked nothing is drawn. One tap shows only a lock icon for a moment;
  // tapping that icon unlocks.
  bool _lockIconShown = false;
  Timer? _lockIconTimer;
  bool _remembered = false, _applied = false, _fallbackInProgress = false;
  final EngineAttemptTracker _attemptedEngines = EngineAttemptTracker();
  DateTime _touched = DateTime.now();
  // Smart features (Settings > Advanced): Replay-Loop Learning and Sleep-Smart Playback.
  ReplayTracker? _replay;
  int _replayCount = 0;
  SleepSmartController? _sleep;
  DateTime _smartTouch = DateTime.now();
  bool _sleepStarting = false, _askingResume = false;
  // Noise-Adaptive Audio and Mood-Sync Edge Glow.
  NoiseAdaptiveController? _noise;
  bool _noiseStarting = false, _noiseMoving = false, _noiseMoved = false;
  bool _powerSave = false;
  DateTime _powerCheckedAt = DateTime.fromMillisecondsSinceEpoch(0);
  Duration resume = Duration.zero;
  // Mid-movie recovery: last good position, pending resume seek and retry counters.
  Duration _goodPos = Duration.zero;
  Duration? _seekTarget;
  int _seekChecks = 0, _recoveries = 0, _healthy = 0;
  bool _replanned = false;
  LiveSubtitles? _live;
  Duration? _lastPos, a, b, seekPreview;
  int _waited = 0, _stall = 0, _tickN = 0, sdk = 21;
  String? hud;
  double brightness = .5, volume = .5;

  // gesture scratch
  String? _g;
  double _gDx = 0, _gDy = 0;
  int _gSpeedBase = 3;
  double _preMuteVol = .5;
  bool _muted = false;
  Duration _gStart = Duration.zero;
  bool _gLeft = true;
  Offset _tapAt = Offset.zero;

  String get key => 'pos:${widget.video.uri}';
  late final PlaybackRecorder rec = PlaybackRecorder(uriOrPath: widget.video.path.isNotEmpty ? widget.video.path : widget.video.uri);
  bool _recBegun = false;
  bool _autoAdvanced = false;

  @override
  void initState() {
    super.initState();
    StabilityRuntime.onMemoryPressure = _onMemoryPressure;
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _init();
  }

  /// Fast start: the slow parts (file analysis, phone settings, resume position) run at the
  /// same time instead of one after the other, so the video opens sooner.
  Future<void> _init() async {
    final profFuture = ZebEngine.analyze(widget.video);
    final dbResumeFuture = rec.resumeMs().catchError((Object _) => null); // User Data database (rename-proof)
    unawaited(_initSystem());
    final p = prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    resume = Duration(milliseconds: p.getInt(key) ?? 0);
    final dbResume = await dbResumeFuture;
    if (!mounted) return;
    if (dbResume != null) resume = Duration(milliseconds: dbResume);
    if (widget.startAtMs != null && widget.startAtMs! >= 0) {
      resume = Duration(milliseconds: widget.startAtMs!);
    }
    subsOn = p.getBool('subs_on') ?? true;
    subBg = p.getBool('sub_bg') ?? true;
    subSize = p.getDouble('sub_size') ?? 20;
    subDelayMs = p.getInt('sub_delay_${key}') ?? 0;
    subColor = p.getInt('sub_color') ?? 0xFFFFFFFF;
    subLift = p.getDouble('sub_lift') ?? 0;
    gmap = GestureMap.load(p);
    gZoom = p.getBool('g_zoom') ?? true;
    bgPlay = p.getBool('bg_play') ?? false;
    autoPip = p.getBool('auto_pip') ?? false;
    fx = await AudioFx.load();
    autoLoudOn = await AutoLoud.isOn();
    // Advanced picture tools are loaded only after the user allowed them in Settings > Advanced.
    advAllowed = await AdvancedVideoPrefs.isAllowed();
    if (advAllowed) {
      sharpenSettings = await SmartSharpenSettings.load();
      enhanceSettings = await VideoEnhanceSettings.load();
      denoiseSettings = await VideoDenoiseSettings.load();
      debandingSettings = await VideoDebandingSettings.load();
      colorOn = await AdvancedVideoPrefs.isColorOn();
      videoColorSettings = (await VideoColorProfileStore.load(widget.video.uri)).copyWith(enabled: colorOn);
    }
    if (!mounted) return;
    unawaited(_applyBackgroundSettings());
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
    prof = await profFuture;
    if (!mounted) return;
    unawaited(SmartSettings.instance.load()); // not needed to start the film
    queue = await ZebEngine.plan(widget.video, prof, _planFx());
    if (!mounted) return;
    _autoSubtitle();
    if (!mounted) return;
    await _next();
    if (!mounted) return;
    timer = Timer.periodic(Duration(milliseconds: PlaybackTuningConstants.playerTickMs), (_) => _tick());
    _loudTimer = Timer.periodic(const Duration(milliseconds: 700), (_) => _autoLoudTick());
  }

  /// Phone settings the player needs; started at once and never blocks the video.
  Future<void> _initSystem() async {
    try {
      final s = await _sys.invokeMethod<int>('sdk');
      final b = await _sys.invokeMethod<double>('getBrightness');
      final v = await _sys.invokeMethod<double>('getVolume');
      sdk = s ?? 21;
      brightness = b ?? .5;
      volume = v ?? .5;
      if (!mounted) return;
      await _sys.invokeMethod('keepOn', {'on': true});
      if (mounted) setState(() {});
    } catch (_) {}
  }

  Future<void> _applyBackgroundSettings() async {
    try {
      await _sys.invokeMethod('autoPip', {'on': autoPip});
      if (bgPlay) await _sys.invokeMethod('bgStart', {'title': widget.video.name});
    } catch (_) {}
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
      final saved = (t == null || t.isEmpty)
          ? await AutoSubtitleGenerator.loadSavedSrt(widget.video.uri)
          : t;
      if (saved != null && saved.isNotEmpty && mounted) {
        final parsed = await _parseSubtitleCached(saved);
        if (mounted) setState(() => cues = parsed);
      }
    } catch (e) { debugPrint('Subtitle load failed: $e'); }
  }

  Future<void> _generateAutoSubtitles() async {
    if (!await AutoSubtitleGenerator.isSupported()) {
      _showHud('Offline subtitle audio decoder is unavailable on this device');
      return;
    }

    // CC again while running = stop.
    if (_live != null) {
      _live!.stop();
      _live = null;
      _showHud('Live subtitles stopped');
      return;
    }

    final installed = await AutoSubtitleGenerator.hasMultilingualModel();
    // When the build shipped the speech model inside the app, nothing is downloaded.
    final bundled = !installed && await AutoSubtitleGenerator.hasBundledDecoder();
    final needsInternet = !installed && !bundled;
    if (!mounted) return;

    // Whisper multilingual model supports automatic language detection. The
    // language picker is an optional hint; Auto is recommended for mixed/unknown audio.
    // Only these three spoken languages are offered.
    const languages = <String, String>{
      'en': 'English',
      'ur': 'Urdu',
      'hi': 'Hindi',
    };
    var selectedLanguage = 'en';
    var translateTo = '';
    final chosenLanguage = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Smart Offline Subtitles'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Choose the language spoken in the film: English, Urdu or Hindi. '
                'Subtitles appear in that language.',
              ),
              const SizedBox(height: 14),
              DropdownButton<String>(
                isExpanded: true,
                value: selectedLanguage,
                items: languages.entries.map((entry) => DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value),
                )).toList(),
                onChanged: (value) {
                  if (value != null) setDialog(() => selectedLanguage = value);
                },
              ),
              const SizedBox(height: 8),
              Text(
                (installed || bundled)
                    ? 'The speech model is on this phone. Works offline.'
                    : 'First use needs a one-time download of about 90 MB.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, selectedLanguage),
              child: const Text('Turn on subtitles'),
            ),
          ],
        ),
      ),
    );
    if (chosenLanguage == null || !mounted) return;

    // Nothing is downloaded without this permission.
    if (needsInternet || translateTo.isNotEmpty) {
      final allow = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Allow download?'),
          content: Text([
            if (needsInternet)
              'ZEB Player will download the speech model (about 90 MB) from the internet. This happens only once.',
            if (translateTo.isNotEmpty)
              'Translation language packs (about 30 MB each) are downloaded if they are not on this phone yet.',
          ].join('\n\n')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Not now')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Allow')),
          ],
        ),
      );
      if (allow != true || !mounted) return;
    }

    var stage = 'Downloading multilingual model…';
    var progress = 0.0;
    StateSetter? updateDialog;
    BuildContext? progressDialogContext;
    if (!installed) {
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(canPop: false, child: StatefulBuilder(builder: (ctx, setDialog) {
          progressDialogContext = ctx;
          updateDialog = setDialog;
          return AlertDialog(
            title: const Text('Smart Offline Subtitles'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(stage),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: progress <= 0 ? null : progress),
              const SizedBox(height: 6),
              Text('${(progress * 100).round()}%'),
            ]),
            actions: [
              if (stage.startsWith('Downloading speech model'))
                TextButton(
                  onPressed: AutoSubtitleGenerator.cancelDownload,
                  child: const Text('Cancel download'),
                ),
            ],
          );
        })),
      );
      var ok = false;
      try {
        await AutoSubtitleGenerator.installMultilingualModel(onProgress: (s, p) {
          stage = s;
          progress = p;
          updateDialog?.call(() {});
        });
        ok = true;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Download failed: $e')));
        }
      } finally {
        final dialogCtx = progressDialogContext;
        if (dialogCtx != null && dialogCtx.mounted) Navigator.of(dialogCtx).pop();
      }
      if (!ok || !mounted) return;
    }

    // Translation language packs are downloaded NOW, with a visible dialog and the real
    // reason if it fails, so subtitles never start in a state where nothing seems to happen.
    if (translateTo.isNotEmpty) {
      BuildContext? packCtx;
      var packStage = 'Getting the translation language pack…';
      StateSetter? packUpdate;
      final skip = Completer<void>();
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => PopScope(canPop: false, child: StatefulBuilder(builder: (ctx, setDialog) {
          packCtx = ctx;
          packUpdate = setDialog;
          return AlertDialog(
            title: const Text('Translation language pack'),
            content: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(packStage),
              const SizedBox(height: 12),
              const LinearProgressIndicator(),
              const SizedBox(height: 6),
              const Text('About 30 MB. Needs internet only this once.'),
            ]),
            actions: [
              TextButton(
                onPressed: () { if (!skip.isCompleted) skip.complete(); },
                child: const Text('Skip translation'),
              ),
            ],
          );
        })),
      );
      await Future<void>.delayed(const Duration(milliseconds: 80));
      String? packError;
      var skipped = false;
      try {
        final job = SubtitleTranslator.preparePacks(
          sourceHint: chosenLanguage,
          target: translateTo,
          onProgress: (s, p) { packStage = s; packUpdate?.call(() {}); },
        );
        unawaited(job.catchError((Object _) {}));
        await Future.any<void>([job, skip.future.then((_) { skipped = true; })]);
      } catch (e) {
        packError = e.toString().replaceFirst('Bad state: ', '');
      } finally {
        final c = packCtx;
        if (c != null && c.mounted) Navigator.of(c).pop();
      }
      if (!mounted) return;
      if (skipped) {
        translateTo = '';
      } else if (packError != null) {
        final go = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Translation pack not available'),
            content: Text('$packError\n\nShow subtitles in the original spoken language instead?'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
              FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Continue')),
            ],
          ),
        );
        if (go != true || !mounted) return;
        translateTo = '';
      }
    }

    final live = LiveSubtitles(
      videoUri: widget.video.path.isNotEmpty ? widget.video.path : widget.video.uri,
      language: chosenLanguage,
      translateTo: translateTo,
      position: () => engine?.ready == true ? engine!.position : Duration.zero,
      duration: () => engine?.ready == true ? engine!.duration : Duration.zero,
      onCues: (list) { if (mounted) setState(() => cues = list); },
      onMessage: (m) {
        if (!mounted) return;
        _showHud(m);
        // The on-screen hint disappears in under a second, so a real failure also gets a dialog
        // that stays until it is closed, with text that can be copied and sent to the developer.
        if (m.startsWith('Live subtitles stopped') || m.startsWith('Speech model') || m.startsWith('Not enough free memory')) {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Subtitles problem'),
              content: SelectableText(m),
              actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))],
            ),
          );
        }
      },
      onComplete: (list) {
        if (list.isNotEmpty) unawaited(AutoSubtitleGenerator.saveSrt(widget.video.uri, list));
      },
    );
    _live = live;
    setState(() { cues = []; subsOn = true; });
    prefs?.setBool('subs_on', true);
    _showHud('Live subtitles starting… tap CC again to stop');
    unawaited(live.run().whenComplete(() { if (identical(_live, live)) _live = null; }));
  }

  Future<void> _next() async {
    while (queue.isNotEmpty) {
      final candidate = queue.removeAt(0);
      if (_attemptedEngines.contains(candidate.name)) continue;
      await _use(candidate);
      return;
    }
    // The movie was playing before: start one fresh round instead of giving up.
    if (mounted && !_replanned && _goodPos > Duration.zero) {
      _replanned = true;
      _attemptedEngines.clear();
      queue = await ZebEngine.plan(widget.video, prof, _planFx());
      if (mounted && queue.isNotEmpty) { await _next(); return; }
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
    // A broken engine can report 0, so use the last position that really played.
    if (_goodPos > Duration.zero) resume = _goodPos;
    _seekTarget = null;
    setState(() => engine = null);
    if (old != null) await EngineGuard.run(old.runtimeType.toString(), 'switch-dispose', old.dispose);
    if (!mounted) return;
    _waited = 0; _stall = 0; _lastPos = null; _remembered = false; _applied = false;
    await CrashBreaker.begin(widget.video.uri, k.name); // removed again once the video really plays
    final opened = await EngineGuard.capture<PlayerEngine>(k.name, 'open', () async => ZebEngine.open(k, widget.video, fx));
    if (!mounted) { if (opened != null) await EngineGuard.run(opened.runtimeType.toString(), 'late-dispose', opened.dispose); return; }
    if (opened == null) { switching = false; await _next(); return; }
    _loudBoost = 100; // the new engine starts clean; the next Auto Loud check sets it again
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
      unawaited(ZebLog.add('engine-fail', engine: k.name, detail: _codecSig()));
    }
    _next().whenComplete(() { _fallbackInProgress = false; });
  }

  /// Reopens the same engine at the last position (twice), then tries another one.
  void _recover() {
    final k = kind;
    _healthy = 0;
    _stall = 0;
    if (k == null || _goodPos == Duration.zero || _recoveries >= 2) {
      _recoveries = 0;
      _fail();
      return;
    }
    _recoveries++;
    unawaited(ZebLog.add('reopen-same-place', engine: k.name, detail: _codecSig()));
    _attemptedEngines.forget(k.name);
    _use(k);
  }

  void _tick() {
    final e = engine;
    if (e == null || switching || !mounted) return;
    try {
    if (e.ready) {
      if (!_applied) {
        _applied = true;
        if (advAllowed && (sharpenSettings.enabled || enhanceSettings.enabled || denoiseSettings.enabled || debandingSettings.enabled || videoColorSettings.enabled || compareOriginal)) {
          _applySavedVideoFilters(e);
        }
        if (resume > Duration.zero) { EngineGuard.run(e.runtimeType.toString(), 'seek-resume', () => e.seek(resume)); _seekTarget = resume; _seekChecks = 0; resume = Duration.zero; }
        if (speed != 1) EngineGuard.run(e.runtimeType.toString(), 'set-speed', () => e.setSpeed(speed));
        EngineGuard.run(e.runtimeType.toString(), 'embedded-subtitles', () => e.setEmbeddedSubtitles(subsOn));
      } else {
        final pos = e.position;
        if (e.failed) { _recover(); return; } // error in the middle of the movie
        final target = _seekTarget;
        if (target != null) {
          // Some engines ignore an early seek and start from 0: ask again.
          if (pos >= target - const Duration(seconds: 10) || _seekChecks >= 12) {
            _seekTarget = null;
          } else if (++_seekChecks % 4 == 0) {
            EngineGuard.run(e.runtimeType.toString(), 'seek-resume', () => e.seek(target));
          }
        } else if (pos > Duration.zero) {
          _goodPos = pos;
        }
        final atEnd = e.duration > Duration.zero &&
            pos.inMilliseconds >= e.duration.inMilliseconds - 650;
        final naturallyReachedEnd = e.playing ||
            (_lastPos != null &&
                _lastPos!.inMilliseconds >= e.duration.inMilliseconds - 2000 &&
                pos >= _lastPos!);
        if (!_autoAdvanced && atEnd && naturallyReachedEnd) {
          _autoAdvanced = true;
          if (_hasNext) { _moveInQueue(1); return; }
        }
        if (++_tickN % 4 == 0 && _seekTarget == null && pos > Duration.zero) prefs?.setInt(key, pos.inMilliseconds);
        if (_tickN % 20 == 0 && _seekTarget == null) rec.tick(pos, e.duration, playing: e.playing);
        if (e.playing && seekPreview == null) {
          if (_lastPos != null && pos == _lastPos) {
            ++_stall;
            // Quiet self-healing, nothing is shown to the user:
            // 2.5 s and 5 s frozen: gentle nudge. 8 s frozen: reopen at the same place.
            if (_stall == PlaybackTuningConstants.softStallTicks || _stall == PlaybackTuningConstants.repeatedStallTicks) {
              unawaited(ZebLog.add('freeze-nudge', engine: kind?.name ?? '', detail: '${_stall * 500 ~/ 1000}s'));
              EngineGuard.run(e.runtimeType.toString(), 'stall-nudge', () async { await e.seek(pos); await e.setPlaying(true); });
            }
            if (_stall >= PlaybackTuningConstants.hardStallTicks) { _recover(); return; }
          } else {
            _stall = 0;
            if (++_healthy >= 120) { _healthy = 0; _recoveries = 0; _replanned = false; } // 1 good minute
          }
        }
        _smartOnTick(e, pos);
        _lastPos = pos;
        if (!_remembered && e.playing && pos > const Duration(seconds: 4)) {
          _remembered = true;
          unawaited(CrashBreaker.markPlaying()); // from here a sudden death counts as a strike, not an instant verdict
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
    _live?.stop();
    unawaited(CrashBreaker.clear());
    timer?.cancel(); _loudTimer?.cancel(); sleepTimer?.cancel(); hudTimer?.cancel(); _lockIconTimer?.cancel();
    final smartSleep = _sleep;
    _sleep = null;
    smartSleep?.removeListener(_onSleepChanged);
    smartSleep?.dispose(); // stops the sensors and restores the volume
    final smartNoise = _noise;
    _noise = null;
    smartNoise?.dispose(); // stops the microphone and puts the sound settings back
    Duration? pos;
    try { if (engine?.ready == true) pos = engine!.position; } catch (_) { pos = null; }
    if (pos != null) prefs?.setInt(key, pos.inMilliseconds);
    if (pos != null) rec.end(pos);
    final closingEngine = engine;
    engine = null;
    if (closingEngine != null) EngineGuard.run(closingEngine.runtimeType.toString(), 'dispose', closingEngine.dispose);
    unawaited(ZebAutoRotate.stop());
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _sys.invokeMethod('keepOn', {'on': false}).catchError((_) {});
    _sys.invokeMethod('autoPip', {'on': false}).catchError((_) {});
    _sys.invokeMethod('bgStop').catchError((_) {});
    super.dispose();
  }

  // ---------- helpers ----------
  void _touch() { _touched = DateTime.now(); }

  // ---------- Smart features (work with every engine: they only use position / play state) ----------
  void _onSleepChanged() { if (mounted) setState(() {}); }

  void _smartOnTick(PlayerEngine e, Duration pos) {
    try {
      final smart = SmartSettings.instance;
      if (!smart.isLoaded) { unawaited(smart.load()); return; }

      // Replay-Loop Learning. A backward jump of 2 s or more between two ticks is a rewind,
      // whatever caused it (seek bar, double tap, buttons).
      if (smart.replayOn) {
        var tracker = _replay;
        if (tracker == null || _replayCount != smart.replayTriggerCount) {
          _replayCount = smart.replayTriggerCount;
          tracker = _replay = ReplayTracker(
            triggerCount: smart.replayTriggerCount,
            videoKey: key,
            videoName: widget.video.name,
            videoUri: widget.video.uri,
            onMoment: (m) => unawaited(ReplayStore.add(m)),
          );
        }
        final last = _lastPos;
        final abLoopOn = a != null && b != null;
        if (_seekTarget == null && last != null && !abLoopOn) {
          if (last - pos >= const Duration(seconds: 2)) {
            tracker.onSeek(last, pos);
          } else if (e.playing) {
            tracker.onPosition(pos);
          }
        }
      } else {
        _replay = null;
      }

      // Sleep-Smart Playback.
      if (smart.sleepOn) {
        var sleep = _sleep;
        if (sleep == null) {
          sleep = _sleep = SleepSmartController(
            position: () => engine?.position ?? Duration.zero,
            isPlaying: () => engine?.playing ?? false,
            pause: () async {
              final en = engine;
              if (en != null) await EngineGuard.run(en.runtimeType.toString(), 'sleep-pause', () => en.setPlaying(false));
            },
            getVolume: () async => (await _sys.invokeMethod<double>('getVolume')) ?? volume,
            setVolume: (v) async { await _sys.invokeMethod('setVolume', {'v': v}); },
            lastTouch: () => _smartTouch,
            videoKey: key,
          );
          sleep.addListener(_onSleepChanged);
        }
        if (sleep.phase == SleepPhase.paused && e.playing) {
          sleep.acknowledgePaused();
          unawaited(_askSleepResume());
        }
        if (!sleep.isRunning && !_sleepStarting && e.playing && sleep.phase != SleepPhase.paused) {
          _sleepStarting = true;
          sleep.start().whenComplete(() => _sleepStarting = false);
        }
        sleep.onTick();
      } else if (_sleep != null) {
        final old = _sleep!;
        _sleep = null;
        old.removeListener(_onSleepChanged);
        old.dispose();
      }

      // Noise-Adaptive Audio: runs on the sound-effects engine (the Auto engine picks it).
      if (smart.noiseOn) {
        var noise = _noise;
        noise ??= _noise = NoiseAdaptiveController(
          currentFx: () => fx,
          applyFx: (f) async {
            // Not saved: the boost is temporary and must never overwrite the Audio Studio settings.
            fx = f;
            final en = engine;
            if (en != null && en.ready && en.supportsAudioFx) {
              await EngineGuard.run(en.runtimeType.toString(), 'noise-apply-audio', () => en.applyAudio(f));
            }
          },
          engineSupportsFx: () => engine?.supportsAudioFx ?? false,
        );
        if (!e.supportsAudioFx) {
          if (!_noiseMoved && !_noiseMoving && !switching) {
            _noiseMoved = true;
            _noiseMoving = true;
            unawaited(() async {
              try {
                queue = await ZebEngine.plan(widget.video, prof, _planFx());
                if (mounted) await _next();
              } finally {
                _noiseMoving = false;
              }
            }());
          }
        } else if (!noise.isRunning && !_noiseStarting && e.playing) {
          _noiseStarting = true;
          noise.start().whenComplete(() => _noiseStarting = false);
        }
      } else if (_noise != null) {
        final old = _noise!;
        _noise = null;
        _noiseMoved = false;
        old.dispose();
      }

      // Mood-Sync Edge Glow: remember if Battery Saver is on (checked every 30 s, only while the glow is ON).
      if (smart.glowOn && sdk >= 29 && DateTime.now().difference(_powerCheckedAt).inSeconds >= 30) {
        _powerCheckedAt = DateTime.now();
        unawaited(() async {
          try {
            final m = await _sys.invokeMethod<Map>('batteryInfo');
            _powerSave = m?['powerSave'] == true;
          } catch (_) {
            _powerSave = false;
          }
        }());
      }
    } catch (error) {
      debugPrint('ZEB smart features tick failed: $error');
    }
  }

  /// After Sleep-Smart paused the video and the user plays again: offer to go back to
  /// the last place where they were still awake.
  Future<void> _askSleepResume() async {
    if (_askingResume) return;
    _askingResume = true;
    try {
      final saved = await AwakePositionStore.load(key);
      final e = engine;
      if (!mounted || e == null || saved == null) return;
      if (e.position - saved < const Duration(seconds: 20)) return;
      await EngineGuard.run(e.runtimeType.toString(), 'sleep-ask-pause', () => e.setPlaying(false));
      if (!mounted) return;
      final yes = await askResumeFromAwake(context, saved);
      final en = engine;
      if (!mounted || en == null) return;
      if (yes) await EngineGuard.run(en.runtimeType.toString(), 'sleep-resume-seek', () => en.seek(saved));
      await EngineGuard.run(en.runtimeType.toString(), 'sleep-resume-play', () => en.setPlaying(true));
      await AwakePositionStore.clear(key);
    } catch (_) {
      // optional feature: never disturb playback
    } finally {
      _askingResume = false;
    }
  }

  void _smartTouched() {
    _smartTouch = DateTime.now();
    _sleep?.onUserTouched();
  }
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

  bool get _hasPrevious => widget.playQueue.isNotEmpty && widget.queueIndex > 0;
  bool get _hasNext => widget.playQueue.isNotEmpty && widget.queueIndex < widget.playQueue.length - 1;

  void _moveInQueue(int step) {
    final nextIndex = widget.queueIndex + step;
    if (widget.playQueue.isEmpty || nextIndex < 0 || nextIndex >= widget.playQueue.length) return;
    final nextVideo = widget.playQueue[nextIndex];
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => PlayerScreen(video: nextVideo, playQueue: widget.playQueue, queueIndex: nextIndex),
    ));
  }

  Future<void> _addBookmark() async {
    final e = engine;
    if (e == null) return;
    try {
      final key = await VideoLibraryService.keyFor(widget.video);
      await AppDatabases.instance.user.addBookmark(key, e.position.inMilliseconds,
          label: 'Bookmark ${_formatClock(e.position)}');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bookmark saved')));
    } catch (error) {
      debugPrint('Bookmark save failed: $error');
    }
  }

  String _formatClock(Duration d) {
    final h = d.inHours;
    return '${h > 0 ? '$h:' : ''}${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _toggleVideoFavorite() async {
    try {
      final key = await VideoLibraryService.keyFor(widget.video);
      final added = await AppDatabases.instance.user.toggleFavorite(key);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(added ? 'Added to Favorites' : 'Removed from Favorites'),
      ));
    } catch (error) {
      debugPrint('Favorite update failed: $error');
    }
  }

  Future<void> _addToPlaylist() async {
    final db = AppDatabases.instance.user;
    final lists = await db.select(db.playlists).get();
    if (!mounted) return;
    int? selected = await showModalBottomSheet<int>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const ListTile(title: Text('Add to playlist')),
          for (final p in lists)
            ListTile(leading: const Icon(Icons.playlist_add), title: Text(p.name),
              onTap: () => Navigator.pop(sheet, p.id)),
          ListTile(leading: const Icon(Icons.add), title: const Text('Create new playlist'),
            onTap: () => Navigator.pop(sheet, -1)),
        ]),
      ),
    );
    if (selected == -1 && mounted) {
      final c = TextEditingController();
      final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('New playlist'),
        content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(hintText: 'Playlist name')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Create')),
        ],
      ));
      c.dispose();
      if (name != null && name.isNotEmpty) selected = await db.createPlaylist(name, type: 'video');
      else selected = null;
    }
    if (selected != null && selected >= 0) {
      await VideoLibraryService.addCurrentToPlaylist(db, selected, widget.video);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Added to playlist')));
    }
  }

  /// The audio settings used to choose the engine. Noise-Adaptive Audio needs an engine
  /// with audio filters, so when it is ON the Auto engine is asked for one (exactly like
  /// Audio Studio does). After a total failure the normal engines are allowed again, so
  /// this feature can never stop a video from playing.
  AudioFx _planFx() {
    if (fx.active || _replanned) return fx;
    if (!SmartSettings.instance.noiseOn) return fx;
    return const AudioFx(profile: 'noisy');
  }

  /// Auto Loud: follows the phone's volume and adds a little gain when it is turned full.
  /// It only changes the sound filter of an engine that already has one, so the video is never
  /// reopened and no engine is switched because of the volume.
  Future<void> _autoLoudTick() async {
    if (!autoLoudOn || _loudBusy || !mounted || switching) return;
    final e = engine;
    if (e == null || !e.ready || !e.supportsAudioFx || _muted) return;
    _loudBusy = true;
    try {
      final v = await _sys.invokeMethod<double>('getVolume');
      if (v == null || !mounted) return;
      volume = v;
      final boost = AutoLoud.boostFor(v);
      if (boost == _loudBoost) return;
      final wasLoud = _loudBoost > 100;
      _loudBoost = boost;
      await EngineGuard.run(e.runtimeType.toString(), 'auto-loud', () => e.applyAudio(AutoLoud.apply(fx, boost)));
      if (boost > 100 && !wasLoud) _showHud('Volume ${(volume * 100).round()}% +${boost - 100}%');
    } catch (_) {
      // Auto Loud is a comfort feature: a failure must never disturb playback.
    } finally {
      _loudBusy = false;
    }
  }

  /// Volume text for the on-screen hint (shows the extra gain when Auto Loud is adding some).
  String _volumeText() {
    final base = 'Volume ${(volume * 100).round()}%';
    final extra = autoLoudOn && engine?.supportsAudioFx == true ? AutoLoud.boostFor(volume) - 100 : 0;
    return extra > 0 ? '$base +$extra%' : base;
  }

  // ---------- gestures ----------
  void _onScaleStart(ScaleStartDetails d, double w) {
    _baseZoom = zoom; _g = null; _gDx = 0; _gDy = 0;
    _gStart = engine?.position ?? Duration.zero;
    _gSpeedBase = nearestSpeedIndex(speed);
    _gLeft = d.localFocalPoint.dx < w / 2;
  }

  /// The action the user chose for the swipe that is happening now.
  GestureAction _swipeAction() {
    if (_g == 'h') return gmap.of(GestureSlot.swipeH);
    return gmap.of(_gLeft ? GestureSlot.swipeVLeft : GestureSlot.swipeVRight);
  }

  void _onScaleUpdate(ScaleUpdateDetails d, Size s) {
    final e = engine;
    if (e == null || !e.ready) return;
    if (d.pointerCount >= 2) {
      if (gZoom) setState(() => zoom = (_baseZoom * d.scale).clamp(1.0, 4.0));
      return;
    }
    _gDx += d.focalPointDelta.dx;
    _gDy += d.focalPointDelta.dy;
    if (_g == null) {
      if (d.focalPointDelta.distance < 0.5) return;
      _g = d.focalPointDelta.dx.abs() > d.focalPointDelta.dy.abs() ? 'h' : 'v';
    }
    final action = _swipeAction();
    if (action == GestureAction.none) return;
    // Right swipe / upward swipe = "more".
    final moved = _g == 'h' ? _gDx : -_gDy;
    final step = _g == 'h' ? d.focalPointDelta.dx : -d.focalPointDelta.dy;
    switch (action) {
      case GestureAction.seek:
        final ms = (_gStart.inMilliseconds + moved * 120).round().clamp(0, e.duration.inMilliseconds);
        setState(() => seekPreview = Duration(milliseconds: ms));
      case GestureAction.brightness:
        brightness = (brightness + step / (s.height * .8)).clamp(0.02, 1.0);
        _sys.invokeMethod('setBrightness', {'v': brightness});
        _showHud('Brightness ${(brightness * 100).round()}%');
      case GestureAction.volume:
        volume = (volume + step / (s.height * .8)).clamp(0.0, 1.0);
        _muted = false;
        _sys.invokeMethod('setVolume', {'v': volume});
        _showHud(_volumeText());
      case GestureAction.speed:
        final i = (_gSpeedBase + (moved / 40).round()).clamp(0, gestureSpeedSteps.length - 1);
        final target = gestureSpeedSteps[i];
        if (target != speed) _setSpeed(target);
        _showHud('${target}x');
      default:
        break;
    }
  }

  void _onScaleEnd(ScaleEndDetails d) {
    final p = seekPreview;
    if (p != null) { final current = engine; if (current != null) EngineGuard.run(current.runtimeType.toString(), 'preview-seek', () => current.seek(p)); seekPreview = null; }
    _g = null;
    setState(() {});
  }

  void _toggleMute() {
    if (_muted) {
      volume = _preMuteVol;
      _muted = false;
    } else {
      _preMuteVol = volume > 0 ? volume : .5;
      volume = 0;
      _muted = true;
    }
    _sys.invokeMethod('setVolume', {'v': volume});
    _showHud(_muted ? 'Muted' : _volumeText());
  }

  void _runTapAction(GestureAction a) {
    final e = engine;
    if (e == null) return;
    switch (a) {
      case GestureAction.playPause:
        EngineGuard.run(e.runtimeType.toString(), 'toggle', () => e.setPlaying(!e.playing));
      case GestureAction.back10: _seekRel(-10);
      case GestureAction.fwd10: _seekRel(10);
      case GestureAction.back30: _seekRel(-30);
      case GestureAction.fwd30: _seekRel(30);
      case GestureAction.mute: _toggleMute();
      default: break;
    }
  }

  void _onDoubleTap(double w) {
    final x = _tapAt.dx;
    final slot = x < w / 3 ? GestureSlot.tapLeft : (x > 2 * w / 3 ? GestureSlot.tapRight : GestureSlot.tapCenter);
    _runTapAction(gmap.of(slot));
  }

  // ---------- screen size (one tap) ----------
  /// One tap on the screen button: enlarge the picture to fill the whole screen; tap again and
  /// it goes back to its original (normal) shape. No menu. Long-press opens the old options.
  Future<void> _toggleAppAutoRotate() async {
    final next = !appAutoRotateOn;
    final enabled = await ZebAutoRotate.setEnabled(next);
    if (!mounted) return;
    setState(() => appAutoRotateOn = enabled);
    _showHud(enabled
        ? 'App Auto Rotate ON (Android setting not required)'
        : 'App Auto Rotate OFF');
  }

  void _toggleEnlarge() {
    _touch();
    final t = UiStrings.of(context);
    final wasReel = mode == AspectMode.reel;
    final enlarge = mode == AspectMode.fit;
    setState(() { mode = enlarge ? AspectMode.fill : AspectMode.fit; zoom = 1; });
    if (wasReel) SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _showHud(enlarge ? t.enlarged : t.original);
    // Works even when Android's own Auto-rotate is OFF: the app turns the screen itself.
    if (enlarge) {
      // Flutter must allow every direction, or it would block the turn.
      SystemChrome.setPreferredOrientations(DeviceOrientation.values);
      unawaited(ZebAutoRotate.enterLandscape().then((on) {
        if (mounted && on) setState(() => appAutoRotateOn = true);
      }));
    } else {
      unawaited(ZebAutoRotate.exitToPortrait().then((_) {
        if (mounted) setState(() => appAutoRotateOn = false);
      }));
    }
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

  // Subtitle settings: delay (per video), colour and position (for all videos).
  void _subStyleSheet() => _sheet((set) {
        String t(String k) => PlayerText.of(context, k);
        void delay(int d) {
          setState(() => subDelayMs = (subDelayMs + d).clamp(-30000, 30000));
          prefs?.setInt('sub_delay_${key}', subDelayMs);
          set(() {});
        }
        return Column(mainAxisSize: MainAxisSize.min, children: [
          Text(t('subDelay'), style: const TextStyle(fontWeight: FontWeight.w600)),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton(onPressed: () => delay(-1000), child: const Text('-1s')),
            TextButton(onPressed: () => delay(-100), child: const Text('-0.1s')),
            Text('${(subDelayMs / 1000).toStringAsFixed(1)}s', style: const TextStyle(fontSize: 18)),
            TextButton(onPressed: () => delay(100), child: const Text('+0.1s')),
            TextButton(onPressed: () => delay(1000), child: const Text('+1s')),
          ]),
          Text(t('subDelayHint'), style: const TextStyle(fontSize: 12)),
          const SizedBox(height: 12),
          Text(t('subColor'), style: const TextStyle(fontWeight: FontWeight.w600)),
          Wrap(spacing: 10, children: [
            for (final c in const [0xFFFFFFFF, 0xFFFFEB3B, 0xFF80DEEA, 0xFFA5D6A7, 0xFFFFAB91])
              GestureDetector(
                onTap: () { setState(() => subColor = c); prefs?.setInt('sub_color', c); set(() {}); },
                child: Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: Color(c), shape: BoxShape.circle,
                    border: Border.all(color: subColor == c ? Colors.white : Colors.white24, width: subColor == c ? 3 : 1),
                  ),
                ),
              ),
          ]),
          const SizedBox(height: 12),
          Text(t('subPos'), style: const TextStyle(fontWeight: FontWeight.w600)),
          Slider(
            min: 0, max: 200, value: subLift.clamp(0, 200),
            onChanged: (v) { setState(() => subLift = v); set(() {}); },
            onChangeEnd: (v) => prefs?.setDouble('sub_lift', v),
          ),
          TextButton(
            onPressed: () {
              setState(() { subDelayMs = 0; subColor = 0xFFFFFFFF; subLift = 0; });
              prefs?.setInt('sub_delay_${key}', 0); prefs?.setInt('sub_color', 0xFFFFFFFF); prefs?.setDouble('sub_lift', 0);
              set(() {});
            },
            child: Text(t('reset')),
          ),
        ]);
      });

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

  void _toggleSubs(bool v) {
    setState(() => subsOn = v);
    prefs?.setBool('subs_on', v);
    final current = engine;
    if (current != null) EngineGuard.run(current.runtimeType.toString(), 'toggle-subtitles', () => current.setEmbeddedSubtitles(v));
  }

  Future<void> _applySavedVideoFilters(PlayerEngine target) async {
    var ok = true;
    if (denoiseSettings.enabled) ok = await target.applyVideoDenoise(denoiseSettings) && ok;
    if (enhanceSettings.enabled) ok = await target.applyVideoEnhance(enhanceSettings) && ok;
    if (debandingSettings.enabled) ok = await target.applyVideoDebanding(debandingSettings) && ok;
    if (sharpenSettings.enabled) ok = await target.applyVideoSharpen(sharpenSettings) && ok;
    if (videoColorSettings.enabled) ok = await target.applyVideoColor(videoColorSettings) && ok;
    if (compareOriginal) ok = await target.setVideoEnhancementCompare(true) && ok;
    // Effects an engine cannot run are skipped silently; playback is unaffected.
  }

  void _videoDebandingSheet() => _sheet((set) => VideoDebandingPanel(
        initialSettings: debandingSettings,
        supported: engine?.supportsVideoDebanding == true,
        onApply: (value) {
          debandingSettings = value;
          final current = engine;
          if (current != null) {
            current.applyVideoDebanding(value).then((ok) {
              /* unsupported engines skip this effect silently */
            });
          }
          set(() {});
        },
        onSave: (value) {
          debandingSettings = value;
          value.save();
        },
      ));

  void _videoEnhanceSheet() => _sheet((set) => VideoEnhancePanel(
        initialSettings: enhanceSettings,
        supported: engine?.supportsVideoEnhance == true,
        onApply: (value) {
          enhanceSettings = value;
          engine?.applyVideoEnhance(value);
          set(() {});
        },
        onSave: (value) {
          enhanceSettings = value;
          value.save();
        },
      ));

  void _toggleAdvanced(String id, bool on) {
    final e = engine;
    switch (id) {
      case 'sharpen':
        sharpenSettings = sharpenSettings.copyWith(enabled: on);
        sharpenSettings.save();
        e?.applyVideoSharpen(sharpenSettings);
      case 'enhance':
        enhanceSettings = enhanceSettings.copyWith(enabled: on);
        enhanceSettings.save();
        e?.applyVideoEnhance(enhanceSettings);
      case 'denoise':
        denoiseSettings = denoiseSettings.copyWith(enabled: on);
        denoiseSettings.save();
        e?.applyVideoDenoise(denoiseSettings);
      case 'debanding':
        debandingSettings = debandingSettings.copyWith(enabled: on);
        debandingSettings.save();
        e?.applyVideoDebanding(debandingSettings);
      case 'color':
        colorOn = on;
        videoColorSettings = videoColorSettings.copyWith(enabled: on);
        AdvancedVideoPrefs.setColorOn(on);
        e?.applyVideoColor(videoColorSettings);
    }
  }

  void _advancedSheet() => _sheet((set) {
        Widget row(String id, IconData icon, String title, bool on, VoidCallback tune) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(icon),
              title: Text(title),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  icon: const Icon(Icons.tune),
                  tooltip: 'Fine-tune',
                  onPressed: () { Navigator.pop(context); tune(); },
                ),
                Switch(value: on, onChanged: (v) { _toggleAdvanced(id, v); set(() {}); }),
              ]),
            );
        return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Advanced Video', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          row('sharpen', Icons.hd_outlined, 'Smart Sharpen', sharpenSettings.enabled, _smartSharpenSheet),
          row('enhance', Icons.tune, 'Video Enhance', enhanceSettings.enabled, _videoEnhanceSheet),
          row('denoise', Icons.blur_off, 'Video Denoise', denoiseSettings.enabled, _videoDenoiseSheet),
          row('debanding', Icons.gradient, 'Video Debanding', debandingSettings.enabled, _videoDebandingSheet),
          row('color', Icons.thermostat, 'Gamma & Color Temperature', videoColorSettings.enabled, _videoColorSheet),
        ]);
      });

  void _videoDenoiseSheet() => _sheet((set) => VideoDenoisePanel(
        initialSettings: denoiseSettings,
        supported: engine?.supportsVideoDenoise == true,
        onApply: (value) {
          denoiseSettings = value;
          final current = engine;
          if (current != null) {
            current.applyVideoDenoise(value).then((ok) {
              /* unsupported engines skip this effect silently */
            });
          }
          set(() {});
        },
        onSave: (value) {
          denoiseSettings = value;
          value.save();
        },
      ));

  void _smartSharpenSheet() => _sheet((set) => SmartSharpenPanel(
        initialSettings: sharpenSettings,
        supported: engine?.supportsVideoSharpen == true,
        onApply: (value) {
          sharpenSettings = value;
          final current = engine;
          if (current != null) {
            current.applyVideoSharpen(value).then((ok) {
              /* unsupported engines skip this effect silently */
            });
          }
          set(() {});
        },
        onSave: (value) {
          sharpenSettings = value;
          value.save();
        },
      ));

  void _videoColorSheet() => _sheet((set) => VideoColorPanel(
        initialSettings: videoColorSettings,
        initialCompareOriginal: compareOriginal,
        supported: engine?.supportsVideoColor == true,
        onApply: (value) {
          videoColorSettings = value;
          if (colorOn != value.enabled) {
            colorOn = value.enabled;
            AdvancedVideoPrefs.setColorOn(colorOn);
          }
          final current = engine;
          if (current != null) {
            current.applyVideoColor(value).then((ok) {
              /* unsupported engines skip this effect silently */
            });
          }
          set(() {});
        },
        onSave: (value) {
          videoColorSettings = value;
          VideoColorProfileStore.save(widget.video.uri, value);
          if (mounted) _showHud('Color profile saved for this video');
          set(() {});
        },
        onCompare: (original) {
          compareOriginal = original;
          final current = engine;
          if (current != null) {
            current.setVideoEnhancementCompare(original).then((ok) {
              /* unsupported engines skip this effect silently */
            });
          }
          set(() {});
        },
        onReset: () {
          videoColorSettings = const VideoColorSettings();
          VideoColorProfileStore.clear(widget.video.uri);
          engine?.applyVideoColor(videoColorSettings);
          if (mounted) _showHud('This video color profile was reset');
        },
      ));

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
  /// Where the picture is on the screen (logical pixels), same maths as _video().
  Rect _videoRectFor(Size box) {
    if (box.isEmpty || mode == AspectMode.stretch) return Offset.zero & box;
    final ar = mode == AspectMode.r16x9 ? 16 / 9 : prof.displayAspect;
    if (!ar.isFinite || ar <= 0) return Offset.zero & box;
    final cover = mode == AspectMode.fill || mode == AspectMode.reel;
    final boxAr = box.width / box.height;
    double w, h;
    if (cover == (boxAr > ar)) {
      w = box.width; h = w / ar;
    } else {
      h = box.height; w = h * ar;
    }
    return Rect.fromCenter(center: Offset(box.width / 2, box.height / 2), width: w * zoom, height: h * zoom);
  }

  /// Mood-Sync Edge Glow (Android 10+ only; below that nothing is built or sampled).
  Widget _glowLayer(Size size, bool isPip) {
    final smart = SmartSettings.instance;
    final e = engine;
    if (!smart.glowOn || sdk < 29 || isPip || e == null || !e.ready) return const SizedBox.shrink();
    if (smart.glowOffInBatterySaver && _powerSave) return const SizedBox.shrink();
    return Positioned.fill(
      child: EdgeGlowOverlay(
        videoRect: _videoRectFor(size),
        playing: e.playing,
        intensity: smart.glowIntensity.toDouble(),
        thickness: smart.glowThickness.toDouble(),
        lowPower: _powerSave,
        freeze: controls && !locked,
      ),
    );
  }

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
    final sub = activeSubtitleText(cues, pos - Duration(milliseconds: subDelayMs), on: subsOn);
    final isPip = MediaQuery.of(context).size.height < 260;

    return Theme(
      data: ThemeData.dark(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _smartTouched(),
          child: LayoutBuilder(builder: (context, c) {
          final size = Size(c.maxWidth, c.maxHeight);
          return Stack(fit: StackFit.expand, children: [
            // Mood-Sync Edge Glow sits behind the picture and shows in the empty space around it.
            _glowLayer(size, isPip),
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
            if (sub.isNotEmpty && !isPip)
              Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(bottom: (controls ? 96 : 28) + subLift, left: 16, right: 16),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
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
          
            // Sleep-Smart: "Are you awake?" countdown (always on top).
            if (_sleep != null && (_sleep!.phase == SleepPhase.warning || _sleep!.phase == SleepPhase.fading))
              SleepWarningOverlay(secondsLeft: _sleep!.secondsLeft, onAwake: _smartTouched),
          ]);
        }),
        ),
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
            // Cast to TV (Chromecast / Google TV / Android TV with Chromecast built in).
            CastButton(
              video: widget.video,
              profile: prof,
              position: () => engine?.position ?? Duration.zero,
              subtitlesOn: () => subsOn,
              // Subtitles on the phone (also the offline-made ones) can be sent to the TV.
              phoneCues: () => cues,
              // Keep the player bar on screen while the Cast sheet is open.
              onSheetOpened: () { menuOpen = true; _touch(); },
              onSheetClosed: () { menuOpen = false; _touch(); },
              onCastStarted: () { engine?.setPlaying(false); },
              onCastEnded: (at) { final e = engine; if (e != null && at > Duration.zero) { e.seek(at); } },
            ),
            // CC: generate / translate subtitles.
            IconButton(
              tooltip: PlayerText.of(context, 'autoSubsTip'),
              color: Colors.white,
              icon: const Icon(Icons.closed_caption),
              onPressed: _generateAutoSubtitles,
            ),
            // Subtitles: one tap = ON / OFF. No file picker, no sheet, no other options.
            IconButton(
              icon: Icon(subsOn ? Icons.subtitles : Icons.subtitles_off),
              onPressed: () { _toggleSubs(!subsOn); _showHud(subsOn ? UiStrings.of(context).subsOn : UiStrings.of(context).subsOff); },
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
                  case 'app_auto_rotate': _toggleAppAutoRotate();
                  case 'autosubs': _generateAutoSubtitles();
                  case 'substyle': _subStyleSheet();
                  case 'speed': _speedSheet();
                  case 'sleep': _sleepSheet();
                  case 'advanced': _advancedSheet();
                  case 'ab': setState(() {
                      final p = engine?.position;
                      if (a == null) { a = p; } else if (b == null) { b = p; } else { a = null; b = null; }
                    });
                  case 'lock': _lock();
                  case 'info': _infoSheet();
                  case 'pip': _pip();
                  case 'bookmark': _addBookmark();
                  case 'favorite': _toggleVideoFavorite();
                  case 'playlist': _addToPlaylist();
                  case 'next': _moveInQueue(1);
                  case 'previous': _moveInQueue(-1);
                }
              },
              itemBuilder: (_) {
                final t = UiStrings.of(context);
                return [
                  PopupMenuItem(
                    value: 'app_auto_rotate',
                    child: Row(
                      children: [
                        Icon(appAutoRotateOn ? Icons.screen_rotation : Icons.screen_lock_rotation, size: 20),
                        const SizedBox(width: 10),
                        Text(PlayerText.of(context, appAutoRotateOn ? 'rotOn' : 'rotOff')),
                      ],
                    ),
                  ),
                  PopupMenuItem(value: 'autosubs', child: Text(PlayerText.of(context, 'genAi'))),
                  PopupMenuItem(value: 'substyle', child: Text(PlayerText.of(context, 'subStyle'))),
                  PopupMenuItem(value: 'speed', child: Text(t.speed)),
                  PopupMenuItem(value: 'sleep', child: Text(t.sleepTimer)),
                  PopupMenuItem(value: 'lock', child: Text(t.childLock)),
                  const PopupMenuDivider(),
                  PopupMenuItem(value: 'bookmark', child: Text(PlayerText.of(context, 'addBookmark'))),
                  PopupMenuItem(value: 'favorite', child: Text(PlayerText.of(context, 'toggleFav'))),
                  PopupMenuItem(value: 'playlist', child: Text(PlayerText.of(context, 'addPlaylist'))),
                  if (_hasPrevious) PopupMenuItem(value: 'previous', child: Text(PlayerText.of(context, 'prevVideo'))),
                  if (_hasNext) PopupMenuItem(value: 'next', child: Text(PlayerText.of(context, 'nextVideo'))),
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
            // FittedBox: on a narrow screen the row shrinks a little instead of overflowing.
            LayoutBuilder(builder: (context, box) => FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: box.maxWidth),
                child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(icon: const Icon(Icons.lock_outline), onPressed: _lock),
              if (_hasPrevious) IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 40),
                icon: const Icon(Icons.skip_previous),
                onPressed: () => _moveInQueue(-1),
              ),
              IconButton(icon: const Icon(Icons.replay_10), onPressed: () => _seekRel(-10)),
              IconButton(
                iconSize: 40,
                icon: Icon(e?.playing == true ? Icons.pause_circle : Icons.play_circle),
                onPressed: e == null ? null : () {
                  _touch();
                  // While casting, the big button controls the TV, not the (paused) phone player.
                  if (CastController.instance.connected) { CastController.instance.togglePlay(); return; }
                  EngineGuard.run(e.runtimeType.toString(), 'button-toggle', () => e.setPlaying(!e.playing));
                },
              ),
              IconButton(icon: const Icon(Icons.forward_10), onPressed: () => _seekRel(10)),
              TextButton(onPressed: _speedSheet, style: TextButton.styleFrom(minimumSize: const Size(36, 40), padding: EdgeInsets.zero), child: Text('${speed}x')),
              if (_hasNext) IconButton(
                visualDensity: VisualDensity.compact,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 40),
                icon: const Icon(Icons.skip_next),
                onPressed: () => _moveInQueue(1),
              ),
                ]),
              ),
            )),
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
