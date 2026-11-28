import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:video_player/video_player.dart';
import 'audio_fx.dart';

/// All playback engines. Users never see this list: ZebEngine (see
/// zeb_engine.dart), backed by AutoEngine's analysis, picks one.
/// zebff = ZEB's own Media3 + FFmpeg engine (hardware video, FFmpeg audio for AC3/E-AC3/DTS/TrueHD).
enum EngineKind { media3, libvlc, ffmpeg, mpv, zebff, ijk, system, vitamio, gstreamer }

class Video {
  Video(Map m) : name = m['name'] ?? '', uri = m['uri'], path = m['path'] ?? '';
  final String name, uri, path;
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
        EngineKind.ijk => _Native('ijk', v),
        EngineKind.vitamio => _Native('vitamio', v),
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
  Future<void> dispose();
}

class _Media3 extends PlayerEngine {
  _Media3(Video v) : c = VideoPlayerController.contentUri(Uri.parse(v.uri)) {
    c.initialize().then((_) => c.play()).catchError((_) { _error = true; });
  }
  final VideoPlayerController c;
  bool _error = false;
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
  Future<void> dispose() => c.dispose();
}

class _Vlc extends PlayerEngine {
  _Vlc(Video v) : c = VlcPlayerController.file(File(v.path), autoPlay: true);
  final VlcPlayerController c;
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
    if (c.value.isInitialized) await c.stop();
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
    p.stream.error.listen((_) { if (!ready) _error = true; });
    _setup(fx).then((_) => p.open(mk.Media(v.uri)));
  }
  final bool software;
  late final mk.Player p;
  late final mkv.VideoController _vc;
  bool _error = false;

  mk.NativePlayer? get _native => p.platform is mk.NativePlayer ? p.platform as mk.NativePlayer : null;

  Future<void> _setup(AudioFx fx) async {
    try {
      final n = _native;
      if (n == null) return;
      await n.setProperty('volume-max', '200');
      if (software) {
        await n.setProperty('hwdec', 'no');
        await n.setProperty('profile', 'gpu-hq');
      }
    } catch (_) {}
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
    try {
      final n = _native;
      if (n == null) return;
      await n.setProperty('af', fx.filter);
      await n.setProperty('volume', fx.boost.toString());
    } catch (_) {}
  }
  @override
  Future<void> setEmbeddedSubtitles(bool on) async {
    try { await _native?.setProperty('sub-visibility', on ? 'yes' : 'no'); } catch (_) {}
  }
  @override
  Future<void> dispose() => p.dispose();
}

/// Engines implemented in Kotlin (Android MediaPlayer, IjkPlayer, Vitamio, zebff,
/// GStreamer). One native player at a time; video arrives as a Flutter texture.
class _Native extends PlayerEngine {
  _Native(this.name, Video v) { _open(v.uri); }
  static const _ch = MethodChannel('zeb/native_engine');
  final String name;
  int? _id;
  Map _s = {};
  bool _error = false, _closed = false;

  Future<void> _open(String uri) async {
    try {
      _id = await _ch.invokeMethod<int>('create', {'engine': name, 'uri': uri});
      while (!_closed) {
        _s = await _ch.invokeMethod<Map>('state') ?? {};
        await Future.delayed(const Duration(milliseconds: 400));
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
  @override
  Future<void> dispose() { _closed = true; return _ch.invokeMethod('dispose'); }
}
