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

/// All playback engines. Users never see this list: ZebEngine (see
/// zeb_engine.dart), backed by AutoEngine's analysis, picks one.
/// zebff = ZEB's own Media3 + FFmpeg engine (hardware video, FFmpeg audio for AC3/E-AC3/DTS/TrueHD).
/// gstreamer = GStreamer playbin pipeline (live/network streams RTSP/RTMP/UDP/SRT/HLS/DASH,
/// odd files, independent last-resort engine; offline and online). Present only when the
/// GStreamer module was built into the app (see tool/build_gstreamer_ext.sh).
enum EngineKind { media3, libvlc, ffmpeg, mpv, zebff, system, gstreamer }

class Video {
  Video(Map m)
      : name = m['name'] ?? '',
        uri = m['uri'],
        path = m['path'] ?? '',
        durationMs = int.tryParse('${m['duration'] ?? ''}') ?? 0,
        size = int.tryParse('${m['size'] ?? ''}') ?? 0,
        bucket = '${m['bucket'] ?? ''}';
  final String name, uri, path;

  /// Length in milliseconds and size in bytes (0 when Android does not know).
  final int durationMs, size;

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
    final ext = RegExp(r'\.(mp4|mkv|avi|mov|webm|3gp|flv|ts|m4v|mpg|mpeg|wmv)$', caseSensitive: false);
    while (ext.hasMatch(t)) { t = t.replaceFirst(ext, ''); }
    t = t.replaceAll('_', ' ').replaceAll(RegExp(r' {2,}'), ' ').trim();
    return t.isEmpty ? name : t;
  }
}

/// Every engine draws into the box it is given (it fills its constraints);
/// the player screen decides the shape (fit / fill / 16:9 / reel).
abstract class PlayerEngine {
  static PlayerEngine create(EngineKind k, Video v, AudioFx fx) => switch (k) {
        EngineKind.media3 => _Media3(v),
        EngineKind.libvlc => _Vlc(v),
        EngineKind.ffmpeg => _MediaKit(v, software: false, fx: fx),
        EngineKind.mpv => _MediaKit(v, software: true, fx: fx),
        EngineKind.zebff => _Native('zebff', v),
        EngineKind.system => _Native('system', v),
        EngineKind.gstreamer => _Native('gstreamer', v),
      };

  /// Native engines that are really present in this build (checked at run time).
  static Future<Set<EngineKind>> available() async {
    final out = <EngineKind>{EngineKind.media3, EngineKind.libvlc, EngineKind.ffmpeg, EngineKind.mpv};
    try {
      final names = await const MethodChannel('zeb/native_engine').invokeListMethod<String>('available') ?? [];
      for (final k in EngineKind.values) {
        if (names.contains(k.name)) out.add(k);
      }
    } catch (_) {}
    return out;
  }

  Widget get view;
  bool get ready;
  bool get failed;
  bool get playing;
  Duration get position;
  Duration get duration;
  bool get supportsAudioFx => false;
  Future<void> setPlaying(bool play);
  Future<void> seek(Duration to);
  Future<void> setSpeed(double speed) async {}
  Future<void> applyAudio(AudioFx fx) async {}
  Future<void> setEmbeddedSubtitles(bool on) async {}
  Future<void> applyPowerTuning() async {}
  Future<void> dispose();
}

class _Media3 extends PlayerEngine {
  _Media3(Video v) : c = VideoPlayerController.contentUri(Uri.parse(v.uri)) {
    c.initialize().then((_) async { if (!_disposed) await c.play(); }).catchError((Object _) { if (!_disposed) _error = true; });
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
  Future<void> dispose() async { if (_disposed) return; _disposed = true; await c.dispose(); }
}

class _Vlc extends PlayerEngine {
  // Caching + relaxed clock settings keep audio from cutting out on old cinema-print
  // files with broken timestamps. Values come from PowerTuner (RAM / battery / heat).
  _Vlc(Video v)
      : c = VlcPlayerController.file(File(v.path),
            autoPlay: true,
            options: VlcPlayerOptions(
              advanced: VlcAdvancedOptions([
                ':file-caching=${PowerTuner.last.vlcCachingMs}',
                ':clock-jitter=${PlaybackTuningConstants.legacyVlcClockJitterMs}',
                ':clock-synchro=${PlaybackTuningConstants.legacyVlcClockSyncMode}',
                if (PowerTuner.last.fastDecode) ':avcodec-skiploopfilter=${PlaybackTuningConstants.legacySkipLoopFilter}',
                if (PowerTuner.last.decoderThreads > 0) ':avcodec-threads=${PowerTuner.last.decoderThreads}',
              ]),
            ));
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
  Future<void> setSpeed(double s) async { await c.setPlaybackSpeed(s); }
  @override
  Future<void> setEmbeddedSubtitles(bool on) async {
    try { await c.setSpuTrack(on ? 0 : -1); } catch (_) {}
  }
  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    if (c.value.isInitialized) { try { await c.stop(); } catch (_) {} }
    await c.dispose();
  }
}

