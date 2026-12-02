import 'buffer_policy.dart';
import 'stream_audio_policy.dart';
import 'stream_registry.dart';

/// One call the libmpv engine makes after its own set-up. For a local file it does nothing.
class StreamTuning {
  StreamTuning._();

  /// [set] is the engine's own "set one mpv property" helper (it already ignores unknown ones).
  static Future<void> applyMpv(
    String uri,
    Future<void> Function(String name, String value) set, {
    bool audioFxActive = false,
    QuietBoost boost = QuietBoost.gentle,
  }) async {
    if (!StreamRegistry.isNetwork(uri)) return;
    final plan = StreamRegistry.planFor(uri);
    if (plan != null) {
      for (final e in BufferPolicy.mpvOptions(plan).entries) {
        await set(e.key, e.value);
      }
    }
    if (!audioFxActive) {
      final f = StreamAudioPolicy.mpvFilter(boost);
      if (f != null) await set('af', f);
    }
  }
}
