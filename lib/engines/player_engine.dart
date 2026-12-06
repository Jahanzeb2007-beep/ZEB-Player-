import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:video_player/video_player.dart';
import '../core/power/power_tuner.dart';
import '../core/stability/playback_tuning_constants.dart';
import 'audio_fx.dart';
import '../features/player/player_extras.dart';
import '../features/video_sharpen/smart_sharpen_settings.dart';
import '../features/video_denoise/video_denoise_settings.dart';
import '../features/video_debanding/video_debanding_settings.dart';
import '../features/enhance/video_enhance_settings.dart';
import '../features/video_color/video_color_settings.dart';
import 'decode_mode.dart';
import '../features/streaming/stream_registry.dart';
import '../features/streaming/stream_tuning.dart';
import '../core/stability/ignored_error.dart';

/// All playback engines. Users never see this list: ZebEngine (see
/// zeb_engine.dart), backed by AutoEngine's analysis, picks one.
/// zebff = ZEB's own Media3 + FFmpeg engine (hardware video, FFmpeg audio for AC3/E-AC3/DTS/TrueHD).
/// system = Android's own MediaPlayer (last resort).
enum EngineKind { media3, libvlc, ffmpeg, mpv, zebff, system }

class Video {
  Video(Map<dynamic, dynamic> m)
    : name = '${m['name'] ?? ''}',
      uri = '${m['uri'] ?? ''}',
      path = '${m['path'] ?? ''}',
      durationMs = int.tryParse('${m['duration'] ?? ''}') ?? 0,
      size = int.tryParse('${m['size'] ?? ''}') ?? 0,
      modifiedAt =
          int.tryParse('${m['modifiedAt'] ?? m['dateModified'] ?? ''}') ?? 0,
      bucket = '${m['bucket'] ?? ''}',
      width = int.tryParse('${m['width'] ?? ''}') ?? 0,
      height = int.tryParse('${m['height'] ?? ''}') ?? 0;
  final String name, uri, path;
  final int width, height;

  /// Quality label from the size Android already indexed ('' when unknown).
  String get quality {
    if (width <= 0 || height <= 0) return '';
    final long = width > height ? width : height;
    final short = width > height ? height : width;
    if (long >= 3800 || short >= 2100) return '4K';
    if (long >= 2500 || short >= 1400) return '2K';
    if (long >= 1900 || short >= 1060) return '1080p';
    if (long >= 1260 || short >= 700) return '720p';
    if (long >= 840 || short >= 470) return '480p';
    return 'SD';
  }

  /// Length in milliseconds and size in bytes (0 when Android does not know).
  final int durationMs, size, modifiedAt;

  /// Folder name as MediaStore reports it (used when the path is hidden).
  final String bucket;

  /// Folder this video lives in: the real directory when the path is known.
  String get folderKey {
    final i = path.lastIndexOf('/');
    if (i > 0) return path.substring(0, i);
    return bucket.isNotEmpty ? 'bucket:$bucket' : 'other';
  }

  /// Short folder name for the list (last part of the directory).
  String get folderName {
    final k = folderKey;
    if (k.startsWith('bucket:')) return k.substring(7);
    if (k == 'other') return bucket;
    final i = k.lastIndexOf('/');
    return i >= 0 ? k.substring(i + 1) : k;
  }

  /// Name without the file extension(s), underscores shown as spaces:
  /// "Movie_720p.mkv.mp4" -> "Movie 720p".
  String get title {
    var t = name;
    final ext = RegExp(
      r'\.(mp4|mkv|avi|mov|webm|3gp|flv|ts|m4v|mpg|mpeg|wmv)$',
      caseSensitive: false,
    );
    while (ext.hasMatch(t)) {
      t = t.replaceFirst(ext, '');
    }
    t = t.replaceAll('_', ' ').replaceAll(RegExp(r' {2,}'), ' ').trim();
    return t.isEmpty ? name : t;
  }
}

/// One audio track of the playing file (for the Audio sheet).
/// One chapter of a movie (name + where it starts).
class ChapterInfo {
  const ChapterInfo({required this.title, required this.start});
  final String title;
  final Duration start;
}

class AudioTrackInfo {
  const AudioTrackInfo({
    required this.id,
    required this.label,
    required this.selected,
  });
  final String id;
  final String label;
  final bool selected;
}