/// libmpv through media_kit. [software] = the "mpv" profile: software decoding
/// with mpv's high-quality scaling, used when hardware decoders misbehave.
class _MediaKit extends PlayerEngine {
  _MediaKit(Video v, {required this.software, required AudioFx fx}) {
    p = mk.Player();
    _vc = mkv.VideoController(p,
        configuration: mkv.VideoControllerConfiguration(enableHardwareAcceleration: !software));
    _errorSubscription = p.stream.error.listen((_) { if (!ready && !_disposed) _error = true; });
    _setup(fx).then((_) async { if (!_disposed) await p.open(mk.Media(v.uri)); }).catchError((Object _) { if (!_disposed) _error = true; });
  }
  final bool software;
  late final mk.Player p;
  late final mkv.VideoController _vc;
  bool _error = false, _disposed = false;
  late final StreamSubscription<dynamic> _errorSubscription;

  mk.NativePlayer? get _native => p.platform is mk.NativePlayer ? p.platform as mk.NativePlayer : null;

  Timer? _tuneTimer;

  Future<void> _set(String k, String v) async {
    if (_disposed) return;
    try { await _native?.setProperty(k, v); } catch (_) {}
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

  Future<void> _setup(AudioFx fx) async {
    if (_disposed) return;
    if (_native != null) {
      await _set('volume-max', '200');
      if (software) {
        await _set('hwdec', 'no');
        await _set('profile', 'gpu-hq');
      }
      // Old cinema prints (CAM/TS/AVI): bigger audio buffer, gradual A/V sync and
      // regenerated timestamps stop the sound cutting out and the picture stalling.
      final t = await PowerTuner.refresh(force: true);
      if (_disposed) return;
      await _set('audio-buffer', '${t.audioBufferSecs}');
      await _set('autosync', '${PlaybackTuningConstants.mpvAutoSyncMs}');
      await _set('video-sync', 'audio');
      await _set('framedrop', 'vo');
      await _set('demuxer-lavf-o', 'fflags=+genpts+discardcorrupt');
      await _tune(t);
      if (_disposed) return;
      // Adaptive scaling: re-check heat / battery / memory every 30 s while playing.
      _tuneTimer = Timer.periodic(Duration(seconds: PlaybackTuningConstants.mpvRetuneSeconds), (_) async {
        if (_disposed) return;
        await _tune(await PowerTuner.refresh(force: true));
      });
    }
    await applyAudio(fx);
  }

  @override
  Widget get view => mkv.Video(controller: _vc, controls: mkv.NoVideoControls, fit: BoxFit.fill);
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
  bool get supportsAudioFx => true;
  @override
  Future<void> setPlaying(bool v) => v ? p.play() : p.pause();
  @override
  Future<void> seek(Duration to) => p.seek(to);
  @override
  Future<void> setSpeed(double s) => p.setRate(s);
  @override
  Future<void> applyAudio(AudioFx fx) async {
    if (_disposed) return;
    try {
      final n = _native;
      if (n == null) return;
      await n.setProperty('af', fx.filter);
      await n.setProperty('volume', fx.boost.toString());
    } catch (_) {}
  }
  @override
  Future<void> setEmbeddedSubtitles(bool on) async {
    if (_disposed) return;
    try { await _native?.setProperty('sub-visibility', on ? 'yes' : 'no'); } catch (_) {}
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
/// GStreamer). One native player at a time; video arrives as a Flutter texture.
class _Native extends PlayerEngine {
  _Native(this.name, Video v) { _open(v.uri); }
  static const _ch = MethodChannel('zeb/native_engine');
  final String name;
  int? _id;
  Map _s = {};
  bool _error = false, _closed = false, _disposed = false, _nativeDisposed = false;

  Future<void> _open(String uri) async {
    try {
      _id = await _ch.invokeMethod<int>('create', {'engine': name, 'uri': uri});
      if (_closed) { await _disposeNativeOnce(); return; }
      while (!_closed) {
        _s = await _ch.invokeMethod<Map>('state') ?? {};
        await Future.delayed(Duration(milliseconds: PlaybackTuningConstants.nativeStatePollMs));
      }
    } catch (_) { _error = true; }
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
  Duration get position => Duration(milliseconds: (_s['position'] as num?)?.toInt() ?? 0);
  @override
  Duration get duration => Duration(milliseconds: (_s['duration'] as num?)?.toInt() ?? 0);
  @override
  Future<void> setPlaying(bool p) => _ch.invokeMethod(p ? 'play' : 'pause');
  @override
  Future<void> seek(Duration to) => _ch.invokeMethod('seek', {'ms': to.inMilliseconds});
  @override
  Future<void> setSpeed(double s) => _ch.invokeMethod('speed', {'speed': s});
  Future<void> _disposeNativeOnce() async {
    if (_nativeDisposed || _id == null) return;
    _nativeDisposed = true;
    try { await _ch.invokeMethod('dispose'); } catch (_) {}
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _closed = true;
    await _disposeNativeOnce();
  }
}
