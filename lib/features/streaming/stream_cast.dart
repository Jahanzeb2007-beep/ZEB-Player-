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
    final web = u.startsWith('http://') || u.startsWith('https://');
    return web && StreamRegistry.headersFor(uri).isEmpty;
  }

  /// Called from the player's regular tick (every ~500 ms). Does nothing for local files.
  static void autoHandoff(Video v, PlayerEngine engine, Duration pos) {
    if (StreamRegistry.lookup(v.uri) == null) return; // not a stream opened by the streaming module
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
    () async {
      final ok = await cast.loadVideo(v, start: pos);
      if (ok) await engine.setPlaying(false);
    }();
  }
}