/// Every engine draws into the box it is given (it fills its constraints);
/// the player screen decides the shape (fit / fill / 16:9 / reel).
abstract class PlayerEngine {
  /// [audioOnly] is for ZEB Music: no picture is created (libmpv would otherwise wait for a video
  /// surface that the music screen never shows), and Media3 keeps playing in the background.
  static PlayerEngine create(
    EngineKind k,
    Video v,
    AudioFx fx, {
    bool audioOnly = false,
  }) => switch (k) {
    EngineKind.media3 => _Media3(v, audioOnly: audioOnly),
    EngineKind.libvlc => _Vlc(v, DecodePref.current),
    EngineKind.ffmpeg => _MediaKit(
      v,
      software: false,
      fx: fx,
      mode: DecodePref.current,
      audioOnly: audioOnly,
    ),
    EngineKind.mpv => _MediaKit(
      v,
      software: true,
      fx: fx,
      audioOnly: audioOnly,
    ),
    EngineKind.zebff => _Native('zebff', v),
    EngineKind.system => _Native('system', v),
  };

  /// Native engines that are really present in this build (checked at run time).
  /// Engines do not appear or disappear while the app runs, so the phone is asked only once
  /// (every song used to ask again). A failed answer is not kept: it is asked again next time.
  static Set<EngineKind>? _availableMemo;

  static Future<Set<EngineKind>> available() async {
    final memo = _availableMemo;
    if (memo != null) return Set<EngineKind>.of(memo);
    final out = <EngineKind>{
      EngineKind.media3,
      EngineKind.libvlc,
      EngineKind.ffmpeg,
      EngineKind.mpv,
    };
    try {
      final names = await const MethodChannel(
        'zeb/native_engine',
      ).invokeListMethod<String>('available');
      for (final k in EngineKind.values) {
        if (names != null && names.contains(k.name)) out.add(k);
      }
      if (names != null) _availableMemo = Set<EngineKind>.of(out);
    } on Object catch (caught) {
      ignoredError('player_engine.available', caught);
    }
    return out;
  }

  Widget get view;
  bool get ready;
  bool get failed;
  bool get playing;
  Duration get position;
  Duration get duration;
  bool get supportsAudioFx => false;

  /// Auto Loud for the native engines (no libmpv filters): clean extra gain in dB, added before a
  /// peak limiter inside the player's own audio session. See auto_loud.dart.
  bool get supportsNativeGain => false;
  Future<void> setNativeGain(double db) async {}
  Future<void> setPlaying(bool play);
  Future<void> seek(Duration to);
  Future<void> setSpeed(double speed) async {}

  /// Player volume 0..1 (separate from the phone's volume). Used by ZEB Music for crossfade.
  Future<void> setVolume(double volume) async {}
  Future<void> applyAudio(AudioFx fx) async {}
  bool get supportsVideoSharpen => false;
  Future<bool> applyVideoSharpen(SmartSharpenSettings settings) async => false;
  bool get supportsVideoDenoise => false;
  Future<bool> applyVideoDenoise(VideoDenoiseSettings settings) async => false;
  bool get supportsVideoDebanding => false;
  Future<bool> applyVideoDebanding(VideoDebandingSettings settings) async =>
      false;
  bool get supportsVideoEnhance => false;
  Future<bool> applyVideoEnhance(VideoEnhanceSettings settings) async => false;
  bool get supportsVideoColor => false;
  Future<bool> applyVideoColor(VideoColorSettings settings) async => false;
  Future<bool> setVideoEnhancementCompare(bool original) async => false;

  /// Audio track choice and audio delay (engines that can do it say so here).
  bool get supportsAudioTracks => false;
  bool get supportsAudioDelay => false;

  /// Exact picture of what the engine is showing (mpv/FFmpeg engine). PNG bytes, or null.
  /// [withSubtitles] burns the subtitle text into the picture.
  bool get supportsEngineScreenshot => false;
  Future<Uint8List?> screenshot({bool withSubtitles = false}) async => null;

  /// A small picture of the current frame for the saved-streams list (null when the engine
  /// cannot give one).
  Future<Uint8List?> snapshot() =>
      supportsEngineScreenshot ? screenshot() : Future<Uint8List?>.value();

  /// Chapters stored inside the file (engines that can read them say so here).
  bool get supportsChapters => false;
  Future<List<ChapterInfo>> chapters() async => const <ChapterInfo>[];
  Future<List<AudioTrackInfo>> audioTracks() async => const <AudioTrackInfo>[];
  Future<void> selectAudioTrack(String id) async {}

  /// Audio delay in seconds. Positive = sound later, negative = sound earlier.
  Future<void> setAudioDelay(double seconds) async {}

  /// True when [stepFrame] moves exactly one frame (mpv). Other engines move by 1/fps seconds.
  bool get supportsExactFrameStep => false;

