import 'package:shared_preferences/shared_preferences.dart';
import 'audio_fx.dart';
import 'auto_engine.dart';
import 'player_engine.dart';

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
/// aware ordering below, the learned per-video memory (via [AutoEngine])
/// and the single-point-of-failure switch-over, so every engine underneath
/// behaves, from the UI's point of view, like parts of one engine.
class ZebEngine {
  ZebEngine._();

  /// Device RAM tier, read once and cached. Used only to bias engine order
  /// (lighter engines first on low-RAM phones); it never turns a feature
  /// off by itself other than that ordering.
  static int? _lowRamMb;

  /// Reads total device RAM (MB) once via the existing `zeb/system` native
  /// channel. Safe to call even if the native side has no `totalRamMb`
  /// handler yet (older builds): falls back to "unknown", which behaves
  /// like a mid-range device.
  static Future<int?> _deviceRamMb() async {
    if (_lowRamMb != null) return _lowRamMb;
    try {
      const ch = const _RamChannel();
      _lowRamMb = await ch.read();
    } catch (_) {
      _lowRamMb = null;
    }
    return _lowRamMb;
  }

  /// Builds the engine order for a video. Thin wrapper over [AutoEngine.plan]
  /// that, on a device with 2 GB RAM or less, moves the lightest working
  /// engine (Media3, which uses the phone's own hardware decoder and keeps
  /// the smallest Dart/Flutter buffer footprint) ahead of the heavier
  /// software engines (FFmpeg/mpv), unless the file actually needs software
  /// decoding (soft audio codecs, Audio Studio effects, legacy formats) -
  /// AutoEngine's own reasons for that still come first.
  static Future<List<EngineKind>> plan(Video v, VideoProfile p, AudioFx fx) async {
    final order = await AutoEngine.plan(v, p, fx);
    final ram = await _deviceRamMb();
    if (ram != null && ram <= 2048 && order.contains(EngineKind.media3)) {
      final forcesHeavy = fx.active || AutoEngine.needsSoftAudio(p.audioMime);
      if (!forcesHeavy) {
        final copy = [...order]..remove(EngineKind.media3);
        copy.insert(0, EngineKind.media3);
        return copy;
      }
    }
    return order;
  }

  static Future<void> remember(Video v, EngineKind k) => AutoEngine.remember(v, k);
  static Future<void> markBad(Video v, EngineKind k) => AutoEngine.markBad(v, k);
  static Future<void> forgetAll() => AutoEngine.forgetAll();
  static Future<VideoProfile> analyze(Video v) => AutoEngine.analyze(v);
  static Future<Set<EngineKind>> available() => PlayerEngine.available();
  static PlayerEngine open(EngineKind k, Video v, AudioFx fx) => PlayerEngine.create(k, v, fx);
}

/// Small helper so a missing native method does not throw a noisy platform
/// exception into the caller; it just means "unknown RAM, play safe".
class _RamChannel {
  const _RamChannel();
  Future<int?> read() async {
    final prefs = await SharedPreferences.getInstance();
    // Cached from the native side the first time MainActivity reports it
    // (see `zeb/system` -> `totalRamMb`). If the native build does not
    // implement it yet, this simply stays null forever and ZebEngine
    // falls back to AutoEngine's normal order.
    final cached = prefs.getInt('device_ram_mb');
    return cached;
  }
}
