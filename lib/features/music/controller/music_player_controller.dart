// =============================================================================
// ZEB Music Module — MusicPlayerController
// Single owner of audio playback, engine routing & silent fallback, crossfade,
// gapless preload, ReplayGain, per-device EQ, speed, sleep timer, A-B repeat,
// headset gestures, PlaybackService media session sync, and crash-safe saves.
// =============================================================================

import 'package:flutter/services.dart' show MethodChannel;
import 'package:zeb_player/engines/audio_fx.dart';
import 'package:zeb_player/engines/auto_loud.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:zeb_player/engines/player_engine.dart';
import 'package:zeb_player/engines/zeb_engine.dart';
import 'package:zeb_player/core/music_host.dart';
import 'package:zeb_player/data/services/music_cast_adapter.dart';
import 'package:zeb_player/data/services/music_channel.dart';
import 'package:zeb_player/data/services/music_network_gateway.dart';
import 'package:zeb_player/data/services/music_persistence_store.dart';
import '../domain/engine/music_engine_router.dart';
import '../domain/models/music_models.dart';
import '../domain/services/artwork_cache.dart';
import '../domain/services/queue_manager.dart';
import '../domain/services/replay_gain_math.dart';
import '../domain/services/sleep_timer_controller.dart';
import 'music_library_controller.dart';
import '../../../core/stability/ignored_error.dart';

class MusicPlayerController extends ChangeNotifier {
  final MusicLibraryController library;
  final MusicCastAdapter castAdapter = MusicCastAdapter();
  final ArtworkThumbnailCache artworkCache = ArtworkThumbnailCache();
  final SleepTimerController sleepTimer = SleepTimerController();

  MultiQueueManager _queueManager = MultiQueueManager();
  PlayerEngine? _engine;
  PlayerEngine? _fadeOutEngine;
  EngineKind? _activeEngineKind;
  MusicEngineDecision? _lastDecision;

  SongItem? _currentSong;
  bool _playing = false;
  bool _isCrossfading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration _listenAccumulated = Duration.zero;
  DateTime _lastTickAt = DateTime.now();
  DateTime _lastPersistAt = DateTime.now();

  double _globalSpeed = 1.0;
  SpeedModeAdvanced _speedMode = SpeedModeAdvanced.global;
  final Map<String, double> _perTrackSpeed = <String, double>{};
  bool _advancedRepeatUi = false;
  bool _advancedSpeedUi = false;
  bool _speechPodcastMode = false;
  DecodePref _decodePref = DecodePref.auto;

  CrossfadeConfig _crossfade = const CrossfadeConfig();
  // Off by default: any gain forces the slower libmpv path. Selectable in the Equalizer screen.
  ReplayGainMode _replayGainMode = ReplayGainMode.off;
  double _replayGainPreampDb = 0.0;
  bool _replayGainPreventClipping = true;

  AudioRouteInfo _audioRoute = AudioRouteInfo.speaker();
  final Map<String, DeviceEqProfile> _eqProfiles = <String, DeviceEqProfile>{};
  bool _platformAudioEffectsSupported = false;

  AbLoopState _abLoop = const AbLoopState();
  List<double> _currentWaveformPeaks = const <double>[];
  String? _statusNotice;

  Timer? _tickTimer;
  StreamSubscription<Map<String, dynamic>>? _nativeEventSub;

  // Headset button configuration
  String singleTapAction = 'toggle';
  String doubleTapAction = 'next';
  String tripleTapAction = 'previous';
  bool autoResumeOnHeadsetConnect =
      true; // only resumes what the app itself paused
  bool pauseOnHeadsetDisconnect = true;
  bool _pausedByHeadsetRoute = false;

  // ZEB HyperCore C/C++ Engine & Adaptive Hardware Tier
  HardwareTierProfile _hardwareTier = HardwareTierProfile.balancedDefault();
  HyperCoreConfig _hyperConfig = const HyperCoreConfig();
  HyperBenchmarkResult? _lastHyperBenchmark;
  bool _runningBenchmark = false;

  // Notification & widget customization
  bool compactNotification = false;
  int widgetBgColor = 0xFF0F172A;
  int widgetAlpha = 235;

  // Pro / World-First DSP & DJ State
  bool _abBypass = false;
  PlayerEngine? _deckBEngine;
  SongItem? _deckBSong;
  double _deckCrossfader = 0.0; // 0.0 = Deck A, 1.0 = Deck B
  IntroOutroRule _introOutroRule = const IntroOutroRule();
  final Map<String, AudioDnaProfile> _dnaCache = <String, AudioDnaProfile>{};
  SpectrumCheckResult? _currentSpectrumCheck;
  bool _analyzingDna = false;

  MusicPlayerController({required this.library});

  MultiQueueManager get queueManager => _queueManager;
  NamedQueue get activeQueue => _queueManager.activeQueue;
  SongItem? get currentSong => _currentSong;
  bool get isPlaying => _playing;
  Duration get position => _position;
  Duration get duration => _duration;
  EngineKind? get activeEngineKind => _activeEngineKind;
  MusicEngineDecision? get lastEngineDecision => _lastDecision;
  double get currentSpeed =>
      _speedMode == SpeedModeAdvanced.perTrack && _currentSong != null
      ? (_perTrackSpeed[_currentSong!.mediaKey] ?? _globalSpeed)
      : _globalSpeed;
  SpeedModeAdvanced get speedMode => _speedMode;
  bool get advancedRepeatUi => _advancedRepeatUi;
  bool get advancedSpeedUi => _advancedSpeedUi;
  bool get speechPodcastMode => _speechPodcastMode;
  DecodePref get decodePref => _decodePref;
  CrossfadeConfig get crossfade => _crossfade;
  ReplayGainMode get replayGainMode => _replayGainMode;
  double get replayGainPreampDb => _replayGainPreampDb;
  bool get replayGainPreventClipping => _replayGainPreventClipping;
  AudioRouteInfo get audioRoute => _audioRoute;
  AbLoopState get abLoop => _abLoop;
  List<double> get waveformPeaks => _currentWaveformPeaks;
  String? get statusNotice => _statusNotice;
  bool get abBypass => _abBypass;
  SongItem? get deckBSong => _deckBSong;
  double get deckCrossfader => _deckCrossfader;
  bool get isDeckBPlaying => _deckBEngine?.playing ?? false;
  IntroOutroRule get introOutroRule => _introOutroRule;
  Map<String, AudioDnaProfile> get dnaCache =>
      Map<String, AudioDnaProfile>.unmodifiable(_dnaCache);
  AudioDnaProfile? get currentSongDna =>
      _currentSong == null ? null : _dnaCache[_currentSong!.mediaKey];
  SpectrumCheckResult? get currentSpectrumCheck => _currentSpectrumCheck;
  bool get isAnalyzingDna => _analyzingDna;
  HardwareTierProfile get hardwareTier => _hardwareTier;
  HyperCoreConfig get hyperConfig => _hyperConfig;
  HyperBenchmarkResult? get lastHyperBenchmark => _lastHyperBenchmark;
  bool get isRunningBenchmark => _runningBenchmark;

  DateTime _lastVolumeGuide = DateTime.fromMillisecondsSinceEpoch(0);
  bool _volumeGuidePending = false;

