import '../../engines/player_engine.dart';
import 'engine_lab.dart';
import 'stream_registry.dart';

/// The only three calls the existing engine / player code needs. All of them do nothing
/// for a normal local file, so local playback is untouched.
class StreamPlanHook {
  StreamPlanHook._();

  /// Call at the end of ZebEngine.plan (before DecodePref.apply).
  static Future<List<EngineKind>> apply(
    String uri,
    List<EngineKind> order, {
    bool audioFxActive = false,
  }) async {
    final s = StreamRegistry.lookup(uri);
    if (s == null) return order;
    try {
      return await EngineLab.order(
        s,
        StreamRegistry.probeFor(uri),
        order,
        audioFxActive: audioFxActive,
      );
    } on Object catch (_) {
      return order;
    }
  }

  /// Call where the player screen already calls ZebEngine.remember(...).
  static Future<void> recordStarted(
    String uri,
    EngineKind kind, {
    int startMs = 0,
    int stalls = 0,
  }) async {
    if (StreamRegistry.lookup(uri) == null) return;
    await EngineLab.record(
      Uri.parse(uri),
      kind,
      EngineOutcome(started: true, startMs: startMs, stalls: stalls),
    );
  }

  /// Call where the player screen already calls ZebEngine.markBad(...).
  static Future<void> recordFailed(String uri, EngineKind kind) async {
    if (StreamRegistry.lookup(uri) == null) return;
    await EngineLab.record(
      Uri.parse(uri),
      kind,
      const EngineOutcome(started: false),
    );
  }
}
