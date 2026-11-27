import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_vlc_player/flutter_vlc_player.dart';
import 'package:media_kit/media_kit.dart' as mk;
import 'package:media_kit_video/media_kit_video.dart' as mkv;
import 'package:video_player/video_player.dart';

enum EngineKind {
  media3('Media3 (ExoPlayer)'),
  libvlc('libVLC'),
  ffmpeg('FFmpeg (media_kit)'),
  system('Android MediaPlayer');

  const EngineKind(this.label);
  final String label;
}

class Video {
  Video(Map m) : name = m['name'] ?? '', uri = m['uri'], path = m['path'] ?? '';
  final String name, uri, path;
}

abstract class PlayerEngine {
  static PlayerEngine create(EngineKind k, Video v) => switch (k) {
        EngineKind.media3 => _Media3(v),
        EngineKind.libvlc => _Vlc(v),
        EngineKind.ffmpeg => _Ffmpeg(v),
        EngineKind.system => _System(v),
      };
  Widget get view;
  bool get ready;
  bool get failed;
  bool get playing;
  Duration get position;
  Duration get duration;
  Future<void> setPlaying(bool play);
  Future<void> seek(Duration to);
  Future<void> dispose();
}

class _Media3 extends PlayerEngine {
  _Media3(Video v) : c = VideoPlayerController.contentUri(Uri.parse(v.uri)) {
    c.initialize().then((_) => c.play()).catchError((_) { _error = true; });
  }
  final VideoPlayerController c;
  bool _error = false;
  Widget get view => Center(child: AspectRatio(aspectRatio: c.value.aspectRatio, child: VideoPlayer(c)));
  bool get ready => c.value.isInitialized;
  bool get failed => _error || c.value.hasError;
  bool get playing => c.value.isPlaying;
  Duration get position => c.value.position;
  Duration get duration => c.value.duration;
  Future<void> setPlaying(bool p) => p ? c.play() : c.pause();
  Future<void> seek(Duration to) => c.seekTo(to);
  Future<void> dispose() => c.dispose();
}

class _Vlc extends PlayerEngine {
  _Vlc(Video v) : c = VlcPlayerController.file(File(v.path), autoPlay: true);
  final VlcPlayerController c;
  Widget get view => Center(child: VlcPlayer(controller: c, aspectRatio: 16 / 9));
  bool get ready => c.value.isInitialized && c.value.duration > Duration.zero;
  bool get failed => c.value.hasError;
  bool get playing => c.value.isPlaying;
  Duration get position => c.value.position;
  Duration get duration => c.value.duration;
  Future<void> setPlaying(bool p) => p ? c.play() : c.pause();
  Future<void> seek(Duration to) => c.seekTo(to);
  Future<void> dispose() async {
    if (c.value.isInitialized) await c.stop();
    await c.dispose();
  }
}

class _Ffmpeg extends PlayerEngine {
  _Ffmpeg(Video v) {
    _vc = mkv.VideoController(p);
    p.stream.error.listen((_) { if (!ready) _error = true; });
    p.open(mk.Media(v.uri));
  }
  final p = mk.Player();
  late final mkv.VideoController _vc;
  bool _error = false;
  Widget get view => mkv.Video(controller: _vc, controls: mkv.NoVideoControls);
  bool get ready => p.state.duration > Duration.zero;
  bool get failed => _error;
  bool get playing => p.state.playing;
  Duration get position => p.state.position;
  Duration get duration => p.state.duration;
  Future<void> setPlaying(bool v) => v ? p.play() : p.pause();
  Future<void> seek(Duration to) => p.seek(to);
  Future<void> dispose() => p.dispose();
}

/// Fourth engine: Android's built-in MediaPlayer (adds no APK size).
class _System extends PlayerEngine {
  _System(Video v) { _open(v.uri); }
  static const _ch = MethodChannel('zeb/system_player');
  int? _id;
  Map _s = {};
  bool _error = false, _closed = false;

  Future<void> _open(String uri) async {
    try {
      _id = await _ch.invokeMethod<int>('create', {'uri': uri});
      while (!_closed) {
        _s = await _ch.invokeMethod<Map>('state') ?? {};
        await Future.delayed(const Duration(milliseconds: 400));
      }
    } catch (_) { _error = true; }
  }

  Widget get view => _id == null
      ? const SizedBox()
      : Center(child: AspectRatio(aspectRatio: (_s['aspect'] as num?)?.toDouble() ?? 16 / 9, child: Texture(textureId: _id!)));
  bool get ready => _s['ready'] == true;
  bool get failed => _error || _s['error'] == true;
  bool get playing => _s['playing'] == true;
  Duration get position => Duration(milliseconds: _s['position'] ?? 0);
  Duration get duration => Duration(milliseconds: _s['duration'] ?? 0);
  Future<void> setPlaying(bool p) => _ch.invokeMethod(p ? 'play' : 'pause');
  Future<void> seek(Duration to) => _ch.invokeMethod('seek', {'ms': to.inMilliseconds});
  Future<void> dispose() { _closed = true; return _ch.invokeMethod('dispose'); }
}