  /// True once when the phone volume has just gone very high (the UI then shows a gentle guide).
  bool takeVolumeGuide() {
    final bool p = _volumeGuidePending;
    _volumeGuidePending = false;
    return p;
  }

  /// Flat until the user chooses something: a song then starts at once on Android's own decoder.
  /// (The "ZEB Boombox" sound is a preset in the Equalizer screen.)
  DeviceEqProfile get activeEqProfile {
    return _eqProfiles[_audioRoute.deviceKey] ??
        DeviceEqProfile(
          deviceKey: _audioRoute.deviceKey,
          deviceLabel: _audioRoute.deviceLabel,
          routeType: _audioRoute.routeType,
        );
  }

  Future<void> init() async {
    _queueManager = await MusicPersistenceStore.loadQueues();
    final Map<String, DeviceEqProfile> loadedEq =
        await MusicPersistenceStore.loadEqProfiles();
    _eqProfiles
      ..clear()
      ..addAll(loadedEq);

    final Map<String, dynamic> settings =
        await MusicPersistenceStore.loadSettings();
    _globalSpeed = (settings['globalSpeed'] as num?)?.toDouble() ?? 1.0;
    _advancedRepeatUi = (settings['advancedRepeatUi'] as bool?) ?? false;
    _advancedSpeedUi = (settings['advancedSpeedUi'] as bool?) ?? false;
    _speechPodcastMode = (settings['speechPodcastMode'] as bool?) ?? false;
    _replayGainPreampDb = (settings['rgPreamp'] as num?)?.toDouble() ?? 0.0;
    _replayGainPreventClipping = (settings['rgNoClip'] as bool?) ?? true;
    compactNotification = (settings['compactNotification'] as bool?) ?? false;
    pauseOnHeadsetDisconnect =
        (settings['pauseOnHeadsetDisconnect'] as bool?) ?? true;
    autoResumeOnHeadsetConnect =
        (settings['autoResumeOnHeadsetConnect'] as bool?) ?? true;
    widgetBgColor = (settings['widgetBgColor'] as num?)?.toInt() ?? 0xFF0F172A;
    widgetAlpha = (settings['widgetAlpha'] as num?)?.toInt() ?? 235;
    if (settings['crossfade'] is Map) {
      _crossfade = CrossfadeConfig.fromJson(
        Map<String, dynamic>.from(settings['crossfade'] as Map),
      );
    }
    _introOutroRule = IntroOutroRule(
      skipIntroSeconds: (settings['skipIntroSeconds'] as num?)?.toInt() ?? 0,
      skipOutroSeconds: (settings['skipOutroSeconds'] as num?)?.toInt() ?? 0,
    );

    if (settings['hyperCore'] is Map) {
      _hyperConfig = HyperCoreConfig.fromJson(
        Map<String, dynamic>.from(settings['hyperCore'] as Map),
      );
    }

    _hardwareTier = await MusicChannel.getHardwareTierProfile();
    if (_hyperConfig.adaptiveZeroJankUi) {
      artworkCache.reconfigure(
        maxEntries: _hardwareTier.artMaxEntries,
        maxBytes: _hardwareTier.artCacheMb * 1024 * 1024,
      );
    }
    unawaited(
      MusicChannel.configureHyperCore(
        sampleRateHz: _hardwareTier.nativeSampleRateHz,
        config: _hyperConfig,
      ),
    );

    _audioRoute = await MusicChannel.getAudioOutputRoute();
    _platformAudioEffectsSupported =
        await MusicChannel.checkPlatformAudioEffectSupport();

    _nativeEventSub = MusicChannel.events().listen(_handleNativeEvent);

    // Restore last queue position without auto-blasting audio
    final String? savedKey = _queueManager.activeQueue.currentMediaKey;
    if (savedKey != null && library.songMap.containsKey(savedKey)) {
      _currentSong = library.songMap[savedKey];
      _position = Duration(milliseconds: _queueManager.activeQueue.positionMs);
      _duration = Duration(milliseconds: _currentSong!.durationMs);
    }

    _tickTimer = Timer.periodic(
      const Duration(milliseconds: 250),
      (_) => _onTick(),
    );
    notifyListeners();
  }

  Future<void> playQueueFromSongs({
    required String queueId,
    required String queueName,
    required List<SongItem> songs,
    int startIndex = 0,
    String sourceKind = 'custom',
    String sourceRef = '',
  }) async {
    if (songs.isEmpty) return;
    _queueManager.createOrReplaceQueue(
      id: queueId,
      name: queueName,
      sourceKind: sourceKind,
      sourceRef: sourceRef,
      mediaKeys: songs.map((SongItem s) => s.mediaKey).toList(),
      startIndex: startIndex,
      makeActive: true,
    );
    await _persistQueuesNow();
    final String? key = _queueManager.activeQueue.currentMediaKey;
    // If the library has not caught up yet, still play the song that was tapped (before, the tap did nothing).
    final SongItem? target =
        (key != null ? library.songMap[key] : null) ??
        ((startIndex >= 0 && startIndex < songs.length)
            ? songs[startIndex]
            : null);
    if (target != null) {
      await playSong(target, resetPosition: true);
    }
  }

  Future<void> switchQueueAndResume(String queueId) async {
    await _persistCurrentPosition();
    if (!_queueManager.switchActiveQueue(queueId)) return;
    final NamedQueue q = _queueManager.activeQueue;
    final String? key = q.currentMediaKey;
    if (key != null && library.songMap.containsKey(key)) {
      await playSong(
        library.songMap[key]!,
        startPosition: Duration(milliseconds: q.positionMs),
      );
    } else {
      notifyListeners();
    }
  }

  // Only the newest "play this" request may finish: quick taps must never leave two players on.
  int _openGeneration = 0;
  bool _opening = false;
  // Engines already found silent for the current song, and whether sound has really started.
  final Set<EngineKind> _silentEngines = <EngineKind>{};
  bool _soundStarted = false;

  Future<void> playSong(
    SongItem song, {
    bool resetPosition = false,
    Duration? startPosition,
    bool isNetworkStream = false,
  }) async {
    _silentEngines.clear();
    await _startSong(
      song,
      resetPosition: resetPosition,
      startPosition: startPosition,
      isNetworkStream: isNetworkStream,
    );
  }

  Future<void> _startSong(
    SongItem song, {
    bool resetPosition = false,
    Duration? startPosition,
    bool isNetworkStream = false,
  }) async {
    final int generation = ++_openGeneration;
    _opening = true;
    try {
      await _openSong(
        generation,
        song,
        resetPosition: resetPosition,
        startPosition: startPosition,
        isNetworkStream: isNetworkStream,
      );
    } finally {
      if (generation == _openGeneration) _opening = false;
    }
  }