  /// Pause and move one frame forward or back. Default: seek by one frame time.
  Future<bool> stepFrame({required bool forward, double fps = 24}) async {
    try {
      await setPlaying(false);
      final step = Duration(
        microseconds: (1000000 / (fps > 0 ? fps : 24)).round(),
      );
      var to = position + (forward ? step : -step);
      if (to < Duration.zero) to = Duration.zero;
      final end = duration;
      if (end > Duration.zero && to > end) to = end;
      await seek(to);
      return true;
    } on Object catch (_) {
      return false;
    }
  }

  Future<void> setEmbeddedSubtitles(bool on) async {}
  Future<void> applyPowerTuning() async {}
  Future<void> dispose();
}

class _Media3 extends PlayerEngine {
  _Media3(Video v, {bool audioOnly = false})
    : c = StreamRegistry.isNetwork(v.uri)
          ? VideoPlayerController.networkUrl(
              Uri.parse(v.uri),
              httpHeaders: StreamRegistry.headersFor(v.uri),
              videoPlayerOptions: VideoPlayerOptions(
                allowBackgroundPlayback: audioOnly,
              ),
            )
          : VideoPlayerController.contentUri(
              Uri.parse(v.uri),
              videoPlayerOptions: VideoPlayerOptions(
                allowBackgroundPlayback: audioOnly,
              ),
            ) {
    unawaited(
      c
          .initialize()
          .then((_) async {
            if (!_disposed) await c.play();
          })
          .catchError((Object _) {
            if (!_disposed) _error = true;
          }),
    );
  }
  final VideoPlayerController c;
  bool _error = false, _disposed = false;
  @override
  Widget get view => c.value.isInitialized ? VideoPlayer(c) : const SizedBox();
  @override
  bool get ready => c.value.isInitialized;
  @override
  bool get failed => _error || c.value.hasError;
  @override
  bool get playing => c.value.isPlaying;
  @override
  Duration get position => c.value.position;
  @override
  Duration get duration => c.value.duration;
  @override
  Future<void> setPlaying(bool p) => p ? c.play() : c.pause();
  @override
  Future<void> seek(Duration to) => c.seekTo(to);
  @override
  Future<void> setSpeed(double s) => c.setPlaybackSpeed(s);
  @override
  Future<void> setVolume(double v) => c.setVolume(v.clamp(0.0, 1.0));
  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await c.dispose();
  }
}

class _Vlc extends PlayerEngine {
  // Caching + relaxed clock settings keep audio from cutting out on old cinema-print
  // files with broken timestamps. Values come from PowerTuner (RAM / battery / heat).
  _Vlc(Video v, DecodeMode mode)
    : c = StreamRegistry.isNetwork(v.uri)
          ? VlcPlayerController.network(
              v.uri,
              autoPlay: true,
              hwAcc: _hwFor(mode),
              options: _optionsFor(v),
            )
          : VlcPlayerController.file(
              File(v.path),
              autoPlay: true,
              hwAcc: _hwFor(mode),
              options: _optionsFor(v),
            );

  // User's HW / SW choice (Settings > Player > Video decoding); auto = libVLC decides.
  static HwAcc _hwFor(DecodeMode mode) => switch (mode) {
    DecodeMode.hardware => HwAcc.full,
    DecodeMode.hardwarePlus => HwAcc.full,
    DecodeMode.software => HwAcc.disabled,
    DecodeMode.auto => HwAcc.auto,
  };

  static VlcPlayerOptions _optionsFor(Video v) => VlcPlayerOptions(
    advanced: VlcAdvancedOptions([
      ':file-caching=${PowerTuner.last.vlcCachingMs}',
      ':clock-jitter=${PlaybackTuningConstants.legacyVlcClockJitterMs}',
      ':clock-synchro=${PlaybackTuningConstants.legacyVlcClockSyncMode}',
      if (PowerTuner.last.fastDecode)
        ':avcodec-skiploopfilter=${PlaybackTuningConstants.legacySkipLoopFilter}',
      if (PowerTuner.last.decoderThreads > 0)
        ':avcodec-threads=${PowerTuner.last.decoderThreads}',
      // Network streams only: headers, reconnect and the buffer plan (empty for local files).
      ...StreamRegistry.vlcOptionsFor(v.uri),
    ]),
  );
  final VlcPlayerController c;
  bool _disposed = false;
  @override
  Widget get view => VlcPlayer(controller: c, aspectRatio: 16 / 9);
  @override
  bool get ready => c.value.isInitialized && c.value.duration > Duration.zero;
  @override
  bool get failed => c.value.hasError;
  @override
  bool get playing => c.value.isPlaying;
  @override
  Duration get position => c.value.position;
  @override
  Duration get duration => c.value.duration;
  @override
  Future<void> setPlaying(bool p) => p ? c.play() : c.pause();
  @override
  Future<void> seek(Duration to) => c.seekTo(to);
  @override
  Future<void> setSpeed(double s) async {
    await c.setPlaybackSpeed(s);
  }

