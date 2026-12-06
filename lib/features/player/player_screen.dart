import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../engines/audio_fx.dart';
import '../../engines/decode_mode.dart';
import '../library/share_video.dart';
import '../../engines/auto_loud.dart';
import '../../engines/auto_engine.dart' show VideoProfile;
import '../../engines/player_engine.dart';
import '../../data/services/playback_recorder.dart';
import '../../data/app_databases.dart';
import '../../data/services/video_library_service.dart';
import '../../engines/zeb_engine.dart';
import 'player_text.dart';
import 'player_extras.dart';
import 'seek_preview.dart';
import 'chapter_tools.dart';
import 'zeb_auto_rotate.dart';
import '../comfort/eye_comfort.dart';
import '../../core/theme/zeb_motion.dart';
import 'gesture_actions.dart';
import '../cast/cast_controller.dart';
import '../cast/cast_ui.dart';
import '../streaming/stream_cast.dart';
import '../streaming/stream_history.dart';
import '../streaming/stream_registry.dart';
import '../streaming/stream_plan_hook.dart';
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
import '../../core/stability/ignored_error.dart';

enum AspectMode { fit, fill, r16x9, stretch, reel }

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({
    super.key,
    required this.video,
    this.playQueue = const [],
    this.queueIndex = 0,
    this.startAtMs,
  });
  final Video video;
  final List<Video> playQueue;
  final int queueIndex;
  final int? startAtMs;
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  static const _sys = MethodChannel('zeb/system');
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
  int _hideSecs = 4, _seekStep = 10;
  bool _kidsLock = false;
  // Two-finger speed: '' = not decided yet, 'zoom' = pinch, 'speed' = two fingers sliding.
  bool _twoSpeedOn = true;
  String _twoMode = '';
  double _twoDy = 0;
  int _twoBase = 0;
  // Picture-in-Picture buttons (set in Settings > Player > More player options).
  String _pipLayout = 'seek';
  bool? _pipSentPlaying;
  Offset _pan = Offset.zero;
  Timer? _thumbTimer;
  int _thumbTries = 0;
  SmartSharpenSettings sharpenSettings = const SmartSharpenSettings();
  VideoDenoiseSettings denoiseSettings = const VideoDenoiseSettings();
  VideoDebandingSettings debandingSettings = const VideoDebandingSettings();
  VideoColorSettings videoColorSettings = const VideoColorSettings();
  VideoEnhanceSettings enhanceSettings = const VideoEnhanceSettings();
  bool advAllowed = false, colorOn = false;
  double _audioDelay = 0; // seconds, set in the Audio sheet
  List<ChapterInfo> _fileChapters =
      const <ChapterInfo>[]; // chapters inside the file (mpv / FFmpeg engine)
  List<ChapterInfo> _myChapters =
      const <ChapterInfo>[]; // the viewer's own chapters (every engine)
  bool _chaptersTried = false, _myChaptersLoaded = false;
  List<ChapterInfo> get _chapters => mergeChapters(_fileChapters, _myChapters);
  Future<List<AudioTrackInfo>> _audioTracksFuture = Future.value(
    const <AudioTrackInfo>[],
  );
  bool _showRemaining = false; // seek bar right label: total time or time left
  bool compareOriginal = false;
  SharedPreferences? prefs;
  Timer? timer, sleepTimer, hudTimer;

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
  // Automatic Eye Comfort shades (follow the room light; no button).
  final EyeComfort _comfort = EyeComfort();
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
  late final PlaybackRecorder rec = PlaybackRecorder(
    uriOrPath: widget.video.path.isNotEmpty
        ? widget.video.path
        : widget.video.uri,
  );
  bool _recBegun = false;
  bool _autoAdvanced = false;

  @override
  void initState() {
    super.initState();
    StabilityRuntime.onMemoryPressure = _onMemoryPressure;
    unawaited(
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky),
    );
    unawaited(
      ZebAutoRotate.lockPortrait(),
    ); // upright until the screen button is pressed
    unawaited(_comfort.start());
    unawaited(_init());
  }

  /// Fast start: the slow parts (file analysis, phone settings, resume position) run at the
  /// same time instead of one after the other, so the video opens sooner.
  Future<void> _init() async {
    final profFuture = ZebEngine.analyze(widget.video);
    final dbResumeFuture = rec.resumeMs().catchError(
      (Object _) => null,
    ); // User Data database (rename-proof)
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
    _hideSecs = await PlayerExtras.hideSeconds();
    _seekStep = await PlayerExtras.seekSeconds();
    _kidsLock = await PlayerExtras.kidsLock();
    _twoSpeedOn = await PlayerExtras.twoFingerSpeed();
    _pipLayout = await PlayerExtras.pipLayout();
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
    gmap = GestureMap.load(p);
    gZoom = p.getBool('g_zoom') ?? true;
    bgPlay = p.getBool('bg_play') ?? false;
    autoPip = p.getBool('auto_pip') ?? false;
    fx = await AudioFx.load();
    autoLoudOn = await AutoLoud.isOn();
    // Advanced picture tools are loaded only after the user allowed them in Settings > Advanced.
    // Picture tools exist only on Android 10 or newer (older phones: no menu item, nothing applied).
    advAllowed =
        await AdvancedVideoPrefs.isAllowed() &&
        await AdvancedVideoPrefs.isDeviceSupported();
    if (advAllowed) {
      sharpenSettings = await SmartSharpenSettings.load();
      enhanceSettings = await VideoEnhanceSettings.load();
      denoiseSettings = await VideoDenoiseSettings.load();
      debandingSettings = await VideoDebandingSettings.load();
      colorOn = await AdvancedVideoPrefs.isColorOn();
      videoColorSettings = (await VideoColorProfileStore.load(
        widget.video.uri,
      )).copyWith(enabled: colorOn);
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
          unawaited(
            EngineGuard.run(
              e.runtimeType.toString(),
              'remote-toggle',
              () => e.setPlaying(!e.playing),
            ),
          );
        case 'stop':
          if (mounted) unawaited(Navigator.of(context).maybePop());
        case 'pipSeek':
          final int sec = (call.arguments as num?)?.toInt() ?? 0;
          if (sec != 0) _seekRel(sec);
        case 'pipQueue':
          final int step = (call.arguments as num?)?.toInt() ?? 0;
          if (step != 0) _moveInQueue(step);
      }
    });
    prof = await profFuture;
    if (!mounted) return;
    unawaited(SmartSettings.instance.load()); // not needed to start the film
    queue = await ZebEngine.plan(
      widget.video,
      prof,
      _planFx(),
      videoFilters: _videoFiltersWanted,
    );
    if (!mounted) return;
    await _next();
    if (!mounted) return;
    timer = Timer.periodic(
      const Duration(milliseconds: PlaybackTuningConstants.playerTickMs),
      (_) => _tick(),
    );
    _loudTimer = Timer.periodic(
      const Duration(milliseconds: 700),
      (_) => _autoLoudTick(),
    );
    _startThumbnailWatch();
  }

  /// A saved stream gets a picture from what is really playing (a few tries, then it stops).
  void _startThumbnailWatch() {
    final String url = widget.video.uri;
    if (!StreamRegistry.isNetwork(url)) return;
    _thumbTimer = Timer.periodic(const Duration(seconds: 6), (Timer t) async {
      _thumbTries++;
      if (_thumbTries > 8 || !mounted) {
        t.cancel();
        return;
      }
      try {
        final PlayerEngine? e = engine;
        if (e == null || !e.ready || !e.playing) return;
        if (await StreamHistory.hasThumbnail(url)) {
          t.cancel(); // it already has a picture
          return;
        }
        final bytes = await e.snapshot();
        if (bytes == null || bytes.isEmpty) return;
        if (await StreamHistory.saveThumbnail(url, bytes, rejectDark: true)) {
          t.cancel();
        }
      } on Object catch (_) {
        // The picture is a bonus: never disturb the video.
      }
    });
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
    } on Object catch (caught) {
      ignoredError('player_screen._initSystem', caught);
    }
  }

  Future<void> _applyBackgroundSettings() async {
    try {
      await _sys.invokeMethod('autoPip', {'on': autoPip});
      if (bgPlay)
        await _sys.invokeMethod('bgStart', {'title': widget.video.name});
    } on Object catch (caught) {
      ignoredError('player_screen._applyBackgroundSettings', caught);
    }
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
      queue = await ZebEngine.plan(
        widget.video,
        prof,
        _planFx(),
        videoFilters: _videoFiltersWanted,
      );
      if (mounted && queue.isNotEmpty) {
        await _next();
        return;
      }
    }
    if (mounted)
      setState(() {
        engine = null;
        failedAll = true;
      });
  }

  void _onMemoryPressure() {
    final current = engine;
    if (current != null) {
      unawaited(
        EngineGuard.run(
          current.runtimeType.toString(),
          'memory-pressure-tune',
          current.applyPowerTuning,
        ),
      );
    }
  }

  Future<void> _use(EngineKind k) async {
    if (!_attemptedEngines.begin(k.name)) return;
    switching = true;
    final old = engine;
    // A broken engine can report 0, so use the last position that really played.
    if (_goodPos > Duration.zero) resume = _goodPos;
    _seekTarget = null;
    _chaptersTried = false;
    _fileChapters = const <ChapterInfo>[];
    setState(() => engine = null);
    if (old != null)
      await EngineGuard.run(
        old.runtimeType.toString(),
        'switch-dispose',
        old.dispose,
      );
    if (!mounted) return;
    _waited = 0;
    _stall = 0;
    _lastPos = null;
    _remembered = false;
    _applied = false;
    await CrashBreaker.begin(
      widget.video.uri,
      k.name,
    ); // removed again once the video really plays
    final opened = await EngineGuard.capture<PlayerEngine>(
      k.name,
      'open',
      () async => ZebEngine.open(k, widget.video, fx),
    );
    if (!mounted) {
      if (opened != null)
        await EngineGuard.run(
          opened.runtimeType.toString(),
          'late-dispose',
          opened.dispose,
        );
      return;
    }
    if (opened == null) {
      switching = false;
      await _next();
      return;
    }
    _loudBoost =
        100; // the new engine starts clean; the next Auto Loud check sets it again
    if (!mounted) return;
    setState(() {
      kind = k;
      engine = opened;
    });
    switching = false;
  }

  String _codecSig() => '${prof.videoMime}|${prof.audioMime}|${prof.container}';

  void _fail() {
    if (_fallbackInProgress || switching || !mounted) return;
    _fallbackInProgress = true;
    final k = kind;
    if (k != null) {
      unawaited(ZebEngine.markBad(widget.video, k));
      unawaited(
        StreamPlanHook.recordFailed(widget.video.uri, k),
      ); // network streams only
      unawaited(rec.engineResult(k.name, false, codecSignature: _codecSig()));
      unawaited(ZebLog.add('engine-fail', engine: k.name, detail: _codecSig()));
    }
    unawaited(
      _next().whenComplete(() {
        _fallbackInProgress = false;
      }),
    );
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
    unawaited(
      ZebLog.add('reopen-same-place', engine: k.name, detail: _codecSig()),
    );
    _attemptedEngines.forget(k.name);
    unawaited(_use(k));
  }

  /// True when the user has turned on at least one Advanced Video effect.
  bool get _videoFiltersWanted =>
      advAllowed &&
      (sharpenSettings.enabled ||
          enhanceSettings.enabled ||
          denoiseSettings.enabled ||
          debandingSettings.enabled ||
          videoColorSettings.enabled);

  bool _unsupportedNoticeShown = false;

  /// The settings the user turned on stay as they are. If this video's engine cannot do some of
  /// them, one short message says so (the video cannot do it, the app is fine).
  void _noticeUnsupported(PlayerEngine e) {
    if (_unsupportedNoticeShown) return;
    final names = <String>[
      if (advAllowed && sharpenSettings.enabled && !e.supportsVideoSharpen)
        'Smart Sharpen',
      if (advAllowed && enhanceSettings.enabled && !e.supportsVideoEnhance)
        'Video Enhance',
      if (advAllowed && denoiseSettings.enabled && !e.supportsVideoDenoise)
        'Video Denoise',
      if (advAllowed && debandingSettings.enabled && !e.supportsVideoDebanding)
        'Video Debanding',
      if (advAllowed && videoColorSettings.enabled && !e.supportsVideoColor)
        'Gamma & Color Temperature',
      if (fx.active && !e.supportsAudioFx) 'Audio Studio',
    ];
    if (names.isEmpty) return;
    _unsupportedNoticeShown = true;
    _tellUnsupported(
      names.length == 1
          ? '${names.first} is not supported on this video.'
          : 'This video does not support: ${names.join(', ')}.',
    );
  }

  void _tick() {
    final e = engine;
    if (e == null || switching || !mounted) return;
    _syncPip(e.playing);
    try {
      if (e.ready) {
        if (!_applied) {
          _applied = true;
          if (advAllowed &&
              (sharpenSettings.enabled ||
                  enhanceSettings.enabled ||
                  denoiseSettings.enabled ||
                  debandingSettings.enabled ||
                  videoColorSettings.enabled ||
                  compareOriginal)) {
            unawaited(_applySavedVideoFilters(e));
          }
          if (resume > Duration.zero) {
            unawaited(
              EngineGuard.run(
                e.runtimeType.toString(),
                'seek-resume',
                () => e.seek(resume),
              ),
            );
            _seekTarget = resume;
            _seekChecks = 0;
            resume = Duration.zero;
          }
          if (speed != 1)
            unawaited(
              EngineGuard.run(
                e.runtimeType.toString(),
                'set-speed',
                () => e.setSpeed(speed),
              ),
            );
          unawaited(
            EngineGuard.run(
              e.runtimeType.toString(),
              'embedded-subtitles',
              () => e.setEmbeddedSubtitles(true),
            ),
          );
          _noticeUnsupported(e);
          unawaited(_loadChapters(e));
          unawaited(_loadMyChapters());
        } else {
          final pos = e.position;
          if (e.failed) {
            _recover();
            return;
          } // error in the middle of the movie
          final target = _seekTarget;
          if (target != null) {
            // Some engines ignore an early seek and start from 0: ask again.
            if (pos >= target - const Duration(seconds: 10) ||
                _seekChecks >= 12) {
              _seekTarget = null;
            } else if (++_seekChecks % 4 == 0) {
              unawaited(
                EngineGuard.run(
                  e.runtimeType.toString(),
                  'seek-resume',
                  () => e.seek(target),
                ),
              );
            }
          } else if (pos > Duration.zero) {
            _goodPos = pos;
          }
          final atEnd =
              e.duration > Duration.zero &&
              pos.inMilliseconds >= e.duration.inMilliseconds - 650;
          final naturallyReachedEnd =
              e.playing ||
              (_lastPos != null &&
                  _lastPos!.inMilliseconds >=
                      e.duration.inMilliseconds - 2000 &&
                  pos >= _lastPos!);
          if (!_autoAdvanced && atEnd && naturallyReachedEnd) {
            _autoAdvanced = true;
            if (_hasNext) {
              _moveInQueue(1);
              return;
            }
          }
          if (++_tickN % 4 == 0 && _seekTarget == null && pos > Duration.zero)
            unawaited(prefs?.setInt(key, pos.inMilliseconds));
          if (_tickN % 20 == 0 && _seekTarget == null)
            unawaited(rec.tick(pos, e.duration, playing: e.playing));
          if (e.playing && seekPreview == null) {
            if (_lastPos != null && pos == _lastPos) {
              ++_stall;
              // Quiet self-healing, nothing is shown to the user:
              // 2.5 s and 5 s frozen: gentle nudge. 8 s frozen: reopen at the same place.
              if (_stall == PlaybackTuningConstants.softStallTicks ||
                  _stall == PlaybackTuningConstants.repeatedStallTicks) {
                unawaited(
                  ZebLog.add(
                    'freeze-nudge',
                    engine: kind?.name ?? '',
                    detail: '${_stall * 500 ~/ 1000}s',
                  ),
                );
                unawaited(
                  EngineGuard.run(
                    e.runtimeType.toString(),
                    'stall-nudge',
                    () async {
                      await e.seek(pos);
                      await e.setPlaying(true);
                    },
                  ),
                );
              }
              if (_stall >= PlaybackTuningConstants.hardStallTicks) {
                _recover();
                return;
              }
            } else {
              _stall = 0;
              if (++_healthy >= 120) {
                _healthy = 0;
                _recoveries = 0;
                _replanned = false;
              } // 1 good minute
            }
          }
          _smartOnTick(e, pos);
          StreamCast.autoHandoff(
            widget.video,
            e,
            pos,
          ); // stream + TV already connected: show it on the TV too
          _lastPos = pos;
          if (!_remembered && e.playing && pos > const Duration(seconds: 4)) {
            _remembered = true;
            unawaited(
              CrashBreaker.markPlaying(),
            ); // from here a sudden death counts as a strike, not an instant verdict
            if (kind != null) {
              unawaited(ZebEngine.remember(widget.video, kind!));
              unawaited(
                StreamPlanHook.recordStarted(widget.video.uri, kind!),
              ); // network streams only
              unawaited(
                rec.engineResult(kind!.name, true, codecSignature: _codecSig()),
              );
              if (!_recBegun) {
                _recBegun = true;
                unawaited(rec.begin(engine: kind!.name));
              }
            }
          }
          if (a != null && b != null && pos >= b!)
            unawaited(
              EngineGuard.run(
                e.runtimeType.toString(),
                'loop-seek',
                () => e.seek(a!),
              ),
            );
        }
      } else if (e.failed ||
          ++_waited > PlaybackTuningConstants.startupWaitTicks) {
        _fail();
        return;
      }
      if (controls &&
          !menuOpen &&
          _hideSecs > 0 &&
          DateTime.now().difference(_touched).inSeconds >= _hideSecs &&
          e.playing)
        controls = false;
      setState(() {});
    } on Object catch (error) {
      debugPrint('ZEB player engine tick failed: $error');
      _fail();
    }
  }

  @override
  void dispose() {
    _remote.setMethodCallHandler(null);
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    StabilityRuntime.onMemoryPressure = null;
    unawaited(CrashBreaker.clear());
    timer?.cancel();
    _loudTimer?.cancel();
    _thumbTimer?.cancel();
    sleepTimer?.cancel();
    hudTimer?.cancel();
    _lockIconTimer?.cancel();
    final smartSleep = _sleep;
    _sleep = null;
    smartSleep?.removeListener(_onSleepChanged);
    smartSleep?.dispose(); // stops the sensors and restores the volume
    final smartNoise = _noise;
    _noise = null;
    smartNoise
        ?.dispose(); // stops the microphone and puts the sound settings back
    Duration? pos;
    try {
      if (engine?.ready == true) pos = engine!.position;
    } on Object catch (_) {
      pos = null;
    }
    if (pos != null) unawaited(prefs?.setInt(key, pos.inMilliseconds));
    if (pos != null) unawaited(rec.end(pos));
    final closingEngine = engine;
    engine = null;
    if (closingEngine != null)
      unawaited(
        EngineGuard.run(
          closingEngine.runtimeType.toString(),
          'dispose',
          closingEngine.dispose,
        ),
      );
    _comfort.dispose();
    unawaited(ZebAutoRotate.stop());
    unawaited(SystemChrome.setPreferredOrientations(DeviceOrientation.values));
    unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
    unawaited(_sys.invokeMethod('keepOn', {'on': false}).catchError((_) {}));
    unawaited(_sys.invokeMethod('autoPip', {'on': false}).catchError((_) {}));
    unawaited(_sys.invokeMethod('bgStop').catchError((_) {}));
    super.dispose();
  }

  // ---------- helpers ----------
  void _touch() {
    _touched = DateTime.now();
  }

  // ---------- Smart features (work with every engine: they only use position / play state) ----------
  void _onSleepChanged() {
    if (mounted) setState(() {});
  }

  void _smartOnTick(PlayerEngine e, Duration pos) {
    try {
      final smart = SmartSettings.instance;
      if (!smart.isLoaded) {
        unawaited(smart.load());
        return;
      }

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
              if (en != null)
                await EngineGuard.run(
                  en.runtimeType.toString(),
                  'sleep-pause',
                  () => en.setPlaying(false),
                );
            },
            getVolume: () async =>
                (await _sys.invokeMethod<double>('getVolume')) ?? volume,
            setVolume: (v) async {
              await _sys.invokeMethod('setVolume', {'v': v});
            },
            lastTouch: () => _smartTouch,
            videoKey: key,
          );
          sleep.addListener(_onSleepChanged);
        }
        if (sleep.phase == SleepPhase.paused && e.playing) {
          sleep.acknowledgePaused();
          unawaited(_askSleepResume());
        }
        if (!sleep.isRunning &&
            !_sleepStarting &&
            e.playing &&
            sleep.phase != SleepPhase.paused) {
          _sleepStarting = true;
          unawaited(sleep.start().whenComplete(() => _sleepStarting = false));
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
              await EngineGuard.run(
                en.runtimeType.toString(),
                'noise-apply-audio',
                () => en.applyAudio(f),
              );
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
                queue = await ZebEngine.plan(
                  widget.video,
                  prof,
                  _planFx(),
                  videoFilters: _videoFiltersWanted,
                );
                if (mounted) await _next();
              } finally {
                _noiseMoving = false;
              }
            }());
          }
        } else if (!noise.isRunning && !_noiseStarting && e.playing) {
          _noiseStarting = true;
          unawaited(noise.start().whenComplete(() => _noiseStarting = false));
        }
      } else if (_noise != null) {
        final old = _noise!;
        _noise = null;
        _noiseMoved = false;
        old.dispose();
      }

      // Mood-Sync Edge Glow: remember if Battery Saver is on (checked every 30 s, only while the glow is ON).
      if (smart.glowOn &&
          sdk >= 29 &&
          DateTime.now().difference(_powerCheckedAt).inSeconds >= 30) {
        _powerCheckedAt = DateTime.now();
        unawaited(() async {
          try {
            final m = await _sys.invokeMethod<Map<dynamic, dynamic>>(
              'batteryInfo',
            );
            _powerSave = m?['powerSave'] == true;
          } on Object catch (_) {
            _powerSave = false;
          }
        }());
      }
    } on Object catch (error) {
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
      await EngineGuard.run(
        e.runtimeType.toString(),
        'sleep-ask-pause',
        () => e.setPlaying(false),
      );
      if (!mounted) return;
      final yes = await askResumeFromAwake(context, saved);
      final en = engine;
      if (!mounted || en == null) return;
      if (yes)
        await EngineGuard.run(
          en.runtimeType.toString(),
          'sleep-resume-seek',
          () => en.seek(saved),
        );
      await EngineGuard.run(
        en.runtimeType.toString(),
        'sleep-resume-play',
        () => en.setPlaying(true),
      );
      await AwakePositionStore.clear(key);
    } on Object catch (_) {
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
    hudTimer = Timer(const Duration(milliseconds: 900), () {
      if (mounted) setState(() => hud = null);
    });
  }

  void _seekRel(int sec) {
    final e = engine;
    if (e == null || !e.ready) return;
    final t = e.position + Duration(seconds: sec);
    final clamped = Duration(
      milliseconds: t.inMilliseconds.clamp(
        0,
        math.max(0, e.duration.inMilliseconds),
      ),
    );
    unawaited(
      EngineGuard.run(
        e.runtimeType.toString(),
        'gesture-seek',
        () => e.seek(clamped),
      ),
    );
    _showHud('${sec > 0 ? '+' : ''}$sec s');
  }

  Future<void> _setSpeed(double s) async {
    speed = s;
    final current = engine;
    if (current != null)
      await EngineGuard.run(
        current.runtimeType.toString(),
        'set-speed',
        () => current.setSpeed(s),
      );
    if (mounted) setState(() {});
  }

  bool get _hasPrevious => widget.playQueue.isNotEmpty && widget.queueIndex > 0;
  bool get _hasNext =>
      widget.playQueue.isNotEmpty &&
      widget.queueIndex < widget.playQueue.length - 1;

  void _moveInQueue(int step) {
    final nextIndex = widget.queueIndex + step;
    if (widget.playQueue.isEmpty ||
        nextIndex < 0 ||
        nextIndex >= widget.playQueue.length)
      return;
    final nextVideo = widget.playQueue[nextIndex];
    unawaited(
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => PlayerScreen(
            video: nextVideo,
            playQueue: widget.playQueue,
            queueIndex: nextIndex,
          ),
        ),
      ),
    );
  }

  Future<void> _addBookmark() async {
    final e = engine;
    if (e == null) return;
    try {
      final key = await VideoLibraryService.keyFor(widget.video);
      await AppDatabases.instance.user.addBookmark(
        key,
        e.position.inMilliseconds,
        label: 'Bookmark ${_formatClock(e.position)}',
      );
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Bookmark saved')));
    } on Object catch (error) {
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              added ? 'Added to Favorites' : 'Removed from Favorites',
            ),
          ),
        );
      }
    } on Object catch (error) {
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ListTile(title: Text('Add to playlist')),
            for (final p in lists)
              ListTile(
                leading: const Icon(Icons.playlist_add),
                title: Text(p.name),
                onTap: () => Navigator.pop(sheet, p.id),
              ),
            ListTile(
              leading: const Icon(Icons.add),
              title: const Text('Create new playlist'),
              onTap: () => Navigator.pop(sheet, -1),
            ),
          ],
        ),
      ),
    );
    if (selected == -1 && mounted) {
      final c = TextEditingController();
      final name = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('New playlist'),
          content: TextField(
            controller: c,
            autofocus: true,
            decoration: const InputDecoration(hintText: 'Playlist name'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Create'),
            ),
          ],
        ),
      );
      c.dispose();
      if (name != null && name.isNotEmpty) {
        selected = await db.createPlaylist(name, type: 'video');
      } else {
        selected = null;
      }
    }
    if (selected != null && selected >= 0) {
      await VideoLibraryService.addCurrentToPlaylist(
        db,
        selected,
        widget.video,
      );
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Added to playlist')));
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
    if (e == null || !e.ready || _muted) return;
    final viaFilter = e.supportsAudioFx;
    if (!viaFilter && !e.supportsNativeGain) return;
    _loudBusy = true;
    try {
      final v = await _sys.invokeMethod<double>('getVolume');
      if (v == null || !mounted) return;
      volume = v;
      final boost = AutoLoud.boostFor(v);
      if (boost == _loudBoost) return;
      final wasLoud = _loudBoost > 100;
      _loudBoost = boost;
      if (viaFilter) {
        await EngineGuard.run(
          e.runtimeType.toString(),
          'auto-loud',
          () => e.applyAudio(AutoLoud.apply(fx, boost)),
        );
      } else {
        await EngineGuard.run(
          e.runtimeType.toString(),
          'auto-loud',
          () => e.setNativeGain(AutoLoud.gainDbFor(v)),
        );
      }
      if (boost > 100 && !wasLoud)
        _showHud('Volume ${(volume * 100).round()}% +${boost - 100}%');
    } on Object catch (_) {
      // Auto Loud is a comfort feature: a failure must never disturb playback.
    } finally {
      _loudBusy = false;
    }
  }

  /// Volume text for the on-screen hint (shows the extra gain when Auto Loud is adding some).
  String _volumeText() {
    final base = 'Volume ${(volume * 100).round()}%';
    final extra =
        autoLoudOn &&
            (engine?.supportsAudioFx == true ||
                engine?.supportsNativeGain == true)
        ? AutoLoud.boostFor(volume) - 100
        : 0;
    return extra > 0 ? '$base +$extra%' : base;
  }

  // ---------- gestures ----------
  void _onScaleStart(ScaleStartDetails d, double w) {
    _baseZoom = zoom;
    _twoMode = '';
    _twoDy = 0;
    _g = null;
    _gDx = 0;
    _gDy = 0;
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
      // Two fingers: a pinch zooms (as before); two fingers sliding up or down together
      // change the speed. The first movement decides which one this gesture is.
      if (_twoMode.isEmpty) {
        _twoDy += d.focalPointDelta.dy;
        if ((d.scale - 1).abs() > 0.06 || !_twoSpeedOn) {
          _twoMode = 'zoom';
        } else if (_twoDy.abs() > 28) {
          _twoMode = 'speed';
          _twoBase = _gSpeedBase;
          _twoDy = 0;
        } else {
          return; // still deciding
        }
      }
      if (_twoMode == 'speed') {
        _twoDy += d.focalPointDelta.dy;
        final int i = (_twoBase + (-_twoDy / 40).round()).clamp(
          0,
          gestureSpeedSteps.length - 1,
        );
        final double target = gestureSpeedSteps[i];
        if (target != speed) unawaited(_setSpeed(target));
        _showHud('${target}x');
        return;
      }
      if (gZoom) {
        setState(() {
          zoom = (_baseZoom * d.scale).clamp(1.0, 4.0);
          if (zoom <= 1.0) {
            _pan = Offset.zero;
          } else {
            _pan = _clampPan(_pan, s);
          }
        });
      }
      return;
    }
    if (zoom > 1.0 && gZoom) {
      // Zoomed in: one finger moves the picture (pan) instead of seeking or changing volume.
      setState(() => _pan = _clampPan(_pan + d.focalPointDelta, s));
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
        final ms = (_gStart.inMilliseconds + moved * 120).round().clamp(
          0,
          e.duration.inMilliseconds,
        );
        setState(() => seekPreview = Duration(milliseconds: ms));
      case GestureAction.brightness:
        brightness = (brightness + step / (s.height * .8)).clamp(0.02, 1.0);
        unawaited(_sys.invokeMethod('setBrightness', {'v': brightness}));
        _showHud('Brightness ${(brightness * 100).round()}%');
      case GestureAction.volume:
        volume = (volume + step / (s.height * .8)).clamp(0.0, 1.0);
        _muted = false;
        unawaited(_sys.invokeMethod('setVolume', {'v': volume}));
        _showHud(_volumeText());
      case GestureAction.speed:
        final i = (_gSpeedBase + (moved / 40).round()).clamp(
          0,
          gestureSpeedSteps.length - 1,
        );
        final target = gestureSpeedSteps[i];
        if (target != speed) unawaited(_setSpeed(target));
        _showHud('${target}x');
      default:
        break;
    }
  }

  Offset _clampPan(Offset o, Size s) {
    final double mx = s.width * (zoom - 1) / 2;
    final double my = s.height * (zoom - 1) / 2;
    return Offset(o.dx.clamp(-mx, mx), o.dy.clamp(-my, my));
  }

  /// Keyboard and TV remote. With the controls hidden the arrows seek and change the volume;
  /// with them shown the arrows keep moving focus between buttons.
  bool _onHardwareKey(KeyEvent ev) {
    if (!mounted || ev is KeyUpEvent) return false;
    if (ModalRoute.of(context)?.isCurrent != true) return false;
    final LogicalKeyboardKey k = ev.logicalKey;
    final bool first = ev is KeyDownEvent;
    if (locked) return false;
    if (isPlayPauseKey(k) ||
        (!controls &&
            (k == LogicalKeyboardKey.enter ||
                k == LogicalKeyboardKey.select ||
                k == LogicalKeyboardKey.numpadEnter))) {
      if (first) _runTapAction(GestureAction.playPause);
      _touch();
      return true;
    }
    if (k == LogicalKeyboardKey.mediaFastForward ||
        (!controls && k == LogicalKeyboardKey.arrowRight)) {
      _seekRel(_seekStep);
      _showHud('+$_seekStep s');
      _touch();
      return true;
    }
    if (k == LogicalKeyboardKey.mediaRewind ||
        (!controls && k == LogicalKeyboardKey.arrowLeft)) {
      _seekRel(-_seekStep);
      _showHud('-$_seekStep s');
      _touch();
      return true;
    }
    if (!controls &&
        (k == LogicalKeyboardKey.arrowUp || k == LogicalKeyboardKey.arrowDown)) {
      volume = (volume + (k == LogicalKeyboardKey.arrowUp ? 0.05 : -0.05))
          .clamp(0.0, 1.0);
      _muted = false;
      unawaited(_sys.invokeMethod('setVolume', {'v': volume}));
      _showHud(_volumeText());
      return true;
    }
    if (first && k == LogicalKeyboardKey.keyM) {
      _toggleMute();
      return true;
    }
    return false;
  }

  void _onScaleEnd(ScaleEndDetails d) {
    final p = seekPreview;
    if (p != null) {
      final current = engine;
      if (current != null)
        unawaited(
          EngineGuard.run(
            current.runtimeType.toString(),
            'preview-seek',
            () => current.seek(p),
          ),
        );
      seekPreview = null;
    }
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
    unawaited(_sys.invokeMethod('setVolume', {'v': volume}));
    _showHud(_muted ? 'Muted' : _volumeText());
  }

  void _runTapAction(GestureAction a) {
    final e = engine;
    if (e == null) return;
    switch (a) {
      case GestureAction.playPause:
        unawaited(
          EngineGuard.run(
            e.runtimeType.toString(),
            'toggle',
            () => e.setPlaying(!e.playing),
          ),
        );
      case GestureAction.back10:
        _seekRel(-_seekStep);
      case GestureAction.fwd10:
        _seekRel(_seekStep);
      case GestureAction.back30:
        _seekRel(-30);
      case GestureAction.fwd30:
        _seekRel(30);
      case GestureAction.mute:
        _toggleMute();
      default:
        break;
    }
  }

  void _onDoubleTap(double w) {
    final x = _tapAt.dx;
    final slot = x < w / 3
        ? GestureSlot.tapLeft
        : (x > 2 * w / 3 ? GestureSlot.tapRight : GestureSlot.tapCenter);
    _runTapAction(gmap.of(slot));
  }

  // ---------- screen size (one tap) ----------
  /// One tap on the screen button: enlarge the picture to fill the whole screen; tap again and
  /// it goes back to its original (normal) shape. No menu. Long-press opens the old options.
  void _toggleEnlarge() {
    _touch();
    final t = UiStrings.of(context);
    final wasReel = mode == AspectMode.reel;
    final enlarge = mode == AspectMode.fit;
    setState(() {
      mode = enlarge ? AspectMode.fill : AspectMode.fit;
      zoom = 1;
    });
    if (wasReel)
      unawaited(
        SystemChrome.setPreferredOrientations(DeviceOrientation.values),
      );
    _showHud(enlarge ? t.enlarged : t.original);
    // Works even when Android's own Auto-rotate is OFF: the app turns the screen itself.
    if (enlarge) {
      // Flutter must allow every direction, or it would block the turn.
      unawaited(
        SystemChrome.setPreferredOrientations(DeviceOrientation.values),
      );
      unawaited(
        ZebAutoRotate.enterLandscape().then((on) {
          if (mounted && on) setState(() => appAutoRotateOn = true);
        }),
      );
    } else {
      unawaited(
        ZebAutoRotate.exitToPortrait().then((_) {
          if (mounted) setState(() => appAutoRotateOn = false);
        }),
      );
    }
  }

  // ---------- lock ----------
  void _lock() {
    setState(() {
      locked = true;
      controls = false;
      _lockIconShown = false;
    });
    unawaited(
      ZebAutoRotate.setLocked(true),
    ); // locked: the screen direction is frozen
  }

  void _unlock() {
    _lockIconTimer?.cancel();
    setState(() {
      locked = false;
      _lockIconShown = false;
      controls = true;
    });
    unawaited(ZebAutoRotate.setLocked(false));
    _touch();
  }

  void _peekLockIcon() {
    _lockIconTimer?.cancel();
    setState(() => _lockIconShown = true);
    _lockIconTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _lockIconShown = false);
    });
  }

  // ---------- sheets ----------
  Future<void> _sheet(Widget Function(StateSetter) body) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => StatefulBuilder(
          builder: (c, set) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SingleChildScrollView(child: body(set)),
            ),
          ),
        ),
      );

  /// Change the decoding (Auto / HW / HW+ / SW) while the film plays: the same film restarts
  /// from where it was, with the engines ordered for the new choice.
  void _decodeSheet() => _sheet((set) {
    final String lang = Localizations.localeOf(context).languageCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(DecodeText.title(lang)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final m in DecodeMode.values)
              ChoiceChip(
                label: Text(DecodeText.label(m, lang)),
                selected: DecodePref.current == m,
                onSelected: (_) {
                  unawaited(_applyDecode(m));
                  set(() {});
                },
              ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          DecodeText.sub(DecodePref.current, lang),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  });

  Future<void> _applyDecode(DecodeMode m) async {
    if (m == DecodePref.current || switching) return;
    await DecodePref.save(m);
    if (!mounted) return;
    final e = engine;
    if (e != null && e.ready && e.position > Duration.zero) {
      _goodPos = e.position; // the film restarts from here
    }
    _attemptedEngines.clear();
    queue = await ZebEngine.plan(
      widget.video,
      prof,
      _planFx(),
      videoFilters: _videoFiltersWanted,
    );
    if (mounted) await _next();
  }

  void _shareVideo() => unawaited(ShareVideo.send(context, widget.video));

  void _speedSheet() => _sheet(
    (set) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(UiStrings.of(context).speed),
        Wrap(
          spacing: 8,
          children: [
            for (final s in const [
              0.25,
              0.5,
              0.75,
              1.0,
              1.25,
              1.5,
              2.0,
              3.0,
              4.0,
            ])
              ChoiceChip(
                label: Text('${s}x'),
                selected: speed == s,
                onSelected: (_) {
                  unawaited(_setSpeed(s));
                  set(() {});
                },
              ),
          ],
        ),
      ],
    ),
  );

  void _aspectSheet() => _sheet(
    (set) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Screen'),
        Wrap(
          spacing: 8,
          children: [
            for (final m in const [
              (AspectMode.fit, 'Fit'),
              (AspectMode.fill, 'Fill'),
              (AspectMode.r16x9, '16:9'),
              (AspectMode.stretch, 'Stretch'),
            ])
              ChoiceChip(
                label: Text(m.$2),
                selected: mode == m.$1,
                onSelected: (_) {
                  setState(() {
                    mode = m.$1;
                    zoom = 1;
                  });
                  set(() {});
                },
              ),
            ChoiceChip(
              label: const Text('Reel 9:16'),
              selected: mode == AspectMode.reel,
              onSelected: (_) {
                setState(() {
                  mode = AspectMode.reel;
                  zoom = 1;
                });
                unawaited(
                  SystemChrome.setPreferredOrientations([
                    DeviceOrientation.portraitUp,
                  ]),
                );
                set(() {});
              },
            ),
            ActionChip(
              avatar: const Icon(Icons.tv, size: 18),
              label: const Text('TV (landscape)'),
              onPressed: () {
                setState(() {
                  mode = AspectMode.fit;
                  zoom = 1;
                });
                unawaited(
                  SystemChrome.setPreferredOrientations([
                    DeviceOrientation.landscapeLeft,
                    DeviceOrientation.landscapeRight,
                  ]),
                );
                Navigator.pop(context);
              },
            ),
          ],
        ),
      ],
    ),
  );

  Future<void> _applySavedVideoFilters(PlayerEngine target) async {
    var ok = true;
    if (denoiseSettings.enabled)
      ok = await target.applyVideoDenoise(denoiseSettings) && ok;
    if (enhanceSettings.enabled)
      ok = await target.applyVideoEnhance(enhanceSettings) && ok;
    if (debandingSettings.enabled)
      ok = await target.applyVideoDebanding(debandingSettings) && ok;
    if (sharpenSettings.enabled)
      ok = await target.applyVideoSharpen(sharpenSettings) && ok;
    if (videoColorSettings.enabled)
      ok = await target.applyVideoColor(videoColorSettings) && ok;
    if (compareOriginal)
      ok = await target.setVideoEnhancementCompare(true) && ok;
    // Effects an engine cannot run are skipped silently; playback is unaffected.
  }

  void _videoDebandingSheet() => _sheet(
    (set) => VideoDebandingPanel(
      initialSettings: debandingSettings,
      supported: engine?.supportsVideoDebanding == true,
      onApply: (value) {
        debandingSettings = value;
        final current = engine;
        if (current != null) {
          unawaited(
            current.applyVideoDebanding(value).then((ok) {
              /* unsupported engines skip this effect silently */
            }),
          );
        }
        set(() {});
      },
      onSave: (value) {
        debandingSettings = value;
        unawaited(value.save());
      },
    ),
  );

  void _videoEnhanceSheet() => _sheet(
    (set) => VideoEnhancePanel(
      initialSettings: enhanceSettings,
      supported: engine?.supportsVideoEnhance == true,
      onApply: (value) {
        enhanceSettings = value;
        unawaited(engine?.applyVideoEnhance(value));
        set(() {});
      },
      onSave: (value) {
        enhanceSettings = value;
        unawaited(value.save());
      },
    ),
  );

  /// Which engines can do each Advanced Video effect.
  bool _advancedSupported(String id) {
    final e = engine;
    if (e == null) return false;
    return switch (id) {
      'sharpen' => e.supportsVideoSharpen,
      'enhance' => e.supportsVideoEnhance,
      'denoise' => e.supportsVideoDenoise,
      'debanding' => e.supportsVideoDebanding,
      'color' => e.supportsVideoColor,
      _ => false,
    };
  }

  static const Map<String, String> _advancedNames = {
    'sharpen': 'Smart Sharpen',
    'enhance': 'Video Enhance',
    'denoise': 'Video Denoise',
    'debanding': 'Video Debanding',
    'color': 'Gamma & Color Temperature',
  };

  /// The user turned an effect on but the engine refused it: say so plainly (the video, not the app).
  void _afterApply(Future<bool>? result, bool on, String id) {
    if (result == null || !on) return;
    unawaited(
      result.then((ok) {
        if (!ok)
          _tellUnsupported(
            '${_advancedNames[id]} is not supported on this video.',
          );
      }),
    );
  }

  void _toggleAdvanced(String id, bool on) {
    final e = engine;
    switch (id) {
      case 'sharpen':
        sharpenSettings = sharpenSettings.copyWith(enabled: on);
        unawaited(sharpenSettings.save());
        _afterApply(e?.applyVideoSharpen(sharpenSettings), on, id);
      case 'enhance':
        enhanceSettings = enhanceSettings.copyWith(enabled: on);
        unawaited(enhanceSettings.save());
        _afterApply(e?.applyVideoEnhance(enhanceSettings), on, id);
      case 'denoise':
        denoiseSettings = denoiseSettings.copyWith(enabled: on);
        unawaited(denoiseSettings.save());
        _afterApply(e?.applyVideoDenoise(denoiseSettings), on, id);
      case 'debanding':
        debandingSettings = debandingSettings.copyWith(enabled: on);
        unawaited(debandingSettings.save());
        _afterApply(e?.applyVideoDebanding(debandingSettings), on, id);
      case 'color':
        colorOn = on;
        videoColorSettings = videoColorSettings.copyWith(enabled: on);
        unawaited(AdvancedVideoPrefs.setColorOn(on));
        _afterApply(e?.applyVideoColor(videoColorSettings), on, id);
    }
  }

  void _advancedSheet() => _sheet((set) {
    Widget row(
      String id,
      IconData icon,
      String title,
      bool on,
      VoidCallback tune,
    ) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.tune),
            tooltip: 'Fine-tune',
            onPressed: () {
              Navigator.pop(context);
              tune();
            },
          ),
          Switch(
            value: on,
            onChanged: (v) {
              if (v && !_advancedSupported(id)) {
                // Not turned on: this video's engine cannot do it.
                _tellUnsupported('$title is not supported on this video.');
                return;
              }
              _toggleAdvanced(id, v);
              set(() {});
            },
          ),
        ],
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Advanced Video',
          style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        row(
          'sharpen',
          Icons.hd_outlined,
          'Smart Sharpen',
          sharpenSettings.enabled,
          _smartSharpenSheet,
        ),
        row(
          'enhance',
          Icons.tune,
          'Video Enhance',
          enhanceSettings.enabled,
          _videoEnhanceSheet,
        ),
        row(
          'denoise',
          Icons.blur_off,
          'Video Denoise',
          denoiseSettings.enabled,
          _videoDenoiseSheet,
        ),
        row(
          'debanding',
          Icons.gradient,
          'Video Debanding',
          debandingSettings.enabled,
          _videoDebandingSheet,
        ),
        row(
          'color',
          Icons.thermostat,
          'Gamma & Color Temperature',
          videoColorSettings.enabled,
          _videoColorSheet,
        ),
      ],
    );
  });

  void _videoDenoiseSheet() => _sheet(
    (set) => VideoDenoisePanel(
      initialSettings: denoiseSettings,
      supported: engine?.supportsVideoDenoise == true,
      onApply: (value) {
        denoiseSettings = value;
        final current = engine;
        if (current != null) {
          unawaited(
            current.applyVideoDenoise(value).then((ok) {
              /* unsupported engines skip this effect silently */
            }),
          );
        }
        set(() {});
      },
      onSave: (value) {
        denoiseSettings = value;
        unawaited(value.save());
      },
    ),
  );

  void _smartSharpenSheet() => _sheet(
    (set) => SmartSharpenPanel(
      initialSettings: sharpenSettings,
      supported: engine?.supportsVideoSharpen == true,
      onApply: (value) {
        sharpenSettings = value;
        final current = engine;
        if (current != null) {
          unawaited(
            current.applyVideoSharpen(value).then((ok) {
              /* unsupported engines skip this effect silently */
            }),
          );
        }
        set(() {});
      },
      onSave: (value) {
        sharpenSettings = value;
        unawaited(value.save());
      },
    ),
  );

  void _videoColorSheet() => _sheet(
    (set) => VideoColorPanel(
      initialSettings: videoColorSettings,
      initialCompareOriginal: compareOriginal,
      supported: engine?.supportsVideoColor == true,
      onApply: (value) {
        videoColorSettings = value;
        if (colorOn != value.enabled) {
          colorOn = value.enabled;
          unawaited(AdvancedVideoPrefs.setColorOn(colorOn));
        }
        final current = engine;
        if (current != null) {
          unawaited(
            current.applyVideoColor(value).then((ok) {
              /* unsupported engines skip this effect silently */
            }),
          );
        }
        set(() {});
      },
      onSave: (value) {
        videoColorSettings = value;
        unawaited(VideoColorProfileStore.save(widget.video.uri, value));
        if (mounted) _showHud('Color profile saved for this video');
        set(() {});
      },
      onCompare: (original) {
        compareOriginal = original;
        final current = engine;
        if (current != null) {
          unawaited(
            current.setVideoEnhancementCompare(original).then((ok) {
              /* unsupported engines skip this effect silently */
            }),
          );
        }
        set(() {});
      },
      onReset: () {
        videoColorSettings = const VideoColorSettings();
        unawaited(VideoColorProfileStore.clear(widget.video.uri));
        unawaited(engine?.applyVideoColor(videoColorSettings));
        if (mounted) _showHud('This video color profile was reset');
      },
    ),
  );

  void _sleepSheet() => _sheet(
    (set) => Wrap(
      spacing: 8,
      children: [
        for (final m in const [0, 15, 30, 45, 60])
          ActionChip(
            label: Text(
              m == 0
                  ? UiStrings.of(context).timerOff
                  : '$m ${UiStrings.of(context).minShort}',
            ),
            onPressed: () {
              sleepTimer?.cancel();
              if (m > 0) {
                sleepTimer = Timer(Duration(minutes: m), () {
                  final current = engine;
                  if (current != null)
                    unawaited(
                      EngineGuard.run(
                        current.runtimeType.toString(),
                        'pause',
                        () => current.setPlaying(false),
                      ),
                    );
                  if (mounted) _showHud(UiStrings.of(context).sleepPaused);
                });
              }
              Navigator.pop(context);
            },
          ),
      ],
    ),
  );

  void _infoSheet() => _sheet((set) {
    final rows = <(String, String)>[
      ('Video codec', prof.videoMime.replaceFirst('video/', '')),
      ('Resolution', prof.width > 0 ? '${prof.width} x ${prof.height}' : '-'),
      (
        'Frame rate',
        prof.fps > 0
            ? '${prof.fps.toStringAsFixed(prof.fps % 1 == 0 ? 0 : 2)} FPS'
            : '-',
      ),
      (
        'Bitrate',
        prof.bitrate > 0
            ? '${(prof.bitrate / 1e6).toStringAsFixed(2)} Mbps'
            : '-',
      ),
      ('HDR', prof.hdr),
      (
        'Hardware decoder',
        prof.known ? (prof.hwDecoder ? 'Yes' : 'No (software)') : '-',
      ),
      (
        'Audio',
        '${prof.audioMime.replaceFirst('audio/', '')}  (${prof.audioTracks} track${prof.audioTracks == 1 ? '' : 's'})',
      ),
      ('Subtitle tracks inside', '${prof.subtitleTracks}'),
      ('Container', prof.container.toUpperCase()),
      ('Duration', fmtDur(Duration(milliseconds: prof.durationMs))),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Media Analyzer'),
        for (final r in rows)
          ListTile(dense: true, title: Text(r.$1), trailing: Text(r.$2)),
      ],
    );
  });

  /// Tells the user plainly that a feature is not available on this video's engine.
  void _tellUnsupported(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
      );
  }

  /// Audio track list + audio delay slider.
  void _audioSheet() {
    final first = engine;
    _audioTracksFuture = first != null && first.supportsAudioTracks
        ? first.audioTracks()
        : Future.value(const <AudioTrackInfo>[]);
    unawaited(
      _sheet((set) {
        final e = engine;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Audio',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            if (e != null && e.supportsAudioTracks)
              FutureBuilder<List<AudioTrackInfo>>(
                future: _audioTracksFuture,
                builder: (c, snap) {
                  final list = snap.data ?? const <AudioTrackInfo>[];
                  if (snap.connectionState != ConnectionState.done) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: LinearProgressIndicator(),
                    );
                  }
                  if (list.isEmpty)
                    return const ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text('This file has one audio track only'),
                    );
                  return Column(
                    children: [
                      for (final tr in list)
                        ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            tr.selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_off,
                          ),
                          title: Text(tr.label),
                          onTap: () async {
                            await e.selectAudioTrack(tr.id);
                            _audioTracksFuture = e.audioTracks();
                            set(() {});
                          },
                        ),
                    ],
                  );
                },
              ),
            if (e != null && e.supportsAudioDelay) ...[
              const SizedBox(height: 8),
              Text(
                'Audio delay: ${_audioDelay >= 0 ? '+' : ''}${_audioDelay.toStringAsFixed(2)} s',
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove),
                    onPressed: () {
                      _audioDelay =
                          ((_audioDelay - 0.05).clamp(-5.0, 5.0) * 100)
                              .round() /
                          100;
                      unawaited(e.setAudioDelay(_audioDelay));
                      set(() {});
                    },
                  ),
                  Expanded(
                    child: Slider(
                      min: -5,
                      max: 5,
                      divisions: 200,
                      value: _audioDelay.clamp(-5.0, 5.0),
                      label: '${_audioDelay.toStringAsFixed(2)} s',
                      onChanged: (v) =>
                          set(() => _audioDelay = (v * 100).round() / 100),
                      onChangeEnd: (v) => e.setAudioDelay(_audioDelay),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      _audioDelay =
                          ((_audioDelay + 0.05).clamp(-5.0, 5.0) * 100)
                              .round() /
                          100;
                      unawaited(e.setAudioDelay(_audioDelay));
                      set(() {});
                    },
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reset delay'),
                  onPressed: () {
                    _audioDelay = 0;
                    unawaited(e.setAudioDelay(0));
                    set(() {});
                  },
                ),
              ),
              const Text(
                'Plus = sound comes later. Minus = sound comes earlier.',
                style: TextStyle(fontSize: 12),
              ),
            ],
          ],
        );
      }),
    );
  }

  /// Reads the chapters once per engine (only engines that can, say so).
  Future<void> _loadChapters(PlayerEngine e) async {
    if (_chaptersTried || !e.supportsChapters) return;
    _chaptersTried = true;
    // The file needs a moment after "ready" before the engine knows its chapters.
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted || engine != e) return;
      final list = await e.chapters();
      if (list.isNotEmpty) {
        if (mounted && engine == e) setState(() => _fileChapters = list);
        return;
      }
    }
  }

  /// The viewer's own chapters for this video (saved on the phone).
  Future<void> _loadMyChapters() async {
    if (_myChaptersLoaded) return;
    _myChaptersLoaded = true;
    final list = await ChapterStore.load(widget.video.uri);
    if (mounted && list.isNotEmpty) setState(() => _myChapters = list);
  }

  void _setMyChapters(List<ChapterInfo> list) {
    setState(() => _myChapters = list);
    unawaited(ChapterStore.save(widget.video.uri, list));
  }

  /// Next chapter, or back to the start of this one (previous chapter if you are in its first 3 s).
  void _jumpChapter(int delta) {
    final e = engine;
    final list = _chapters;
    if (e == null || list.isEmpty) return;
    _touch();
    final pos = e.position;
    final i = chapterIndexAt(list, pos);
    final int target = delta > 0
        ? i + 1
        : ((i >= 0 && pos - list[i].start > const Duration(seconds: 3))
              ? i
              : i - 1);
    if (target >= list.length) return;
    if (target < 0) {
      unawaited(e.seek(Duration.zero));
      return;
    }
    unawaited(e.seek(list[target].start));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 1),
        content: Text('${target + 1}. ${list[target].title}'),
      ),
    );
  }

  Future<String?> _askChapterName(String initial) async {
    final ctl = TextEditingController(text: initial);
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Chapter name'),
        content: TextField(controller: ctl, autofocus: true, maxLength: 40),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, ctl.text.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    ctl.dispose();
    return text;
  }

  Future<void> _addMyChapter(StateSetter set) async {
    final e = engine;
    if (e == null) return;
    final at = e.position;
    final name = await _askChapterName('Chapter ${fmtDur(at)}');
    if (name == null || name.isEmpty || !mounted) return;
    final list = <ChapterInfo>[
      ..._myChapters,
      ChapterInfo(title: name, start: at),
    ]..sort((a, b) => a.start.compareTo(b.start));
    _setMyChapters(list);
    set(() {});
  }

  bool _isMine(ChapterInfo c) => _myChapters.any(
    (m) =>
        m.title == c.title && (m.start - c.start).inMilliseconds.abs() < 1000,
  );

  /// Chapter list with a picture for each chapter. You can add your own chapters (every engine),
  /// split a long movie into even parts, or long-press one of your chapters to delete it.
  void _chaptersSheet() {
    _touch();
    unawaited(
      _sheet((set) {
        final list = _chapters;
        final pos = engine?.position ?? Duration.zero;
        final dur = engine?.duration ?? Duration.zero;
        final current = chapterIndexAt(list, pos);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Chapters',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.add, size: 18),
                  label: const Text('Add chapter here'),
                  onPressed: () => _addMyChapter(set),
                ),
                if (list.isEmpty && dur >= const Duration(minutes: 4))
                  ActionChip(
                    avatar: const Icon(Icons.view_timeline_outlined, size: 18),
                    label: const Text('Split into 8 parts'),
                    onPressed: () {
                      _setMyChapters(autoChapters(dur));
                      set(() {});
                    },
                  ),
                if (_myChapters.isNotEmpty)
                  ActionChip(
                    avatar: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Clear my chapters'),
                    onPressed: () {
                      _setMyChapters(const <ChapterInfo>[]);
                      set(() {});
                    },
                  ),
              ],
            ),
            if (list.isEmpty)
              const Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'This movie has no chapters. Add your own, or split it into parts.',
                  style: TextStyle(fontSize: 12),
                ),
              ),
            for (var i = 0; i < list.length; i++)
              ListTile(
                dense: true,
                selected: i == current,
                leading: ChapterThumb(
                  uri: widget.video.uri,
                  ms: list[i].start.inMilliseconds,
                ),
                title: Text(
                  '${i + 1}. ${list[i].title}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  _isMine(list[i])
                      ? 'My chapter (long-press to delete)'
                      : 'From the file',
                ),
                trailing: Text(fmtDur(list[i].start)),
                onTap: () {
                  unawaited(engine?.seek(list[i].start));
                  Navigator.pop(context);
                  _touch();
                },
                onLongPress: _isMine(list[i])
                    ? () {
                        final c = list[i];
                        _setMyChapters(
                          _myChapters
                              .where(
                                (m) =>
                                    !(m.title == c.title &&
                                        (m.start - c.start).inMilliseconds
                                                .abs() <
                                            1000),
                              )
                              .toList(),
                        );
                        set(() {});
                      }
                    : null,
              ),
          ],
        );
      }),
    );
  }

  /// Screenshot. On the mpv/FFmpeg engine it is the exact picture the engine shows (PNG), and
  /// [withSubs] burns the subtitles in. On other engines the frame is taken from the file.
  Future<void> _screenshot({bool withSubs = false}) async {
    final e = engine;
    if (e == null) return;
    _touch();
    unawaited(HapticFeedback.mediumImpact());
    const ch = MethodChannel('zeb/media');
    final ms = e.position.inMilliseconds;
    String? saved;
    try {
      Uint8List? png;
      if (e.supportsEngineScreenshot)
        png = await e.screenshot(withSubtitles: withSubs);
      if (png != null && png.isNotEmpty) {
        saved = await ch.invokeMethod<String>('saveImage', {
          'bytes': png,
          'timeMs': ms,
          'name': widget.video.name,
        });
      }
      saved ??= await ch.invokeMethod<String>('saveFrame', {
        'uri': widget.video.uri,
        'timeMs': ms,
        'name': widget.video.name,
      });
    } on Object catch (_) {
      saved = null;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          saved != null && saved.isNotEmpty
              ? 'Screenshot saved: $saved${withSubs && e.supportsEngineScreenshot ? ' (with subtitles)' : ''}'
              : 'Could not save a screenshot of this video.',
        ),
      ),
    );
  }

  /// Burst: 5 pictures, one second apart, starting here. The video keeps playing.
  Future<void> _burstScreenshots() async {
    final e = engine;
    if (e == null) return;
    _touch();
    unawaited(HapticFeedback.mediumImpact());
    const ch = MethodChannel('zeb/media');
    final start = e.position.inMilliseconds;
    var ok = 0;
    for (var i = 0; i < 5; i++) {
      try {
        final r = await ch.invokeMethod<String>('saveFrame', {
          'uri': widget.video.uri,
          'timeMs': start + i * 1000,
          'name': widget.video.name,
        });
        if (r != null && r.isNotEmpty) ok++;
      } on Object catch (caught) {
        ignoredError('player_screen._burstScreenshots', caught);
      }
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok > 0
              ? 'Burst saved: $ok pictures in Pictures/ZEB Player'
              : 'Could not save screenshots of this video.',
        ),
      ),
    );
  }

  /// Step one frame back / forward (the video is paused while stepping).
  void _frameSheet() {
    final e0 = engine;
    if (e0 != null) {
      _touch();
      unawaited(e0.setPlaying(false));
    }
    unawaited(
      _sheet((set) {
        final e = engine;
        final fps = prof.fps > 0 ? prof.fps : 24.0;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Frame by frame',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton.filledTonal(
                  iconSize: 32,
                  icon: const Icon(Icons.skip_previous),
                  tooltip: 'Previous frame',
                  onPressed: e == null
                      ? null
                      : () async {
                          await e.stepFrame(forward: false, fps: fps);
                          set(() {});
                        },
                ),
                const SizedBox(width: 24),
                Text(fmtDur(e?.position ?? Duration.zero)),
                const SizedBox(width: 24),
                IconButton.filledTonal(
                  iconSize: 32,
                  icon: const Icon(Icons.skip_next),
                  tooltip: 'Next frame',
                  onPressed: e == null
                      ? null
                      : () async {
                          await e.stepFrame(forward: true, fps: fps);
                          set(() {});
                        },
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              e?.supportsExactFrameStep == true
                  ? 'Exact: moves one frame.'
                  : 'Approximate: moves about one frame (${(1000 / fps).toStringAsFixed(0)} ms).',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        );
      }),
    );
  }

  /// Jump to a typed time: "75", "1:15" or "1:02:03".
  Future<void> _jumpToTimeDialog() async {
    final ctl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Jump to time'),
        content: TextField(
          controller: ctl,
          autofocus: true,
          keyboardType: TextInputType.datetime,
          decoration: const InputDecoration(hintText: 'mm:ss  or  h:mm:ss'),
          onSubmitted: (v) => Navigator.pop(c, v),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, ctl.text),
            child: const Text('Go'),
          ),
        ],
      ),
    );
    final target = _parseTime(text ?? '');
    if (target == null) return;
    final e = engine;
    if (e == null) return;
    final end = e.duration;
    await e.seek(end > Duration.zero && target > end ? end : target);
  }

  static Duration? _parseTime(String raw) {
    final parts = raw.trim().split(':');
    if (raw.trim().isEmpty || parts.length > 3) return null;
    final n = <int>[];
    for (final x in parts) {
      final v = int.tryParse(x.trim());
      if (v == null || v < 0) return null;
      n.add(v);
    }
    var sec = 0;
    for (final v in n) {
      sec = sec * 60 + v;
    }
    return Duration(seconds: sec);
  }

  /// Keeps the Picture-in-Picture buttons in step with play / pause (also for auto-PiP).
  void _syncPip(bool playing) {
    if (_pipSentPlaying == playing) return;
    _pipSentPlaying = playing;
    unawaited(() async {
      try {
        await _sys.invokeMethod('pipConfig', {
          'layout': _pipLayout,
          'playing': playing,
          'step': _seekStep,
          'hasPrev': _hasPrevious,
          'hasNext': _hasNext,
        });
      } on Object catch (caught) {
        ignoredError('player_screen._syncPip', caught);
      }
    }());
  }

  Future<void> _pip() async {
    try {
      await _sys.invokeMethod('pip', {
        'w': prof.displayAspect >= 1 ? 16 : 9,
        'h': prof.displayAspect >= 1 ? 9 : 16,
        'layout': _pipLayout,
        'playing': engine?.playing ?? true,
        'step': _seekStep,
        'hasPrev': _hasPrevious,
        'hasNext': _hasNext,
      });
    } on Object catch (caught) {
      ignoredError('player_screen._pip', caught);
    }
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
      w = box.width;
      h = w / ar;
    } else {
      h = box.height;
      w = h * ar;
    }
    return Rect.fromCenter(
      center: Offset(box.width / 2, box.height / 2),
      width: w * zoom,
      height: h * zoom,
    );
  }

  /// Mood-Sync Edge Glow (Android 10+ only; below that nothing is built or sampled).
  Widget _glowLayer(Size size, bool isPip) {
    final smart = SmartSettings.instance;
    final e = engine;
    if (!smart.glowOn || sdk < 29 || isPip || e == null || !e.ready)
      return const SizedBox.shrink();
    if (smart.glowOffInBatterySaver && _powerSave)
      return const SizedBox.shrink();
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
    final ar = mode == AspectMode.r16x9
        ? 16 / 9
        : (mode == AspectMode.reel ? prof.displayAspect : prof.displayAspect);
    final fit = (mode == AspectMode.fill || mode == AspectMode.reel)
        ? BoxFit.cover
        : BoxFit.contain;
    return ClipRect(
      child: FittedBox(
        fit: fit,
        child: SizedBox(width: ar * 1000, height: 1000, child: e.view),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final e = engine;
    final pos = seekPreview ?? e?.position ?? Duration.zero;
    final dur = e?.duration ?? Duration.zero;
    final max = dur.inMilliseconds.toDouble();
    final isPip = MediaQuery.of(context).size.height < 260;

    return Theme(
      data: ThemeData.dark(),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (_) => _smartTouched(),
          child: LayoutBuilder(
            builder: (context, c) {
              final size = Size(c.maxWidth, c.maxHeight);
              return Stack(
                fit: StackFit.expand,
                children: [
                  // Mood-Sync Edge Glow sits behind the picture and shows in the empty space around it.
                  _glowLayer(size, isPip),
                  if (e != null && e.ready)
                    Transform.translate(
                      offset: _pan,
                      child: Transform.scale(scale: zoom, child: _video(size)),
                    ),
                  // Eye Comfort shade: one flat colour layer over the picture, under the controls.
                  if (e != null && e.ready && !isPip)
                    Positioned.fill(
                      child: EyeComfortOverlay(comfort: _comfort),
                    ),
                  // Offscreen but alive: lets the engine create its surface while loading.
                  if (e != null && !e.ready)
                    Opacity(
                      opacity: 0,
                      child: SizedBox(width: 2, height: 2, child: e.view),
                    ),
                  if (e == null || !e.ready)
                    Center(
                      child: failedAll
                          ? Text(UiStrings.of(context).cannotPlay)
                          : const CircularProgressIndicator(),
                    ),
                  // Gesture layer
                  if (!locked)
                    Positioned.fill(
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        onTap: () {
                          _touch();
                          setState(() => controls = !controls);
                        },
                        onDoubleTapDown: (d) => _tapAt = d.localPosition,
                        onDoubleTap: () => _onDoubleTap(size.width),
                        onScaleStart: (d) => _onScaleStart(d, size.width),
                        onScaleUpdate: (d) => _onScaleUpdate(d, size),
                        onScaleEnd: _onScaleEnd,
                      ),
                    ),
                  if (hud != null || seekPreview != null)
                    Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          seekPreview != null
                              ? '${fmtDur(seekPreview!)}  (${seekPreview! >= (e?.position ?? Duration.zero) ? '+' : '-'}${fmtDur((seekPreview! - (e?.position ?? Duration.zero)).abs())})'
                              : hud!,
                          style: const TextStyle(fontSize: 20),
                        ),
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
                                  onTap: _kidsLock ? null : _unlock,
                                  onLongPress: _kidsLock ? _unlock : null,
                                  radius: 40,
                                  child: const Padding(
                                    padding: EdgeInsets.all(18),
                                    child: Icon(
                                      Icons.lock,
                                      size: 34,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!isPip)
                    Positioned.fill(
                      child: ZebFade(
                        visible: controls && !locked,
                        child: controls && !locked
                            ? Stack(
                                fit: StackFit.expand,
                                children: _controls(pos, dur, max),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),

                  // Sleep-Smart: "Are you awake?" countdown (always on top).
                  if (_sleep != null &&
                      (_sleep!.phase == SleepPhase.warning ||
                          _sleep!.phase == SleepPhase.fading))
                    SleepWarningOverlay(
                      secondsLeft: _sleep!.secondsLeft,
                      onAwake: _smartTouched,
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> _controls(Duration pos, Duration dur, double max) {
    final e = engine;
    return [
      Positioned(
        left: 0,
        right: 0,
        top: 0,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black87, Colors.transparent],
            ),
          ),
          padding: const EdgeInsets.only(
            top: 28,
            left: 4,
            right: 4,
            bottom: 12,
          ),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.pop(context),
              ),
              Expanded(
                child: Text(
                  widget.video.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Cast to TV (Chromecast / Google TV / Android TV with Chromecast built in).
              CastButton(
                video: widget.video,
                profile: prof,
                position: () => engine?.position ?? Duration.zero,
                // Keep the player bar on screen while the Cast sheet is open.
                onSheetOpened: () {
                  menuOpen = true;
                  _touch();
                },
                onSheetClosed: () {
                  menuOpen = false;
                  _touch();
                },
                onCastStarted: () {
                  unawaited(engine?.setPlaying(false));
                },
                onCastEnded: (at) {
                  final e = engine;
                  if (e != null && at > Duration.zero) {
                    unawaited(e.seek(at));
                  }
                },
              ),
              GestureDetector(
                onLongPress: _aspectSheet,
                child: IconButton(
                  icon: Icon(
                    mode == AspectMode.fit
                        ? Icons.fullscreen
                        : Icons.fullscreen_exit,
                  ),
                  onPressed: _toggleEnlarge,
                ),
              ),
              PopupMenuButton<String>(
                // Keep the controls mounted while the menu is open, or the choice is lost.
                onOpened: () {
                  menuOpen = true;
                  _touch();
                },
                onCanceled: () {
                  menuOpen = false;
                  _touch();
                },
                onSelected: (v) {
                  menuOpen = false;
                  _touch();
                  switch (v) {
                    case 'speed':
                      _speedSheet();
                    case 'decode':
                      _decodeSheet();
                    case 'share':
                      _shareVideo();
                    case 'sleep':
                      _sleepSheet();
                    case 'advanced':
                      _advancedSheet();
                    case 'ab':
                      setState(() {
                        final p = engine?.position;
                        if (a == null) {
                          a = p;
                        } else if (b == null) {
                          b = p;
                        } else {
                          a = null;
                          b = null;
                        }
                      });
                    case 'lock':
                      _lock();
                    case 'info':
                      _infoSheet();
                    case 'jump':
                      unawaited(_jumpToTimeDialog());
                    case 'audio':
                      if (engine?.supportsAudioTracks == true ||
                          engine?.supportsAudioDelay == true) {
                        _audioSheet();
                      } else {
                        _tellUnsupported(
                          'Audio track and audio delay are not supported on this video.',
                        );
                      }
                    case 'frame':
                      _frameSheet();
                    case 'chapters':
                      _chaptersSheet();
                    case 'nextChapter':
                      _jumpChapter(1);
                    case 'prevChapter':
                      _jumpChapter(-1);
                    case 'screenshot':
                      unawaited(_screenshot());
                    case 'screenshot_subs':
                      unawaited(_screenshot(withSubs: true));
                    case 'burst':
                      unawaited(_burstScreenshots());
                    case 'remaining':
                      setState(() => _showRemaining = !_showRemaining);
                    case 'pip':
                      unawaited(_pip());
                    case 'bookmark':
                      unawaited(_addBookmark());
                    case 'favorite':
                      unawaited(_toggleVideoFavorite());
                    case 'playlist':
                      unawaited(_addToPlaylist());
                    case 'next':
                      _moveInQueue(1);
                    case 'previous':
                      _moveInQueue(-1);
                  }
                },
                itemBuilder: (_) {
                  final t = UiStrings.of(context);
                  return [
                    PopupMenuItem(value: 'speed', child: Text(t.speed)),
                    PopupMenuItem(
                      value: 'decode',
                      child: Text(
                        DecodeText.title(
                          Localizations.localeOf(context).languageCode,
                        ),
                      ),
                    ),
                    if (ShareVideo.canShare(widget.video))
                      PopupMenuItem(
                        value: 'share',
                        child: Text(ShareVideo.menuLabel(context)),
                      ),
                    PopupMenuItem(value: 'sleep', child: Text(t.sleepTimer)),
                    PopupMenuItem(value: 'lock', child: Text(t.childLock)),
                    PopupMenuItem(
                      value: 'ab',
                      child: Text(
                        a == null
                            ? 'A-B Repeat: set A'
                            : (b == null
                                  ? 'A-B Repeat: set B'
                                  : 'A-B Repeat: clear'),
                      ),
                    ),
                    const PopupMenuItem(
                      value: 'jump',
                      child: Text('Jump to time'),
                    ),
                    const PopupMenuItem(
                      value: 'frame',
                      child: Text('Frame by frame'),
                    ),
                    const PopupMenuItem(
                      value: 'screenshot',
                      child: Text('Screenshot'),
                    ),
                    if (engine?.supportsEngineScreenshot == true)
                      const PopupMenuItem(
                        value: 'screenshot_subs',
                        child: Text('Screenshot with subtitles'),
                      ),
                    const PopupMenuItem(
                      value: 'burst',
                      child: Text('Burst: 5 screenshots'),
                    ),
                    PopupMenuItem(
                      value: 'chapters',
                      child: Text(
                        _chapters.isEmpty
                            ? 'Chapters'
                            : 'Chapters (${_chapters.length})',
                      ),
                    ),
                    if (_chapters.isNotEmpty)
                      const PopupMenuItem(
                        value: 'nextChapter',
                        child: Text('Next chapter'),
                      ),
                    if (_chapters.isNotEmpty)
                      const PopupMenuItem(
                        value: 'prevChapter',
                        child: Text('Previous chapter'),
                      ),
                    const PopupMenuItem(
                      value: 'audio',
                      child: Text('Audio track & delay'),
                    ),
                    PopupMenuItem(
                      value: 'remaining',
                      child: Text(
                        _showRemaining
                            ? 'Show total time'
                            : 'Show remaining time',
                      ),
                    ),
                    if (advAllowed)
                      const PopupMenuItem(
                        value: 'advanced',
                        child: Text('Advanced Video'),
                      ),
                    const PopupMenuItem(
                      value: 'info',
                      child: Text('Video info'),
                    ),
                    const PopupMenuDivider(),
                    PopupMenuItem(
                      value: 'bookmark',
                      child: Text(PlayerText.of(context, 'addBookmark')),
                    ),
                    PopupMenuItem(
                      value: 'favorite',
                      child: Text(PlayerText.of(context, 'toggleFav')),
                    ),
                    PopupMenuItem(
                      value: 'playlist',
                      child: Text(PlayerText.of(context, 'addPlaylist')),
                    ),
                    if (_hasPrevious)
                      PopupMenuItem(
                        value: 'previous',
                        child: Text(PlayerText.of(context, 'prevVideo')),
                      ),
                    if (_hasNext)
                      PopupMenuItem(
                        value: 'next',
                        child: Text(PlayerText.of(context, 'nextVideo')),
                      ),
                    if (sdk >= 26)
                      PopupMenuItem(value: 'pip', child: Text(t.pip)),
                  ];
                },
              ),
            ],
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        bottom: 0,
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Colors.black87, Colors.transparent],
            ),
          ),
          padding: const EdgeInsets.only(
            bottom: 10,
            left: 8,
            right: 8,
            top: 12,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(fmtDur(pos)),
                  Expanded(
                    child: SeekPreviewSlider(
                      uri: widget.video.uri,
                      max: max > 0 ? max : 1,
                      value: pos.inMilliseconds.toDouble().clamp(
                        0,
                        max > 0 ? max : 1,
                      ),
                      chapters: _chapters,
                      onChanged: max > 0
                          ? (v) {
                              _touch();
                              unawaited(
                                e?.seek(Duration(milliseconds: v.round())),
                              );
                            }
                          : null,
                    ),
                  ),
                  Text(
                    _showRemaining && dur > pos
                        ? '-${fmtDur(dur - pos)}'
                        : fmtDur(dur),
                  ),
                ],
              ),
              // FittedBox: on a narrow screen the row shrinks a little instead of overflowing.
              LayoutBuilder(
                builder: (context, box) => FittedBox(
                  fit: BoxFit.scaleDown,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: box.maxWidth),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.lock_outline),
                          onPressed: _lock,
                        ),
                        GestureDetector(
                          onLongPress: e == null
                              ? null
                              : () => _screenshot(withSubs: true),
                          child: IconButton(
                            icon: const Icon(Icons.photo_camera_outlined),
                            tooltip: 'Screenshot (hold: with subtitles)',
                            onPressed: e == null ? null : () => _screenshot(),
                          ),
                        ),
                        if (_hasPrevious)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 30,
                              minHeight: 40,
                            ),
                            icon: const Icon(Icons.skip_previous),
                            onPressed: () => _moveInQueue(-1),
                          ),
                        IconButton(
                          icon: const Icon(Icons.replay_10),
                          onPressed: () => _seekRel(-10),
                        ),
                        IconButton(
                          iconSize: 40,
                          icon: Icon(
                            e?.playing == true
                                ? Icons.pause_circle
                                : Icons.play_circle,
                          ),
                          onPressed: e == null
                              ? null
                              : () {
                                  _touch();
                                  // While casting, the big button controls the TV, not the (paused) phone player.
                                  if (CastController.instance.connected) {
                                    unawaited(
                                      CastController.instance.togglePlay(),
                                    );
                                    return;
                                  }
                                  unawaited(
                                    EngineGuard.run(
                                      e.runtimeType.toString(),
                                      'button-toggle',
                                      () => e.setPlaying(!e.playing),
                                    ),
                                  );
                                },
                        ),
                        IconButton(
                          icon: const Icon(Icons.forward_10),
                          onPressed: () => _seekRel(10),
                        ),
                        TextButton(
                          onPressed: _speedSheet,
                          style: TextButton.styleFrom(
                            minimumSize: const Size(36, 40),
                            padding: EdgeInsets.zero,
                          ),
                          child: Text('${speed}x'),
                        ),
                        if (_hasNext)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 30,
                              minHeight: 40,
                            ),
                            icon: const Icon(Icons.skip_next),
                            onPressed: () => _moveInQueue(1),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (a != null)
                Text(
                  'A ${fmtDur(a!)}${b != null ? '  B ${fmtDur(b!)}' : ''}',
                  style: const TextStyle(fontSize: 12),
                ),
            ],
          ),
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
