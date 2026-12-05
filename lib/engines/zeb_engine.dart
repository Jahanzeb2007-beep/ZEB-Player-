import 'package:shared_preferences/shared_preferences.dart';

import '../core/power/power_tuner.dart';
import 'auto_loud.dart';
import '../data/app_databases.dart';
import '../data/db/media_key.dart';
import 'audio_fx.dart';
import 'auto_engine.dart';
import 'decode_mode.dart';
import 'player_engine.dart';
import '../features/streaming/stream_plan_hook.dart';

/// ZebEngine is the single entry point the rest of the app talks to for
/// playback. From the outside it looks like one engine: give it a video,
/// it analyzes, orders and opens the right decoder, and swaps silently on
/// failure. Nothing above this class ever imports Media3, libVLC or
/// media_kit directly any more - [PlayerScreen] only talks to [ZebEngine].
///
/// Honest about what it is: ZebEngine does NOT replace Media3 (ExoPlayer),
/// libVLC or FFmpeg (media_kit) with new decoders written from scratch.
/// Writing a from-scratch decoder that matches years of codec work in those
/// libraries is not realistic for this project, and pretending otherwise
/// would only produce an app that silently plays fewer formats. Instead
/// ZebEngine is the router/brain: it owns the engine list, the low-RAM
/// aware (RAM, battery, heat) ordering below, the learned per-video memory (via [AutoEngine])
/// and the single-point-of-failure switch-over, so every engine underneath
/// behaves, from the UI's point of view, like parts of one engine.
class ZebEngine {
  ZebEngine._();

  /// Builds the engine order for a video. Thin wrapper over [AutoEngine.plan]
  /// that, on a device with 2 GB RAM or less, moves the lightest working
  /// engine (Media3, which uses the phone's own hardware decoder and keeps
  /// the smallest Dart/Flutter buffer footprint) ahead of the heavier
  /// software engines (FFmpeg/mpv), unless the file actually needs software
  /// decoding (soft audio codecs, Audio Studio effects, legacy formats) -
  /// AutoEngine's own reasons for that still come first.
  static Future<List<EngineKind>> plan(
    Video v,
    VideoProfile p,
    AudioFx fx, {
    bool videoFilters = false,
  }) async {
    // The independent lookups start together (file key, phone state, decode choice), so the
    // video does not wait for them one by one.
    final keyFuture = MediaKey.forFile(v.path.isNotEmpty ? v.path : v.uri);
    final tuningFuture = PowerTuner.refresh(force: true);
    final modeFuture = DecodePref.load();
    var order = await AutoEngine.plan(v, p, fx);
    // Power tuning: on a weak, hot, low-battery or battery-saver phone, hardware
    // decoding (Media3) goes first unless the file needs a software engine.
    final tuning = await tuningFuture;
    if (tuning.preferLightEngine && order.contains(EngineKind.media3)) {
      final forcesHeavy =
          fx.active ||
          videoFilters ||
          AutoEngine.needsSoftAudio(p.audioMime) ||
          AutoEngine.isLiveStream(v.uri);
      if (!forcesHeavy) {
        order = [
          EngineKind.media3,
          ...order.where((k) => k != EngineKind.media3),
        ];
      }
    }
    order = await _applyEngineMemory(order, v, p, keyFuture);
    // Audio Studio effects only exist on the libmpv engines. "Worked before" memory must not
    // push Media3 in front of them, or the effects would silently not be heard.
    // The same goes for the Advanced Video effects the user turned on (sharpen, denoise ...):
    // only the libmpv engines can draw them, so those engines go first.
    if (fx.active || videoFilters) {
      const fxEngines = [EngineKind.ffmpeg, EngineKind.mpv];
      order = [
        ...order.where(fxEngines.contains),
        ...order.where((k) => !fxEngines.contains(k)),
      ];
    }
    order = await _ownNativeFirst(order, v, fx, videoFilters: videoFilters);
    // Network streams: the stream engine lab may re-order the engines. No effect on local files.
    order = await StreamPlanHook.apply(
      v.uri,
      order,
      audioFxActive: fx.active || videoFilters,
    );
    // The user's HW / SW choice comes last, so it wins over what was learned before.
    final mode = await modeFuture;
    return DecodePref.apply(
      order,
      mode,
      softAudio: AutoEngine.needsSoftAudio(p.audioMime),
      liveStream: AutoEngine.isLiveStream(v.uri),
      fxActive: fx.active || videoFilters,
    );
  }