  Future<void> _openSong(
    int generation,
    SongItem song, {
    required bool resetPosition,
    required Duration? startPosition,
    required bool isNetworkStream,
  }) async {
    _statusNotice = null;
    if (_currentSong != null && _currentSong!.mediaKey != song.mediaKey) {
      final bool wasSkipped =
          _listenAccumulated.inSeconds < 20 &&
          _duration.inSeconds > 30 &&
          _position < _duration - const Duration(seconds: 15);
      // Not awaited: saving the play history must never delay the next song.
      unawaited(
        library.recordPlayEvent(
          mediaKey: _currentSong!.mediaKey,
          listenedMs: _listenAccumulated.inMilliseconds,
          completed: !wasSkipped,
          skipped: wasSkipped,
          lastPositionMs: _position.inMilliseconds,
        ),
      );
    }

    _listenAccumulated = Duration.zero;
    _abLoop = const AbLoopState();
    _currentSpectrumCheck = null;

    Duration resumeTarget =
        startPosition ??
        (resetPosition
            ? Duration.zero
            : (song.durationMs > 10 * 60 * 1000 && song.lastPositionMs > 5000)
            ? Duration(milliseconds: song.lastPositionMs)
            : Duration.zero);
    if (resumeTarget == Duration.zero &&
        _introOutroRule.skipIntroSeconds > 0 &&
        song.durationMs > (_introOutroRule.skipIntroSeconds + 15) * 1000) {
      resumeTarget = Duration(seconds: _introOutroRule.skipIntroSeconds);
    }

    final PowerSnapshot power = await MusicPower.refresh();
    _powerRestFx = power.isHot || power.isVeryLowBattery;
    final AudioFx fx = _buildAudioFxForSong(song);
    final Set<EngineKind> available = await PlayerEngine.available();

    final MusicEngineDecision decision = MusicEngineRouter.plan(
      song: song,
      fx: fx,
      availableEngines: available,
      power: power,
      decodePref: _decodePref,
      isNetworkStream: isNetworkStream,
      crossfadeRequested: _crossfade.enabled,
      // The Android effect session is not wired to the players yet, so that route would play
      // WITHOUT the chosen EQ. Effects therefore use libmpv, with plain engines as fallback.
      platformAudioEffectSupported: false,
      // Memory first, then the saved memory of earlier app runs (so a song that needed a
      // special engine starts on it straight away, even after the app was closed).
      rememberedGood:
          ZebEngine.lastGoodFor(song.uri) ??
          await ZebEngine.savedGoodFor(song.uri),
      knownBad: ZebEngine.badFor(song.uri),
    );

    _lastDecision = decision;
    if (decision.crossfadeDegradedToGapless &&
        decision.degradationNotice != null) {
      _statusNotice = decision.degradationNotice;
    }

    await _disposeEngine(_fadeOutEngine);
    _fadeOutEngine = null;
    // The old song stops at once, while the new one opens.
    try {
      await _engine?.setPlaying(false);
    } on Object catch (caught) {
      ignoredError('music_player_controller.pauseOld', caught);
    }

    // libVLC only starts when its video view is on screen, which music never shows.
    final List<EngineKind> order =
        (await _loudOrder(decision.order, fx, isNetworkStream))
            .where(
              (EngineKind k) =>
                  k != EngineKind.libvlc && !_silentEngines.contains(k),
            )
            .toList();
    if (generation != _openGeneration) return;

    final PlayerEngine? started = await _openWithFallback(
      generation,
      song,
      fx,
      order,
      resumeTarget,
    );
    if (generation != _openGeneration) {
      await _disposeEngine(started);
      return;
    }
    if (started == null) {
      await _disposeEngine(_engine);
      _engine = null;
      _currentSong = song;
      _playing = false;
      _statusNotice = _cannotPlayText(song);
      notifyListeners();
      return;
    }

    await _disposeEngine(_engine);
    _engine = started;
    _currentSong = song;
    _position = resumeTarget;
    _duration = started.duration.inMilliseconds > 0
        ? started.duration
        : Duration(milliseconds: song.durationMs);
    _playing = true;
    _soundStarted = false;
    _silenceSongKey = null;
    if (fx.active &&
        _activeEngineKind != EngineKind.ffmpeg &&
        _activeEngineKind != EngineKind.mpv) {
      _statusNotice = 'Playing without Equalizer effects on this phone.';
    }
    // The sound is already running: show it at once, then do the slower bookkeeping.
    notifyListeners();

    await _engine!.setSpeed(currentSpeed);
    await _syncPlaybackNotification();
    await _persistQueuesNow();
    unawaited(_loadWaveform(song));
    unawaited(_autoAnalyzeInBackground(song));

    if (castAdapter.isConnected) {
      await castAdapter.castSongOnActive(song: song, position: resumeTarget);
    }

    notifyListeners();
  }

  // ---------- Auto Loud (clean extra loudness, behind a peak limiter) ----------
  static const MethodChannel _sysChannel = MethodChannel('zeb/system');
  PlayerEngine? _loudEngine;
  int _loudBoost = 100;
  bool _loudBusy = false;
  DateTime _loudAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// ZEB's own Media3+FFmpeg engine (same hardware decoder as Media3) can lift the sound cleanly, so it is
  /// tried just BEFORE plain Media3. Not while Crossfade is on (the native engine plays one song at a time),
  /// not for streams, and not when Audio Studio effects need the libmpv filter engines.
  Future<List<EngineKind>> _loudOrder(
    List<EngineKind> order,
    AudioFx fx,
    bool network,
  ) async {
    try {
      if (fx.active || network || _crossfade.enabled || !await AutoLoud.isOn())
        return order;
      final int zi = order.indexOf(EngineKind.zebff),
          mi = order.indexOf(EngineKind.media3);
      if (zi < 0 || mi < 0 || zi < mi) return order;
      final List<EngineKind> out = order
          .where((EngineKind k) => k != EngineKind.zebff)
          .toList();
      out.insert(out.indexOf(EngineKind.media3), EngineKind.zebff);
      return out;
    } on Object catch (_) {
      return order;
    }
  }

  /// Follows the phone volume (about twice a second) and sets the extra gain on the playing engine.
  Future<void> _autoLoudTick(DateTime now) async {
    if (_loudBusy || now.difference(_loudAt).inMilliseconds < 700) return;
    final PlayerEngine? e = _engine;
    if (e == null ||
        !e.ready ||
        _currentSong == null ||
        (!e.supportsAudioFx && !e.supportsNativeGain))
      return;
    _loudBusy = true;
    _loudAt = now;
    try {
      if (!await AutoLoud.isOn()) {
        if (_loudBoost > 100) {
          _loudBoost = 100;
          if (e.supportsAudioFx) {
            await e.applyAudio(_buildAudioFxForSong(_currentSong!));
          } else {
            await e.setNativeGain(0);
          }
        }
        return;
      }
      if (!identical(_loudEngine, e)) {
        _loudEngine = e; // a new engine starts clean
        _loudBoost = 100;
      }
      final double? v = await _sysChannel.invokeMethod<double>('getVolume');
      if (v == null || !identical(_engine, e)) return;
      final int boost = AutoLoud.boostFor(v);
      if (boost == _loudBoost) return;
      _loudBoost = boost;
      if (e.supportsAudioFx) {
        if (!_powerRestFx)
          await e.applyAudio(
            AutoLoud.apply(_buildAudioFxForSong(_currentSong!), boost),
          );
      } else {
        await e.setNativeGain(AutoLoud.gainDbFor(v));
      }
    } on Object catch (_) {
      // Loudness is a comfort feature: a failure must never disturb the music.
    } finally {
      _loudBusy = false;
    }
  }