  @override
  Future<void> setVolume(double v) async {
    try {
      await c.setVolume((v.clamp(0.0, 1.0) * 100).round());
    } on Object catch (caught) {
      ignoredError('player_engine.setVolume', caught);
    }
  }

  @override
  Future<Uint8List?> snapshot() async {
    if (_disposed || !c.value.isInitialized) return null;
    try {
      return await c.takeSnapshot();
    } on Object catch (_) {
      return null;
    }
  }

  @override
  Future<void> setEmbeddedSubtitles(bool on) async {
    try {
      await c.setSpuTrack(on ? 0 : -1);
    } on Object catch (caught) {
      ignoredError('player_engine.setEmbeddedSubtitles', caught);
    }
  }

  @override
  bool get supportsAudioTracks => true;
  @override
  bool get supportsAudioDelay => true;
  @override
  Future<List<AudioTrackInfo>> audioTracks() async {
    try {
      final Map<int, String> m = await c.getAudioTracks();
      final int? cur = await c.getAudioTrack();
      return [
        for (final e in m.entries)
          if (e.key >= 0)
            AudioTrackInfo(
              id: '${e.key}',
              label: e.value.isEmpty ? 'Track ${e.key}' : e.value,
              selected: e.key == cur,
            ),
      ];
    } on Object catch (_) {
      return const <AudioTrackInfo>[];
    }
  }

  @override
  Future<void> selectAudioTrack(String id) async {
    final n = int.tryParse(id);
    if (n == null) return;
    try {
      await c.setAudioTrack(n);
    } on Object catch (caught) {
      ignoredError('player_engine.selectAudioTrack', caught);
    }
  }

  @override
  Future<void> setAudioDelay(double seconds) async {
    // libVLC counts the delay in microseconds.
    try {
      await c.setAudioDelay((seconds * 1000000).round());
    } on Object catch (caught) {
      ignoredError('player_engine.setAudioDelay', caught);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (c.value.isInitialized) {
      try {
        await c.stop();
      } on Object catch (caught) {
        ignoredError('player_engine.dispose', caught);
      }
    }
    await c.dispose();
  }
}

/// libmpv through media_kit. [software] = the "mpv" profile: software decoding
/// with mpv's high-quality scaling, used when hardware decoders misbehave.
class _MediaKit extends PlayerEngine {
  _MediaKit(
    Video v, {
    required this.software,
    required AudioFx fx,
    this.mode = DecodeMode.auto,
    this.audioOnly = false,
  }) {
    mk.MediaKit.ensureInitialized(); // safe to call many times
    p = mk.Player();
    _vc = audioOnly
        ? null
        : mkv.VideoController(
            p,
            configuration: mkv.VideoControllerConfiguration(
              enableHardwareAcceleration:
                  !(software || mode == DecodeMode.software),
            ),
          );
    _errorSubscription = p.stream.error.listen((_) {
      if (!ready && !_disposed) _error = true;
    });
    unawaited(
      _setup(fx, v.uri)
          .then((_) async {
            if (_disposed) return;
            final headers = StreamRegistry.headersFor(v.uri);
            await p.open(
              headers.isEmpty
                  ? mk.Media(v.uri)
                  : mk.Media(v.uri, httpHeaders: headers),
            );
          })
          .catchError((Object _) {
            if (!_disposed) _error = true;
          }),
    );
  }
  final bool software;

  /// User's HW / SW choice. Software forces CPU decoding on this engine too.
  final DecodeMode mode;
  final bool audioOnly;
  late final mk.Player p;
  late final mkv.VideoController? _vc;
  bool _error = false, _disposed = false;
  late final StreamSubscription<dynamic> _errorSubscription;

  mk.NativePlayer? get _native =>
      p.platform is mk.NativePlayer ? p.platform as mk.NativePlayer : null;

  Timer? _tuneTimer;

  Future<void> _set(String k, String v) async {
    if (_disposed) return;
    try {
      await _native?.setProperty(k, v);
    } on Object catch (caught) {
      ignoredError('player_engine._set', caught);
    }
  }

