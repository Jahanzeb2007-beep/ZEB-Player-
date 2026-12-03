import 'buffer_policy.dart';
import 'stream_models.dart';
import 'stream_prober.dart';

/// Remembers, per link, the headers and buffer plan chosen by the streaming module so the
/// playback engines (which only receive a plain uri string) can pick them up.
class StreamRegistry {
  StreamRegistry._();

  static final Map<String, StreamSource> _sources = {};
  static final Map<String, BufferPlan> _plans = {};
  static final Map<String, ProbeResult> _probes = {};

  static void register(StreamSource s, {BufferPlan? plan, ProbeResult? probe}) {
    _sources[s.url] = s;
    if (plan != null) _plans[s.url] = plan;
    if (probe != null) _probes[s.url] = probe;
  }

  static ProbeResult? probeFor(String uri) => _probes[uri];

  static StreamSource? lookup(String uri) => _sources[uri];
  static Map<String, String> headersFor(String uri) =>
      _sources[uri]?.headers ?? const {};
  static BufferPlan? planFor(String uri) => _plans[uri];

  /// True for http(s), rtsp, rtmp ... but not for local files / content:// uris.
  static bool isNetwork(String uri) {
    final u = uri.trim().toLowerCase();
    if (u.startsWith('file://') || u.startsWith('content://')) return false;
    return RegExp(r'^[a-z][a-z0-9+.\-]*://').hasMatch(u);
  }

  /// Extra libVLC options (":key=value") for this link: headers, reconnect and caching.
  static List<String> vlcOptionsFor(String uri) {
    final out = <String>[];
    final h = headersFor(uri);
    h.forEach((k, v) {
      final key = k.toLowerCase();
      if (key == 'user-agent') out.add(':http-user-agent=$v');
      if (key == 'referer') out.add(':http-referrer=$v');
    });
    final plan = planFor(uri);
    if (plan != null) out.addAll(BufferPolicy.vlcOptions(plan));
    return out;
  }
}