  /// Auto Loud needs an engine whose sound the app can lift cleanly. ZEB's own Media3 + FFmpeg engine
  /// (zebff) is the same hardware decoder as Media3 (same battery, same heat) but it lets the app add
  /// clean gain behind a peak limiter, so it is tried right BEFORE plain Media3. Nothing else moves:
  /// legacy formats, live streams, Audio Studio effects and a file where zebff failed before keep
  /// their order, and a failure of zebff still falls through to the next engine.
  static Future<List<EngineKind>> _ownNativeFirst(
    List<EngineKind> order,
    Video v,
    AudioFx fx, {
    bool videoFilters = false,
  }) async {
    try {
      if (fx.active || videoFilters || AutoEngine.isLiveStream(v.uri))
        return order;
      if (!await AutoLoud.isOn()) return order;
      final zi = order.indexOf(EngineKind.zebff),
          mi = order.indexOf(EngineKind.media3);
      if (zi < 0 || mi < 0 || zi < mi) return order;
      final prefs = await SharedPreferences.getInstance();
      final bad = prefs.getStringList('autobad:${v.uri}') ?? const <String>[];
      if (bad.contains(EngineKind.zebff.name)) return order;
      final out = order.where((k) => k != EngineKind.zebff).toList();
      out.insert(out.indexOf(EngineKind.media3), EngineKind.zebff);
      return out;
    } on Object catch (_) {
      return order;
    }
  }

  /// Engine memory (User Data database): engines that worked for this file or this codec mix
  /// go first, engines that failed more often than they worked go last. It only reorders the
  /// list AutoEngine already approved, and it never throws.
  static Future<List<EngineKind>> _applyEngineMemory(
    List<EngineKind> order,
    Video v,
    VideoProfile p,
    Future<String> keyFuture,
  ) async {
    try {
      final user = AppDatabases.instance.user;
      final key = await keyFuture;
      final sig = '${p.videoMime}|${p.audioMime}|${p.container}';
      final good = <String>[
        ...await user.goodEngines('file', key),
        ...await user.goodEngines('codec', sig),
      ];
      final bad = {
        ...await user.badEngines('file', key),
        ...await user.badEngines('codec', sig),
      };
      if (good.isEmpty && bad.isEmpty) return order;
      final first = <EngineKind>[];
      for (final name in good) {
        for (final k in order) {
          if (k.name == name && !first.contains(k) && !bad.contains(name))
            first.add(k);
        }
      }
      final last = order
          .where((k) => !first.contains(k) && bad.contains(k.name))
          .toList();
      final middle = order
          .where((k) => !first.contains(k) && !last.contains(k))
          .toList();
      return [...first, ...middle, ...last];
    } on Object catch (_) {
      return order;
    }
  }

  // Quick in-memory answers for ZEB Music (the learned, saved memory stays in AutoEngine).
  static final Map<String, EngineKind> _lastGood = {};
  static final Map<String, Set<EngineKind>> _bad = {};
  static EngineKind? lastGoodFor(String uri) => _lastGood[uri];
  static Set<EngineKind> badFor(String uri) =>
      _bad[uri] ?? const <EngineKind>{};

  /// The engine that worked for this song in an EARLIER app run (saved by [AutoEngine.remember]).
  /// The in-memory answer is used when there is one. Never throws. Only "worked before" is read
  /// here: a failure is NOT carried over between runs, so one slow moment cannot demote a good
  /// engine for ever.
  static Future<EngineKind?> savedGoodFor(String uri) async {
    final known = _lastGood[uri];
    if (known != null) return known;
    try {
      final prefs = await SharedPreferences.getInstance();
      final name = prefs.getString('auto:$uri');
      if (name == null) return null;
      for (final k in EngineKind.values) {
        if (k.name == name) {
          _lastGood[uri] = k;
          return k;
        }
      }
    } on Object catch (_) {
      // No saved memory: the normal order is used.
    }
    return null;
  }

  static Future<void> remember(Video v, EngineKind k) {
    _lastGood[v.uri] = k;
    return AutoEngine.remember(v, k);
  }

  static Future<void> markBad(Video v, EngineKind k) {
    (_bad[v.uri] ??= <EngineKind>{}).add(k);
    return AutoEngine.markBad(v, k);
  }

  static Future<void> forgetAll() => AutoEngine.forgetAll();
  static Future<VideoProfile> analyze(Video v) => AutoEngine.analyze(v);
  static Future<Set<EngineKind>> available() => PlayerEngine.available();
  static PlayerEngine open(EngineKind k, Video v, AudioFx fx) =>
      PlayerEngine.create(k, v, fx);
}