  /// One property at a time: a property this mpv build does not know must not stop the rest.
  Future<void> _tune(PlaybackTuning t) async {
    await _set('cache', 'yes');
    await _set('demuxer-max-bytes', '${t.demuxerMaxMb}MiB');
    await _set('demuxer-readahead-secs', '${t.readaheadSecs}');
    await _set('vd-lavc-threads', '${t.decoderThreads}');
    await _set('vd-lavc-skiploopfilter', t.fastDecode ? 'all' : 'default');
    await _set('vd-lavc-fast', t.fastDecode ? 'yes' : 'no');
    await _set('framedrop', t.framePacingFps <= 30 ? 'decoder' : 'vo');
  }

  Future<void> _setup(AudioFx fx, String uri) async {
    if (_disposed) return;
    if (_native != null) {
      // Volume never goes above 100 % inside mpv; the Audio Studio boost has its own limiter.
      await _set('volume-max', '100');
      if (!audioOnly && await PlayerExtras.deinterlace()) {
        await _set('deinterlace', 'yes');
      }
      if (audioOnly) {
        // Music: ignore cover pictures inside the file, play the sound only.
        await _set('vid', 'no');
        await _set('audio-display', 'no');
      }
      // 5.1 / 7.1 films played on phone speakers: mixing down WITHOUT normalising clips the
      // sound ("torn" / crackling voice). Mix down to stereo and normalise the level.
      await _set('audio-channels', 'stereo');
      await _set('audio-normalize-downmix', 'yes');
      if (software) {
        await _set('hwdec', 'no');
        // (the heavy 'gpu-hq' profile was removed: it starved the audio thread on weak phones)
      } else if (mode == DecodeMode.software) {
        await _set('hwdec', 'no');
      } else if (mode == DecodeMode.hardwarePlus) {
        // HW+: zero-copy MediaCodec first, then copy-back MediaCodec, then any safe decoder.
        await _set('hwdec', 'mediacodec,mediacodec-copy,auto-safe');
      } else if (mode == DecodeMode.hardware) {
        await _set('hwdec', 'auto-safe');
      }
      // Old cinema prints (CAM/TS/AVI): bigger audio buffer, gradual A/V sync and
      // regenerated timestamps stop the sound cutting out and the picture stalling.
      final t =
          await PowerTuner.refresh(); // cached read: no extra wait at start
      if (_disposed) return;
      await _set('audio-buffer', '${t.audioBufferSecs}');
      await _set('autosync', '${PlaybackTuningConstants.mpvAutoSyncMs}');
      await _set('video-sync', 'audio');
      await _set('framedrop', 'vo');
      await _set('demuxer-lavf-o', 'fflags=+genpts+discardcorrupt');
      await _tune(t);
      if (_disposed) return;
      // Network streams only: buffer plan, reconnect and quiet-audio lift (does nothing for local files).
      await StreamTuning.applyMpv(uri, _set, audioFxActive: fx.active);
      if (_disposed) return;
      // Adaptive scaling: re-check heat / battery / memory every 30 s while playing.
      // Decoder settings (threads, loop filter) are set ONCE: changing them while the film
      // plays restarts the decoder and makes the sound stutter. Only buffers and frame
      // dropping are adjusted live, and only when something really changed.
      var lastLive = '${t.demuxerMaxMb}|${t.readaheadSecs}|${t.framePacingFps}';
      _tuneTimer = Timer.periodic(
        const Duration(seconds: PlaybackTuningConstants.mpvRetuneSeconds),
        (_) async {
          if (_disposed) return;
          final n = await PowerTuner.refresh(force: true);
          final sig =
              '${n.demuxerMaxMb}|${n.readaheadSecs}|${n.framePacingFps}';
          if (sig == lastLive) return;
          lastLive = sig;
          await _set('demuxer-max-bytes', '${n.demuxerMaxMb}MiB');
          await _set('demuxer-readahead-secs', '${n.readaheadSecs}');
          await _set('framedrop', n.framePacingFps <= 30 ? 'decoder' : 'vo');
        },
      );
    }
    await applyAudio(fx);
  }

