import 'dart:async';
import '../../engines/player_engine.dart';
import '../cast/cast_controller.dart';
import 'stream_registry.dart';

/// When a Chromecast / Android TV is already connected and the person opens a stream on the
/// phone, the stream is sent to the TV by itself, the way the Cast button would send any
/// normal video. The phone player is then paused (the TV plays, the phone is the remote).
///
/// Only web streams can be cast: the TV fetches the link itself. rtsp / rtmp / udp links and
/// links that need special headers cannot, so they simply keep playing on the phone.
class StreamCast {
  StreamCast._();

  static final Set<String> _handled = {};

  static bool castable(String uri) {
    final u = uri.toLowerCase();
    final web =
        u.startsWith('http://') ||
        u.startsWith(
          'https://',
        ); // zeb-ignore: only checks the prefix, opens nothing
    return web && StreamRegistry.headersFor(uri).isEmpty;
  }

  /// Can this TV play this kind of web stream (HLS / DASH)? [tvContainers] is what the TV reports it can
  /// play ("hls", "dash", "mp4" ...). Not known (null / empty) = allowed, so nothing is blocked by guessing.
  /// When this says false the stream is NOT sent: it stays on the phone (or goes through the TV browser link).
  static bool tvCanPlay(String uri, {Set<String>? tvContainers}) {
    if (tvContainers == null || tvContainers.isEmpty) return true;
    final path = (Uri.tryParse(uri)?.path ?? '').toLowerCase();
    if (path.contains('.m3u8')) return tvContainers.contains('hls');
    if (path.contains('.mpd')) return tvContainers.contains('dash');
    return true;
  }

  static Set<String>? _containersFor(CastController cast) {
    final d = cast.device;
    if (d == null) return null;
    final plainDlna = d.dlna && !d.kodi && !d.roku && !d.browser;
    return plainDlna ? const <String>{'mp4', 'mp3'} : null;
  }

  /// Called from the player's regular tick (every ~500 ms). Does nothing for local files.
  static void autoHandoff(Video v, PlayerEngine engine, Duration pos) {
    if (StreamRegistry.lookup(v.uri) == null)
      return; // not a stream opened by the streaming module
    final cast = CastController.instance;
    if (!cast.connected) {
      _handled.remove(v.uri); // a later connection may hand off again
      return;
    }
    if (_handled.contains(v.uri)) return;
    // Only right after the stream started. Connecting in the middle of playback is the person's
    // own action through the Cast button, which already does the same thing.
    if (!engine.playing || pos < const Duration(milliseconds: 800)) return;
    _handled.add(v.uri);
    if (pos > const Duration(seconds: 15) || !castable(v.uri)) return;
    // A plain DLNA TV usually cannot play HLS / DASH: the stream then stays on the phone instead of
    // being sent to a TV that would show a black screen. Other TV kinds report nothing, so nothing is blocked.
    if (!tvCanPlay(v.uri, tvContainers: _containersFor(cast))) return;
    unawaited(() async {
      final ok = await cast.loadVideo(v, start: pos);
      if (ok) await engine.setPlaying(false);
    }());
  }
}