  /// Waits until an engine really has the file open (ready, or already playing), or has failed.
  /// Before, an engine was accepted the moment it was created, so a file that was still opening
  /// (or silently failing) showed "playing" with no sound. The last engine in the list gets longer.
  Future<bool> _waitUntilReady(PlayerEngine e, {required bool last}) async {
    final Duration limit = Duration(milliseconds: last ? 12000 : 6000);
    final Stopwatch sw = Stopwatch()..start();
    while (sw.elapsed < limit) {
      if (e.failed) return false;
      if (e.ready || e.playing) return true;
      await Future<void>.delayed(const Duration(milliseconds: 15));
    }
    return last && !e.failed;
  }

  String _cannotPlayText(SongItem song) =>
      'Could not play ${song.fileName} on this phone.';

  Future<PlayerEngine?> _openWithFallback(
    int generation,
    SongItem song,
    AudioFx fx,
    List<EngineKind> order,
    Duration startAt,
  ) async {
    final Video v = song.toVideo();
    for (int i = 0; i < order.length; i++) {
      if (generation != _openGeneration) return null;
      final EngineKind kind = order[i];
      PlayerEngine? candidate;
      try {
        candidate = PlayerEngine.create(kind, v, fx, audioOnly: true);
        await candidate.applyPowerTuning();
        if (candidate.supportsAudioFx && fx.active) {
          await candidate.applyAudio(fx);
        }
        final bool opened = await _waitUntilReady(
          candidate,
          last: i == order.length - 1,
        );
        if (generation != _openGeneration) {
          await candidate.dispose();
          return null;
        }
        if (opened) {
          if (startAt > Duration.zero) {
            await candidate.seek(startAt);
          }
          await candidate.setVolume(1.0);
          await candidate.setPlaying(true);
          if (!candidate.failed) {
            _activeEngineKind = kind;
            unawaited(_ensureSoundStarted(candidate));
            return candidate;
          }
        }
        await ZebEngine.markBad(v, kind);
        await candidate.dispose();
      } on Object catch (e) {
        debugPrint('Engine $kind failed for ${song.fileName}: $e');
        await ZebEngine.markBad(v, kind);
        await candidate?.dispose();
      }
    }
    return null;
  }