  @override
  Widget get view {
    final mkv.VideoController? vc = _vc;
    if (vc == null) return const SizedBox.shrink();
    return mkv.Video(
      controller: vc,
      controls: (mkv.VideoState state) => const SizedBox.shrink(),
      fit: BoxFit.fill,
    );
  }
  @override
  bool get ready => p.state.duration > Duration.zero;
  @override
  bool get failed => _error;
  @override
  bool get playing => p.state.playing;
  @override
  Duration get position => p.state.position;
  @override
  Duration get duration => p.state.duration;
  @override
  bool get supportsAudioTracks => _native != null;
  @override
  bool get supportsAudioDelay => _native != null;
  @override
  bool get supportsExactFrameStep => _native != null;
  @override
  Future<List<AudioTrackInfo>> audioTracks() async {
    try {
      final cur = p.state.track.audio.id;
      final out = <AudioTrackInfo>[];
      var n = 0;
      for (final t in p.state.tracks.audio) {
        if (t.id == 'auto' || t.id == 'no') continue;
        n++;
        final title = (t.title ?? '').trim();
        final lang = (t.language ?? '').trim();
        final label = [
          if (title.isNotEmpty) title,
          if (lang.isNotEmpty) lang,
        ].join(' - ');
        out.add(
          AudioTrackInfo(
            id: t.id,
            label: label.isEmpty ? 'Track $n' : label,
            selected: t.id == cur,
          ),
        );
      }
      return out;
    } on Object catch (_) {
      return const <AudioTrackInfo>[];
    }
  }

  @override
  Future<void> selectAudioTrack(String id) async {
    try {
      for (final t in p.state.tracks.audio) {
        if (t.id == id) {
          await p.setAudioTrack(t);
          return;
        }
      }
    } on Object catch (caught) {
      ignoredError('player_engine.selectAudioTrack', caught);
    }
  }

  @override
  Future<void> setAudioDelay(double seconds) =>
      _set('audio-delay', seconds.toStringAsFixed(3));
  @override
  bool get supportsEngineScreenshot => _native != null;
  @override
  Future<Uint8List?> screenshot({bool withSubtitles = false}) async {
    final n = _native;
    if (n == null || _disposed) return null;
    final File f = File(
      '${Directory.systemTemp.path}/zeb_shot_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    try {
      await n.command(<String>[
        'screenshot-to-file',
        f.path,
        withSubtitles ? 'subtitles' : 'video',
      ]);
      // The file appears a moment after the command returns.
      for (var i = 0; i < 20; i++) {
        if (await f.exists() && await f.length() > 0) break;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      if (!await f.exists()) return null;
      final Uint8List bytes = await f.readAsBytes();
      return bytes.isEmpty ? null : bytes;
    } on Object catch (_) {
      return null;
    } finally {
      try {
        if (await f.exists()) await f.delete();
      } on Object catch (caught) {
        ignoredError('player_engine.screenshot', caught);
      }
    }
  }

  @override
  bool get supportsChapters => _native != null;
  @override
  Future<List<ChapterInfo>> chapters() async {
    final n = _native;
    if (n == null || _disposed) return const <ChapterInfo>[];
    try {
      final count =
          int.tryParse((await n.getProperty('chapter-list/count')).trim()) ?? 0;
      final out = <ChapterInfo>[];
      for (var i = 0; i < count && i < 500; i++) {
        final title = (await n.getProperty('chapter-list/$i/title')).trim();
        final secs =
            double.tryParse(
              (await n.getProperty('chapter-list/$i/time')).trim(),
            ) ??
            0;
        out.add(
          ChapterInfo(
            title: title.isEmpty ? 'Chapter ${i + 1}' : title,
            start: Duration(milliseconds: (secs * 1000).round()),
          ),
        );
      }
      return out;
    } on Object catch (_) {
      return const <ChapterInfo>[];
    }
  }

  @override
  Future<bool> stepFrame({required bool forward, double fps = 24}) async {
    final n = _native;
    if (n != null && !_disposed) {
      try {
        await n.command(<String>[forward ? 'frame-step' : 'frame-back-step']);
        return true;
      } on Object catch (caught) {
        ignoredError('player_engine.stepFrame', caught);
      }
    }
    return super.stepFrame(forward: forward, fps: fps);
  }

  @override
  bool get supportsAudioFx => true;
  @override
  bool get supportsVideoSharpen => true;
  @override
  bool get supportsVideoDenoise => true;
  @override
  bool get supportsVideoEnhance => true;
  SmartSharpenSettings _sharpenSettings = const SmartSharpenSettings();
  VideoDenoiseSettings _denoiseSettings = const VideoDenoiseSettings();
  VideoDebandingSettings _debandingSettings = const VideoDebandingSettings();
  VideoEnhanceSettings _enhanceSettings = const VideoEnhanceSettings();
  VideoColorSettings _videoColorSettings = const VideoColorSettings();
  bool _compareOriginal = false;
  bool _zebFiltersActive = false;
  bool _rebuilding = false, _rebuildDirty = false;

  bool get _anyZebFilterOn =>
      (_denoiseSettings.enabled && _denoiseSettings.strength > 0) ||
      (_debandingSettings.enabled && _debandingSettings.strength > 0) ||
      _enhanceSettings.enabled ||
      _videoColorSettings.enabled ||
      (_sharpenSettings.enabled && _sharpenSettings.amount > 0);

  /// Rebuilds ZEB-owned filters. Rapid slider changes are coalesced into one
  /// extra rebuild, and nothing is sent to mpv while every effect is OFF.
  Future<bool> _applyZebVideoFilters() async {
    if (_rebuilding) {
      _rebuildDirty = true;
      return true;
    }
    _rebuilding = true;
    var ok = true;
    try {
      do {
        _rebuildDirty = false;
        ok = await _rebuildZebFilters();
      } while (_rebuildDirty && !_disposed);
    } finally {
      _rebuilding = false;
    }
    return ok;
  }

  Future<bool> _rebuildZebFilters() async {
    if (_disposed) return false;
    final n = _native;
    if (n == null) return false;
    final wantOn = !_compareOriginal && _anyZebFilterOn;
    // Zero overhead: no mpv commands when no effect is on and none was added.
    if (!wantOn && !_zebFiltersActive) return true;
    try {
      // Stable order: denoise, deband, enhance (colour), gamma/temperature, sharpen.
      for (final name in const [
        '@zeb-video-denoise',
        '@zeb-video-debanding',
        '@${VideoEnhanceSettings.filterName}',
        '@zeb-video-color',
        '@zeb-smart-sharpen',
      ]) {
        try {
          await n.command(['vf', 'remove', name]);
        } on Object catch (caught) {
          ignoredError('player_engine._rebuildZebFilters', caught);
        }
      }
      _zebFiltersActive = false;
      if (!wantOn) return true;
      if (_denoiseSettings.enabled && _denoiseSettings.strength > 0) {
        await n.command([
          'vf',
          'add',
          '@zeb-video-denoise:${_denoiseSettings.mpvFilter}',
        ]);
        _zebFiltersActive = true;
      }
      if (_debandingSettings.enabled && _debandingSettings.strength > 0) {
        await n.command([
          'vf',
          'add',
          '@zeb-video-debanding:${_debandingSettings.mpvFilter}',
        ]);
        _zebFiltersActive = true;
      }
      if (_enhanceSettings.enabled) {
        final f = _enhanceSettings.toMpvFilter();
        if (f != null && f.isNotEmpty) {
          await n.command([
            'vf',
            'add',
            '@${VideoEnhanceSettings.filterName}:$f',
          ]);
          _zebFiltersActive = true;
        }
      }
      if (_videoColorSettings.enabled) {
        await n.command([
          'vf',
          'add',
          '@zeb-video-color:${_videoColorSettings.mpvFilter}',
        ]);
        _zebFiltersActive = true;
      }
      if (_sharpenSettings.enabled && _sharpenSettings.amount > 0) {
        await n.command([
          'vf',
          'add',
          '@zeb-smart-sharpen:${_sharpenSettings.mpvFilter}',
        ]);
        _zebFiltersActive = true;
      }
      return true;
    } on Object catch (_) {
      return false;
    }
  }

  @override
  Future<bool> applyVideoEnhance(VideoEnhanceSettings settings) async {
    _enhanceSettings = settings;
    return _applyZebVideoFilters();
  }

  @override
  Future<bool> applyVideoSharpen(SmartSharpenSettings settings) async {
    _sharpenSettings = settings;
    return _applyZebVideoFilters();
  }

  @override
  Future<bool> applyVideoDenoise(VideoDenoiseSettings settings) async {
    _denoiseSettings = settings;
    return _applyZebVideoFilters();
  }

  @override
  bool get supportsVideoDebanding => true;

  @override
  Future<bool> applyVideoDebanding(VideoDebandingSettings settings) async {
    _debandingSettings = settings;
    return _applyZebVideoFilters();
  }

  @override
  bool get supportsVideoColor => true;

  @override
  Future<bool> applyVideoColor(VideoColorSettings settings) async {
    _videoColorSettings = settings;
    return _applyZebVideoFilters();
  }

  @override
  Future<bool> setVideoEnhancementCompare(bool original) async {
    _compareOriginal = original;
    return _applyZebVideoFilters();
  }

  @override
  Future<void> setPlaying(bool v) => v ? p.play() : p.pause();
  @override
  Future<void> seek(Duration to) => p.seek(to);
  @override
  Future<void> setSpeed(double s) => p.setRate(s);
  @override
  Future<void> setVolume(double v) async {
    try {
      await p.setVolume(v.clamp(0.0, 1.0) * 100);
    } on Object catch (caught) {
      ignoredError('player_engine.setVolume', caught);
    }
  }

  @override
  Future<void> applyAudio(AudioFx fx) async {
    if (_disposed) return;
    try {
      final n = _native;
      if (n == null) return;
      await n.setProperty('af', fx.filter);
      // The gain (up to 400 %) is inside the filter chain, before the limiter; mpv's own
      // volume stays at 100 so nothing is amplified AFTER the limiter.
      await n.setProperty('volume', '100');
    } on Object catch (caught) {
      ignoredError('player_engine.applyAudio', caught);
    }
  }

  @override
  Future<void> setEmbeddedSubtitles(bool on) async {
    if (_disposed) return;
    try {
      await _native?.setProperty('sub-visibility', on ? 'yes' : 'no');
    } on Object catch (caught) {
      ignoredError('player_engine.setEmbeddedSubtitles', caught);
    }
  }

  @override
  Future<void> applyPowerTuning() async {
    if (_disposed) return;
    await _tune(PowerTuner.last);
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _tuneTimer?.cancel();
    await _errorSubscription.cancel();
    await p.dispose();
  }
}

/// Engines implemented in Kotlin / native code (Android MediaPlayer, zebff,
/// system). One native player at a time; video arrives as a Flutter texture.
class _Native extends PlayerEngine {
  _Native(this.name, Video v) {
    unawaited(_open(v.uri));
  }
  static const _ch = MethodChannel('zeb/native_engine');