  /// A second chance for a song that opened but did not start: press play again after a moment.
  Future<void> _ensureSoundStarted(PlayerEngine e) async {
    for (int i = 0; i < 2; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 1500));
      if (!identical(_engine, e) && _engine != null) return;
      if (!_playing || e.failed) return;
      if (!e.playing) {
        try {
          await e.setVolume(1.0);
          await e.setPlaying(true);
        } on Object catch (caught) {
          ignoredError('music_player_controller._ensureSoundStarted', caught);
        }
      }
    }
  }

  Future<void> playStreamUrl(
    String url, {
    String title = 'Internet Radio',
  }) async {
    final Uri uri = MusicNetworkGateway.instance.authorizeUserStream(url);
    final SongItem streamSong = SongItem(
      mediaKey: 'stream_${uri.toString().hashCode}',
      uri: uri.toString(),
      path: '',
      fileName: uri.pathSegments.isNotEmpty ? uri.pathSegments.last : 'stream',
      folderPath: '',
      folderName: 'Stream',
      title: title,
      artist: uri.host,
      album: 'Internet Radio',
      container: 'stream',
      codec: 'stream',
    );
    await playSong(streamSong, resetPosition: true, isNetworkStream: true);
  }

  Future<void> togglePlayPause() async {
    if (_currentSong == null) {
      final List<SongItem> vis = library.visibleSongs;
      if (vis.isNotEmpty) {
        await playQueueFromSongs(
          queueId: 'default',
          queueName: 'Now Playing',
          songs: vis,
        );
      }
      return;
    }
    if (_engine == null) {
      await playSong(_currentSong!, startPosition: _position);
      return;
    }
    if (_opening) return;
    _pausedByHeadsetRoute = false;
    _playing = !_playing;
    await _engine!.setPlaying(_playing);
    if (castAdapter.isConnected) {
      if (_playing) {
        await castAdapter.play();
      } else {
        await castAdapter.pause();
      }
    }
    await _syncPlaybackNotification();
    await _persistCurrentPosition();
    notifyListeners();
  }

  /// Idempotent pause (safe to call from several native events at once).
  /// [byRoute] marks a pause caused by headphones/Bluetooth going away so that
  /// "Auto-resume on headset connect" only resumes what *we* paused.
  Future<void> pause({bool byRoute = false}) async {
    if (!_playing || _engine == null) return;
    _playing = false;
    _pausedByHeadsetRoute = byRoute;
    await _engine!.setPlaying(false);
    if (castAdapter.isConnected) {
      await castAdapter.pause();
    }
    await _syncPlaybackNotification();
    await _persistCurrentPosition();
    notifyListeners();
  }

  Future<void> _resumeAfterHeadsetReturn() async {
    if (_playing || _engine == null || _currentSong == null) return;
    _pausedByHeadsetRoute = false;
    _playing = true;
    await _engine!.setPlaying(true);
    if (castAdapter.isConnected) {
      await castAdapter.play();
    }
    await _syncPlaybackNotification();
    notifyListeners();
  }

  /// Persisted headset / notification switches (Privacy & Trust screen).
  void setHeadsetPrefs({
    bool? pauseOnDisconnect,
    bool? autoResumeOnConnect,
    bool? compactNotif,
  }) {
    if (pauseOnDisconnect != null) pauseOnHeadsetDisconnect = pauseOnDisconnect;
    if (autoResumeOnConnect != null) {
      autoResumeOnHeadsetConnect = autoResumeOnConnect;
    }
    if (compactNotif != null) compactNotification = compactNotif;
    unawaited(_saveSettings());
    if (compactNotif != null) unawaited(_syncPlaybackNotification());
    notifyListeners();
  }

  /// Opens the Android system equalizer / audio-effect control panel.
  /// Returns false when the device has no system EQ app.
  Future<bool> openSystemEqualizer() => MusicChannel.openSystemEqualizer();

  Future<void> seek(Duration to) async {
    final Duration clamped = to < Duration.zero
        ? Duration.zero
        : (_duration > Duration.zero && to > _duration ? _duration : to);
    _position = clamped;
    await _engine?.seek(clamped);
    if (castAdapter.isConnected) {
      await castAdapter.seek(clamped);
    }
    await _syncPlaybackNotification();
    notifyListeners();
  }

  Future<void> seekRelative(Duration delta) => seek(_position + delta);

  Future<void> next({bool userInitiated = true}) async {
    if (!userInitiated && sleepTimer.onTrackCompleted()) {
      await stop();
      return;
    }
    final int? nextIdx = _queueManager.nextIndex(userInitiated: userInitiated);
    if (nextIdx == null) {
      _playing = false;
      await _engine?.setPlaying(false);
      await _syncPlaybackNotification();
      notifyListeners();
      return;
    }
    final NamedQueue q = _queueManager.activeQueue.copyWith(
      currentIndex: nextIdx,
      positionMs: 0,
      stopAfterCurrent: false,
    );
    _queueManager.updateQueue(q);
    final String key = q.mediaKeys[nextIdx];
    final SongItem? nextSong = library.songMap[key];
    if (nextSong != null) {
      await playSong(nextSong, resetPosition: true);
    }
  }

  Future<void> previous() async {
    if (_position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    final int? prevIdx = _queueManager.previousIndex();
    if (prevIdx == null) return;
    final NamedQueue q = _queueManager.activeQueue.copyWith(
      currentIndex: prevIdx,
      positionMs: 0,
    );
    _queueManager.updateQueue(q);
    final SongItem? prevSong = library.songMap[q.mediaKeys[prevIdx]];
    if (prevSong != null) {
      await playSong(prevSong, resetPosition: true);
    }
  }

  Future<void> stop() async {
    _openGeneration++; // cancels a song that is still opening
    _opening = false;
    _playing = false;
    await _engine?.setPlaying(false);
    await _disposeEngine(_fadeOutEngine);
    _fadeOutEngine = null;
    await _syncPlaybackNotification();
    await _persistCurrentPosition();
    notifyListeners();
  }

  void toggleStopAfterCurrent() {
    final NamedQueue q = _queueManager.activeQueue;
    _queueManager.updateQueue(
      q.copyWith(stopAfterCurrent: !q.stopAfterCurrent),
    );
    unawaited(_persistQueuesNow());
    notifyListeners();
  }

  void cycleRepeatMode() {
    final NamedQueue q = _queueManager.activeQueue;
    final List<RepeatModeAdvanced> order = _advancedRepeatUi
        ? RepeatModeAdvanced.values
        : const <RepeatModeAdvanced>[
            RepeatModeAdvanced.off,
            RepeatModeAdvanced.repeatAll,
            RepeatModeAdvanced.repeatOne,
          ];
    final int idx = order.indexOf(q.repeatMode);
    final RepeatModeAdvanced nextMode = order[(idx + 1) % order.length];
    _queueManager.updateQueue(q.copyWith(repeatMode: nextMode));
    unawaited(_persistQueuesNow());
    notifyListeners();
  }

  void toggleShuffle() {
    final NamedQueue q = _queueManager.activeQueue;
    if (q.shuffleEnabled) {
      _queueManager.updateQueue(q.copyWith(shuffleEnabled: false));
    } else {
      _queueManager.shuffleQueue(queueId: q.id, songIndex: library.songMap);
    }
    unawaited(_persistQueuesNow());
    notifyListeners();
  }

  Future<void> setSpeed(double speed) async {
    final double clamped = speed.clamp(0.5, 3.0);
    if (_speedMode == SpeedModeAdvanced.perTrack && _currentSong != null) {
      _perTrackSpeed[_currentSong!.mediaKey] = clamped;
    } else {
      _globalSpeed = clamped;
    }
    await _engine?.setSpeed(clamped);
    await _saveSettings();
    notifyListeners();
  }

  void setSpeedMode(SpeedModeAdvanced mode) {
    _speedMode = mode;
    unawaited(_engine?.setSpeed(currentSpeed));
    notifyListeners();
  }

  void setAdvancedModeSwitches({bool? repeat, bool? speed}) {
    if (repeat != null) _advancedRepeatUi = repeat;
    if (speed != null) _advancedSpeedUi = speed;
    unawaited(_saveSettings());
    notifyListeners();
  }

  Future<void> setSpeechPodcastMode(bool enabled) async {
    _speechPodcastMode = enabled;
    await _reapplyAudioFx();
    await _saveSettings();
    notifyListeners();
  }

  Future<void> updateEqProfile(DeviceEqProfile profile) async {
    _eqProfiles[profile.deviceKey] = profile;
    await MusicPersistenceStore.saveEqProfiles(_eqProfiles);
    await _reapplyAudioFx();
    notifyListeners();
  }

  Future<void> setReplayGainSettings({
    ReplayGainMode? mode,
    double? preampDb,
    bool? preventClipping,
  }) async {
    if (mode != null) _replayGainMode = mode;
    if (preampDb != null) _replayGainPreampDb = preampDb.clamp(-12.0, 12.0);
    if (preventClipping != null) _replayGainPreventClipping = preventClipping;
    await _reapplyAudioFx();
    await _saveSettings();
    notifyListeners();
  }

  Future<void> setCrossfade(CrossfadeConfig cfg) async {
    _crossfade = cfg;
    await _saveSettings();
    notifyListeners();
  }

  void setDecodePref(DecodePref pref) {
    _decodePref = pref;
    notifyListeners();
  }

  void setAbPointA() {
    _abLoop = AbLoopState(pointA: _position, pointB: _abLoop.pointB);
    notifyListeners();
  }

  void setAbPointB() {
    _abLoop = AbLoopState(pointA: _abLoop.pointA, pointB: _position);
    notifyListeners();
  }

  void clearAbLoop() {
    _abLoop = const AbLoopState();
    notifyListeners();
  }

  Future<void> toggleAbBypass() async {
    _abBypass = !_abBypass;
    await _reapplyAudioFx();
    notifyListeners();
  }

  Future<void> setIntroOutroRule(IntroOutroRule rule) async {
    _introOutroRule = IntroOutroRule(
      skipIntroSeconds: rule.skipIntroSeconds.clamp(0, 60),
      skipOutroSeconds: rule.skipOutroSeconds.clamp(0, 60),
    );
    await _saveSettings();
    notifyListeners();
  }

  // Dual-Deck DJ Crossfader & Cue Preview
  Future<void> loadDeckB(SongItem song) async {
    await _disposeEngine(_deckBEngine);
    _deckBEngine = null;
    _deckBSong = song;
    final AudioFx fx = _buildAudioFxForSong(song);
    // The native engines play one song at a time (a second one would stop deck A): deck B uses Media3.
    final EngineKind kind =
        (_activeEngineKind == EngineKind.zebff ||
            _activeEngineKind == EngineKind.system)
        ? EngineKind.media3
        : (_activeEngineKind ?? EngineKind.media3);
    final PlayerEngine deckB = PlayerEngine.create(
      kind,
      song.toVideo(),
      fx,
      audioOnly: true,
    );
    await deckB.applyPowerTuning();
    await deckB.setVolume(_deckCrossfader.clamp(0.0, 1.0));
    await deckB.setPlaying(true);
    _deckBEngine = deckB;
    notifyListeners();
  }

  Future<void> toggleDeckBPlay() async {
    if (_deckBEngine == null) return;
    await _deckBEngine!.setPlaying(!_deckBEngine!.playing);
    notifyListeners();
  }

  Future<void> setDeckCrossfader(double v) async {
    _deckCrossfader = v.clamp(0.0, 1.0);
    // Equal-power feel ramp across Deck A & Deck B
    final double volA = (1.0 - _deckCrossfader).clamp(0.0, 1.0);
    final double volB = _deckCrossfader.clamp(0.0, 1.0);
    await _engine?.setVolume(volA);
    await _deckBEngine?.setVolume(volB);
    notifyListeners();
  }

  Future<void> swapToDeckB() async {
    final SongItem? bSong = _deckBSong;
    final PlayerEngine? bEng = _deckBEngine;
    if (bSong == null || bEng == null) return;
    await _disposeEngine(_engine);
    _engine = bEng;
    _deckBEngine = null;
    _deckBSong = null;
    _deckCrossfader = 0.0;
    await _engine!.setVolume(1.0);
    _currentSong = bSong;
    _position = _engine!.position;
    _duration = _engine!.duration.inMilliseconds > 0
        ? _engine!.duration
        : Duration(milliseconds: bSong.durationMs);
    _playing = _engine!.playing;
    await _syncPlaybackNotification();
    unawaited(_loadWaveform(bSong));
    notifyListeners();
  }

  Future<void> unloadDeckB() async {
    await _disposeEngine(_deckBEngine);
    _deckBEngine = null;
    _deckBSong = null;
    _deckCrossfader = 0.0;
    await _engine?.setVolume(1.0);
    notifyListeners();
  }

  // On-Device Acoustic DNA & Goertzel Spectrum Integrity
  Future<AudioDnaProfile?> analyzeCurrentSongDna() async {
    final SongItem? song = _currentSong;
    if (song == null) return null;
    _analyzingDna = true;
    notifyListeners();
    try {
      final AudioDnaProfile? dna = await MusicChannel.analyzeAudioDna(
        mediaKey: song.mediaKey,
        path: song.path,
        uri: song.uri,
      );
      if (dna != null) {
        _dnaCache[song.mediaKey] = dna;
      }
      return dna;
    } finally {
      _analyzingDna = false;
      notifyListeners();
    }
  }

  Future<SpectrumCheckResult?> verifyCurrentSongSpectrum() async {
    final SongItem? song = _currentSong;
    if (song == null) return null;
    _analyzingDna = true;
    notifyListeners();
    try {
      _currentSpectrumCheck = await MusicChannel.verifyAudioSpectrum(
        path: song.path,
        uri: song.uri,
      );
      return _currentSpectrumCheck;
    } finally {
      _analyzingDna = false;
      notifyListeners();
    }
  }

  Future<void> analyzeQueueAndSortSmoothFlow() async {
    final NamedQueue q = _queueManager.activeQueue;
    if (q.mediaKeys.length <= 2) return;
    _analyzingDna = true;
    notifyListeners();
    try {
      // Analyze up to 24 uncached queued tracks on-device for instant Smooth Flow ordering
      int analyzed = 0;
      for (final String k in q.mediaKeys) {
        if (_dnaCache.containsKey(k)) continue;
        final SongItem? s = library.songMap[k];
        if (s == null) continue;
        final AudioDnaProfile? dna = await MusicChannel.analyzeAudioDna(
          mediaKey: k,
          path: s.path,
          uri: s.uri,
        );
        if (dna != null) {
          _dnaCache[k] = dna;
        }
        analyzed++;
        if (analyzed >= 24) break;
      }
      _queueManager.sortBySmoothFlow(queueId: q.id, dnaMap: _dnaCache);
      await _persistQueuesNow();
    } finally {
      _analyzingDna = false;
      notifyListeners();
    }
  }

  Future<void> setHyperCoreConfig(HyperCoreConfig next) async {
    _hyperConfig = next;
    if (next.adaptiveZeroJankUi) {
      artworkCache.reconfigure(
        maxEntries: _hardwareTier.artMaxEntries,
        maxBytes: _hardwareTier.artCacheMb * 1024 * 1024,
      );
    }
    await MusicChannel.configureHyperCore(
      sampleRateHz: _hardwareTier.nativeSampleRateHz,
      config: _hyperConfig,
    );
    await _saveSettings();
    notifyListeners();
  }

  Future<HyperBenchmarkResult> runNativeHyperBenchmark() async {
    _runningBenchmark = true;
    notifyListeners();
    try {
      _lastHyperBenchmark = await MusicChannel.runHyperCoreBenchmark(
        sampleRateHz: _hardwareTier.nativeSampleRateHz,
      );
      return _lastHyperBenchmark!;
    } finally {
      _runningBenchmark = false;
      notifyListeners();
    }
  }

  AudioFx _buildAudioFxForSong(SongItem song) {
    final ReplayGainResult rg = ReplayGainMath.compute(
      mode: _replayGainMode,
      trackGainDb: song.replayGainTrackDb,
      albumGainDb: song.replayGainAlbumDb,
      peak: song.replayGainPeak,
      preampDb: _replayGainPreampDb,
      preventClipping: _replayGainPreventClipping,
    );
    if (_powerRestFx) return const AudioFx();
    return activeEqProfile.toAudioFx(
      replayGainDb: rg.effectiveDb,
      preampDb: 0.0,
      preventClipping: _replayGainPreventClipping,
      speechMode: _speechPodcastMode,
      bypassAll: _abBypass,
    );
  }

  /// True while the phone is hot or the battery is nearly empty: songs then play on the cheap
  /// hardware path with no effects, and the full sound comes back by itself afterwards.
  bool _powerRestFx = false;

  Future<void> _reapplyAudioFx() async {
    if (_currentSong == null || _engine == null) return;
    final AudioFx fx = _buildAudioFxForSong(_currentSong!);
    if (_engine!.supportsAudioFx) {
      await _engine!.applyAudio(AutoLoud.apply(fx, _loudBoost));
    } else if (fx.active) {
      // Re-route silently to libmpv/ffmpeg engine so Audio Studio takes effect immediately
      await playSong(_currentSong!, startPosition: _position);
    }
  }

  // ---------- Silence watchdog: "playing" must really be playing ----------
  Duration _silenceLastPos = Duration.zero;
  int _silenceMs = 0;
  int _silenceFixes = 0;
  String? _silenceSongKey;

  /// "Playing" must really be playing. Until sound has started on an engine: after 3 seconds press
  /// play again, after 3 more try the next engine, until every engine has had its turn. Once sound
  /// has started, engines are never switched (a phone call or buffering also stops the position).
  Future<void> _watchForSilence(Duration engPos, Duration dt) async {
    final PlayerEngine? e = _engine;
    final SongItem? s = _currentSong;
    if (e == null || s == null || s.uri.startsWith('http')) return;
    if (_silenceSongKey != s.mediaKey) {
      _silenceSongKey = s.mediaKey;
      _silenceFixes = 0;
      _silenceMs = 0;
      _silenceLastPos = engPos;
      return;
    }
    final bool moving = engPos > _silenceLastPos;
    _silenceLastPos = engPos;
    if (moving && e.playing) {
      _silenceMs = 0;
      if (!_soundStarted) {
        _soundStarted = true;
        final EngineKind? k = _activeEngineKind;
        // Remember only an engine that really produced sound.
        if (k != null) unawaited(ZebEngine.remember(s.toVideo(), k));
      }
      return;
    }
    _silenceMs += dt.inMilliseconds;
    if (_silenceMs < 3000) return;
    _silenceMs = 0;
    if (_soundStarted) {
      // Paused from outside (another app took the sound): show the true state.
      if (!e.playing) {
        _playing = false;
        await _syncPlaybackNotification();
        notifyListeners();
      }
      return;
    }
    debugPrint(
      'ZEB silence-watch step=$_silenceFixes engine=$_activeEngineKind playing=${e.playing} ready=${e.ready} '
      'failed=${e.failed} pos=${engPos.inMilliseconds}ms dur=${e.duration.inMilliseconds}ms file=${s.fileName}',
    );
    try {
      if (_silenceFixes == 0) {
        _silenceFixes = 1;
        await e.setVolume(1.0);
        await e.setPlaying(true);
      } else {
        await _tryNextEngine(s);
      }
    } on Object catch (_) {
      // The watchdog must never disturb the music.
    }
  }

  /// The current engine gave no sound for [s]: open the song with one that has not been tried.
  Future<void> _tryNextEngine(SongItem s) async {
    final EngineKind? k = _activeEngineKind;
    if (k == null || _silentEngines.contains(k)) {
      _playing = false;
      _statusNotice = _cannotPlayText(s);
      await _engine?.setPlaying(false);
      notifyListeners();
      return;
    }
    _silentEngines.add(k);
    await ZebEngine.markBad(s.toVideo(), k);
    await _startSong(s, startPosition: _position);
  }

  Future<void> _onTick() async {
    final DateTime now = DateTime.now();
    final Duration dt = now.difference(_lastTickAt);
    _lastTickAt = now;

    if (_opening || !_playing || _engine == null || _currentSong == null) {
      return;
    }

    if (_engine!.failed) {
      if (!_soundStarted && !_currentSong!.uri.startsWith('http')) {
        await _tryNextEngine(_currentSong!);
        return;
      }
      await next(userInitiated: false);
      return;
    }

    unawaited(_autoLoudTick(now));
    _listenAccumulated += dt;
    final Duration engPos = _engine!.position;
    if (engPos > Duration.zero || _position == Duration.zero) {
      _position = engPos;
    } else if (_engine!.playing) {
      // The engine says it plays but has not reported a position yet: follow the clock for a moment.
      // (Before, the clock ran even when the engine was silent, so the screen showed a song "playing"
      // with moving time while nothing could be heard.)
      _position += dt;
    }
    await _watchForSilence(engPos, dt);
    if (_engine!.duration > Duration.zero) {
      _duration = _engine!.duration;
    }

    // A-B Repeat Loop
    if (_abLoop.isActive && _position >= _abLoop.pointB!) {
      await seek(_abLoop.pointA!);
      return;
    }

    // Sleep timer fade-out & auto-stop
    final Duration remaining = _duration > _position
        ? _duration - _position
        : Duration.zero;
    final ({bool shouldStop, double volumeMultiplier}) st = sleepTimer
        .evaluateTick(currentTrackRemaining: remaining, now: now);
    if (st.shouldStop) {
      await stop();
      return;
    }
    if (st.volumeMultiplier < 0.99) {
      await _engine!.setVolume(st.volumeMultiplier);
    }

    // Crossfade trigger before track end
    if (_crossfade.enabled &&
        !_isCrossfading &&
        (_lastDecision?.crossfadeDegradedToGapless != true) &&
        remaining > Duration.zero &&
        remaining.inSeconds <= _crossfade.durationSeconds) {
      await _triggerCrossfadeIfEligible();
    }

    // Outro Skipper (per-user setting when track length exceeds skip + 15s)
    if (_introOutroRule.skipOutroSeconds > 0 &&
        _duration > Duration(seconds: _introOutroRule.skipOutroSeconds + 15) &&
        remaining <= Duration(seconds: _introOutroRule.skipOutroSeconds)) {
      await next(userInitiated: false);
      return;
    }

    // Natural track completion
    if (_duration > Duration.zero &&
        _position >= _duration - const Duration(milliseconds: 250)) {
      await next(userInitiated: false);
      return;
    }

    // Crash-safe periodic persistence every 3 seconds
    if (now.difference(_lastPersistAt).inSeconds >= 3) {
      _lastPersistAt = now;
      unawaited(_persistCurrentPosition());
    }

    notifyListeners();
  }

  Future<void> _triggerCrossfadeIfEligible() async {
    final int? nextIdx = _queueManager.nextIndex(userInitiated: false);
    if (nextIdx == null) return;
    final String nextKey = _queueManager.activeQueue.mediaKeys[nextIdx];
    final SongItem? nextSong = library.songMap[nextKey];
    if (nextSong == null || _currentSong == null) return;

    if (_crossfade.skipSameAlbumConsecutive &&
        nextSong.album.isNotEmpty &&
        nextSong.album == _currentSong!.album) {
      return; // Preserve gapless album continuity
    }

    _isCrossfading = true;
    try {
      final AudioFx fx = _buildAudioFxForSong(nextSong);
      // The native engines play one song at a time (a second one would cut the first): crossfade uses Media3.
      final EngineKind kind =
          (_activeEngineKind == EngineKind.zebff ||
              _activeEngineKind == EngineKind.system)
          ? EngineKind.media3
          : (_activeEngineKind ?? EngineKind.media3);
      final PlayerEngine incoming = PlayerEngine.create(
        kind,
        nextSong.toVideo(),
        fx,
        audioOnly: true,
      );
      final int generation = _openGeneration;
      await incoming.setVolume(0.05);
      await incoming.setPlaying(true);

      _fadeOutEngine = _engine;
      _engine = incoming;
      _activeEngineKind = kind;
      _silentEngines.clear();
      _soundStarted = false;
      _silenceSongKey = null;
      _currentSong = nextSong;
      _position = Duration.zero;
      _duration = incoming.duration.inMilliseconds > 0
          ? incoming.duration
          : Duration(milliseconds: nextSong.durationMs);

      final NamedQueue q = _queueManager.activeQueue.copyWith(
        currentIndex: nextIdx,
        positionMs: 0,
      );
      _queueManager.updateQueue(q);

      // Smooth fade ramp
      const int steps = 10;
      final int stepMs = ((_crossfade.durationSeconds * 1000) ~/ steps).clamp(
        80,
        1000,
      );
      for (int i = 1; i <= steps; i++) {
        if (generation != _openGeneration) return; // another song was chosen
        final double t = i / steps;
        await incoming.setVolume(t);
        await _fadeOutEngine?.setVolume(1.0 - t);
        await Future<void>.delayed(Duration(milliseconds: stepMs));
      }
      await _disposeEngine(_fadeOutEngine);
      _fadeOutEngine = null;
      await _syncPlaybackNotification();
    } finally {
      _isCrossfading = false;
    }
  }

  void _handleNativeEvent(Map<String, dynamic> ev) {
    final String kind = (ev['event'] ?? '') as String;
    if (kind == 'serviceAction') {
      final String act = (ev['action'] ?? '') as String;
      if (act == 'toggle') unawaited(togglePlayPause());
      if (act == 'next') unawaited(next());
      if (act == 'previous') unawaited(previous());
      if (act == 'stop') unawaited(stop());
      if (act == 'favorite' && _currentSong != null) {
        unawaited(library.toggleFavorite(_currentSong!.mediaKey));
      }
      if (act == 'seek' && ev['positionMs'] is num) {
        unawaited(
          seek(Duration(milliseconds: (ev['positionMs'] as num).toInt())),
        );
      }
    } else if (kind == 'mediaButton') {
      final String tap = (ev['action'] ?? 'single') as String;
      final String mapped = tap == 'double'
          ? doubleTapAction
          : tap == 'triple'
          ? tripleTapAction
          : singleTapAction;
      if (mapped == 'toggle') unawaited(togglePlayPause());
      if (mapped == 'next') unawaited(next());
      if (mapped == 'previous') unawaited(previous());
    } else if (kind == 'volumeChanged') {
      // Guide only: the volume is never changed or limited by the app.
      final int idx = (ev['index'] as num?)?.toInt() ?? 0;
      final int max = (ev['max'] as num?)?.toInt() ?? 15;
      final DateTime now = DateTime.now();
      if (max > 0 &&
          idx / max >= 0.85 &&
          _playing &&
          now.difference(_lastVolumeGuide) > const Duration(minutes: 2)) {
        _lastVolumeGuide = now;
        _volumeGuidePending = true;
        notifyListeners();
      }
    } else if (kind == 'audioBecomingNoisy') {
      // Fired by Android the moment wired/Bluetooth output is lost.
      if (pauseOnHeadsetDisconnect && _playing && !castAdapter.isConnected) {
        unawaited(pause(byRoute: true));
      }
    } else if (kind == 'audioRouteChanged') {
      // `connected` = an external (wired / Bluetooth) output is present now.
      final bool connected = (ev['connected'] as bool?) ?? true;
      final bool wasExternal = _audioRoute.routeType != OutputRouteType.speaker;
      final String rt = (ev['routeType'] ?? 'speaker') as String;
      _audioRoute = AudioRouteInfo(
        routeType: OutputRouteType.values.firstWhere(
          (OutputRouteType r) => r.name == rt,
          orElse: () => OutputRouteType.speaker,
        ),
        deviceKey: (ev['deviceKey'] ?? 'speaker') as String,
        deviceLabel: (ev['deviceLabel'] ?? 'Phone Speaker') as String,
        connected: connected,
      );
      if (!connected &&
          wasExternal &&
          pauseOnHeadsetDisconnect &&
          _playing &&
          !castAdapter.isConnected) {
        unawaited(pause(byRoute: true));
      } else if (connected &&
          !wasExternal &&
          autoResumeOnHeadsetConnect &&
          _pausedByHeadsetRoute) {
        unawaited(_resumeAfterHeadsetReturn());
      }
      unawaited(_reapplyAudioFx());
      notifyListeners();
    } else if (kind == 'mediaStoreChanged') {
      unawaited(library.scanLibrary());
    }
  }

  // ---------------------------------------------------------------------------
  // Silent background analysis (always on, no user action, no UI blocking).
  // Computes Acoustic DNA for the playing song and the next songs in the queue,
  // and the lossless spectrum check for the playing song. It never changes the
  // sound, the queue order or the engine; results only fill caches the screens read.
  // Battery saver / low RAM: it still runs, but only for the playing song.
  // ---------------------------------------------------------------------------
  bool _bgAnalysisBusy = false;
  final Set<String> _bgAnalysisTried = <String>{};

  Future<void> _autoAnalyzeInBackground(SongItem song) async {
    if (_bgAnalysisBusy) return;
    _bgAnalysisBusy = true;
    try {
      // Let the first seconds of playback settle before using the CPU.
      await Future<void>.delayed(const Duration(seconds: 4));
      if (_currentSong?.mediaKey != song.mediaKey) return;

      final PowerSnapshot power = await MusicPower.refresh();
      final List<SongItem> targets = <SongItem>[song];
      if (!power.isConstrained) {
        final NamedQueue q = _queueManager.activeQueue;
        for (
          int i = q.currentIndex + 1;
          i < q.mediaKeys.length && targets.length < 4;
          i++
        ) {
          final SongItem? n = library.songMap[q.mediaKeys[i]];
          if (n != null) targets.add(n);
        }
      }

      for (final SongItem t in targets) {
        if (_currentSong == null) return;
        if (_dnaCache.containsKey(t.mediaKey) ||
            !_bgAnalysisTried.add(t.mediaKey)) {
          continue;
        }
        final AudioDnaProfile? dna = await MusicChannel.analyzeAudioDna(
          mediaKey: t.mediaKey,
          path: t.path,
          uri: t.uri,
        );
        if (dna != null) {
          _dnaCache[t.mediaKey] = dna;
          notifyListeners();
        }
      }

      if (_currentSong?.mediaKey == song.mediaKey &&
          _currentSpectrumCheck == null) {
        final SpectrumCheckResult? check =
            await MusicChannel.verifyAudioSpectrum(
              path: song.path,
              uri: song.uri,
            );
        if (_currentSong?.mediaKey == song.mediaKey) {
          _currentSpectrumCheck = check;
          notifyListeners();
        }
      }
    } on Object catch (e) {
      debugPrint('Background analysis skipped: $e');
    } finally {
      if (_bgAnalysisTried.length > 2000) _bgAnalysisTried.clear();
      _bgAnalysisBusy = false;
    }
  }

  Future<void> _loadWaveform(SongItem song) async {
    final int bars = _hyperConfig.adaptiveZeroJankUi
        ? _hardwareTier.waveformBars
        : 96;
    _currentWaveformPeaks = await MusicChannel.extractWaveformPeaks(
      path: song.path,
      uri: song.uri,
      bars: bars,
    );
    notifyListeners();
  }

  Future<void> _syncPlaybackNotification() async {
    final SongItem? s = _currentSong;
    if (s == null) return;
    await MusicChannel.updatePlaybackMetadata(
      title: s.title,
      artist: s.artist,
      album: s.album,
      artworkPath: s.artworkPath,
      durationMs: _duration.inMilliseconds,
      positionMs: _position.inMilliseconds,
      playing: _playing,
      isFavorite: s.isFavorite,
      notifCompact: compactNotification,
    );
    await MusicChannel.updateWidgetState(
      title: s.title,
      artist: s.artist,
      playing: _playing,
      isFavorite: s.isFavorite,
      bgColor: widgetBgColor,
      alpha: widgetAlpha,
      artworkPath: s.artworkPath,
    );
  }

  Future<void> _persistCurrentPosition() async {
    final NamedQueue q = _queueManager.activeQueue.copyWith(
      positionMs: _position.inMilliseconds,
    );
    _queueManager.updateQueue(q);
    await _persistQueuesNow();
  }

  Future<void> _persistQueuesNow() =>
      MusicPersistenceStore.saveQueues(_queueManager);

  Future<void> _saveSettings() async {
    final Map<String, dynamic> s = await MusicPersistenceStore.loadSettings();
    s['globalSpeed'] = _globalSpeed;
    s['advancedRepeatUi'] = _advancedRepeatUi;
    s['advancedSpeedUi'] = _advancedSpeedUi;
    s['speechPodcastMode'] = _speechPodcastMode;
    s['rgPreamp'] = _replayGainPreampDb;
    s['rgNoClip'] = _replayGainPreventClipping;
    s['compactNotification'] = compactNotification;
    s['pauseOnHeadsetDisconnect'] = pauseOnHeadsetDisconnect;
    s['autoResumeOnHeadsetConnect'] = autoResumeOnHeadsetConnect;
    s['widgetBgColor'] = widgetBgColor;
    s['widgetAlpha'] = widgetAlpha;
    s['crossfade'] = _crossfade.toJson();
    s['skipIntroSeconds'] = _introOutroRule.skipIntroSeconds;
    s['skipOutroSeconds'] = _introOutroRule.skipOutroSeconds;
    s['hyperCore'] = _hyperConfig.toJson();
    await MusicPersistenceStore.saveSettings(s);
  }

  Future<void> _disposeEngine(PlayerEngine? engine) async {
    if (engine != null) {
      try {
        await engine.dispose();
      } on Object catch (caught) {
        ignoredError('music_player_controller._disposeEngine', caught);
      }
    }
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    unawaited(_nativeEventSub?.cancel());
    unawaited(_disposeEngine(_engine));
    unawaited(_disposeEngine(_fadeOutEngine));
    unawaited(_disposeEngine(_deckBEngine));
    super.dispose();
  }
}