  /// Android keeps ONE native player. Only the object that created the current one may
  /// control or release it; otherwise disposing the previous song would silence the new one.
  static _Native? _owner;
  bool get _mine => identical(_owner, this);

  final String name;
  int? _id;
  Map<dynamic, dynamic> _s = {};
  bool _error = false,
      _closed = false,
      _disposed = false,
      _nativeDisposed = false;

  Future<void> _open(String uri) async {
    try {
      _owner = this;
      _id = await _ch.invokeMethod<int>('create', {'engine': name, 'uri': uri});
      if (_closed) {
        await _disposeNativeOnce();
        return;
      }
      while (!_closed && _mine) {
        final next = await _ch.invokeMethod<Map<dynamic, dynamic>>('state');
        if (!_mine) break;
        _s = next ?? {};
        await Future.delayed(
          const Duration(
            milliseconds: PlaybackTuningConstants.nativeStatePollMs,
          ),
        );
      }
    } on Object catch (_) {
      _error = true;
    }
  }

  @override
  Widget get view => _id == null ? const SizedBox() : Texture(textureId: _id!);
  @override
  bool get ready => _s['ready'] == true;
  @override
  bool get failed => _error || _s['error'] == true;
  @override
  bool get playing => _s['playing'] == true;
  @override
  Duration get position =>
      Duration(milliseconds: (_s['position'] as num?)?.toInt() ?? 0);
  @override
  Duration get duration =>
      Duration(milliseconds: (_s['duration'] as num?)?.toInt() ?? 0);
  @override
  Future<void> setPlaying(bool p) async {
    if (_mine) await _ch.invokeMethod(p ? 'play' : 'pause');
  }

  @override
  Future<void> seek(Duration to) async {
    if (_mine) await _ch.invokeMethod('seek', {'ms': to.inMilliseconds});
  }

  @override
  Future<void> setSpeed(double s) async {
    if (_mine) await _ch.invokeMethod('speed', {'speed': s});
  }

  @override
  Future<void> setVolume(double v) async {
    if (!_mine) return;
    try {
      await _ch.invokeMethod('volume', {'volume': v});
    } on Object catch (caught) {
      ignoredError('player_engine.setVolume', caught);
    }
  }

  @override
  bool get supportsNativeGain => name == 'zebff' || name == 'system';
  @override
  Future<void> setNativeGain(double db) async {
    if (_closed || _disposed || !_mine) return;
    try {
      await _ch.invokeMethod('loudness', {'db': db});
    } on Object catch (caught) {
      ignoredError('player_engine.setNativeGain', caught);
    }
  }

  Future<void> _disposeNativeOnce() async {
    if (_nativeDisposed || _id == null || !_mine) return;
    _nativeDisposed = true;
    _owner = null;
    try {
      await _ch.invokeMethod('dispose');
    } on Object catch (caught) {
      ignoredError('player_engine._disposeNativeOnce', caught);
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _closed = true;
    await _disposeNativeOnce();
  }
}
