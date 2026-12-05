// ZEB Adaptive - Flutter side. Place at: lib/core/adaptive/zeb_adaptive.dart
//
//   await ZebAdaptive.start();                       // once, in main(); never throws, never blocks long
//   final d = ZebAdaptive.decision;                  // current settings, always valid
//   ZebAdaptive.listenable.addListener(...)          // fires when any setting changes
//
// The Android side (Kotlin + C++ + Rust) decides; this file only delivers the answer to Dart and
// reports real frame timings back so the system can correct itself.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

/// The settings the app should use right now. Missing values fall back to safe defaults.
class AdaptiveDecision {
  const AdaptiveDecision(this.raw);

  final Map<String, dynamic> raw;

  int _i(String k, int d) {
    final v = raw[k];
    return v is num ? v.toInt() : d;
  }

  bool _b(String k, bool d) {
    final v = raw[k];
    return v is bool ? v : d;
  }

  /// 0 nano, 1 low, 2 mid, 3 high, 4 flagship: what the phone IS.
  int get tier => _i('tier', 1);

  /// Tier right now (lower while hot, saving battery, low on memory or stuttering).
  int get effTier => _i('eff_tier', tier);
  int get quality => _i('quality', 50);
  int get targetFps => _i('target_fps', 60);
  int get framePacingFps => _i('frame_pacing_fps', 60);

  /// Scale for animation duration/complexity, 40..100.
  int get animScalePct => _i('anim_scale_pct', 100);

  /// 0 none, 1 light, 2 normal, 3 full (blur, shadows, shaders).
  int get effects => _i('effects', 1);
  int get imageCacheMb => _i('image_cache_mb', 16);
  int get thumbPx => _i('thumb_px', 160);
  int get listPrefetch => _i('list_prefetch', 8);
  int get visualizerFps => _i('visualizer_fps', 30);
  int get demuxMb => _i('demux_mb', 64);
  int get readaheadS => _i('readahead_s', 20);
  int get vlcCachingMs => _i('vlc_caching_ms', 1500);
  int get decodeThreads => _i('decode_threads', 0);
  int get bgWorkers => _i('bg_workers', 2);
  bool get fastDecode => _b('fast_decode', false);
  bool get preferLightEngine => _b('prefer_light_engine', false);
  bool get blurAllowed => effects >= 2;
  bool get reducedMotion => animScalePct < 60;

  static const AdaptiveDecision safe = AdaptiveDecision(<String, dynamic>{
    'tier': 1,
    'eff_tier': 1,
    'quality': 30,
    'target_fps': 30,
    'frame_pacing_fps': 30,
    'anim_scale_pct': 65,
    'effects': 0,
    'image_cache_mb': 12,
    'thumb_px': 128,
    'list_prefetch': 8,
    'visualizer_fps': 20,
    'bg_workers': 1,
    'fast_decode': false,
    'prefer_light_engine': true,
  });
}

class ZebAdaptive {
  ZebAdaptive._();

  static const MethodChannel _ch = MethodChannel('zeb/adaptive');
  static final ValueNotifier<AdaptiveDecision> _notifier =
      ValueNotifier<AdaptiveDecision>(AdaptiveDecision.safe);
  static bool _started = false;
  static bool _live = false;

  /// True once the native side has delivered a real decision (never true in tests / on other platforms).
  /// Until then nothing here changes any existing behaviour of the app.
  static bool get isLive => _live;

  static ValueListenable<AdaptiveDecision> get listenable => _notifier;
  static AdaptiveDecision get decision => _notifier.value;

  /// Starts listening. Safe to call more than once; on non-Android platforms it does nothing.
  static Future<void> start() async {
    if (_started) return;
    _started = true;
    _ch.setMethodCallHandler((MethodCall call) async {
      if (call.method == 'decisionChanged' && call.arguments is Map) {
        _notifier.value = AdaptiveDecision(
          Map<String, dynamic>.from(call.arguments as Map),
        );
        _live = true;
        _apply(_notifier.value);
      }
      return null;
    });
    try {
      final Map<dynamic, dynamic>? m = await _ch
          .invokeMethod<Map<dynamic, dynamic>>('getDecision');
      if (m != null) {
        _notifier.value = AdaptiveDecision(Map<String, dynamic>.from(m));
        _live = true;
        _apply(_notifier.value);
      }
    } on Object catch (_) {
      // no native side (tests, desktop): keep the safe default
    }
    _startFrameReporting();
  }

  /// Gives Flutter's image cache a size that fits this phone (real RAM saving on weak phones).
  static void _apply(AdaptiveDecision d) {
    try {
      final cache = PaintingBinding.instance.imageCache;
      final int bytes = d.imageCacheMb.clamp(4, 256) * 1024 * 1024;
      cache.maximumSizeBytes = bytes;
      cache.maximumSize = d.tier <= 1 ? 60 : 1000;
    } on Object catch (_) {
      // binding not ready (tests): ignore
    }
  }

  /// Same field names as the existing PlaybackTuning, straight from the native decision.
  static Future<Map<String, dynamic>?> playbackTuning() async {
    try {
      final Map<dynamic, dynamic>? m = await _ch
          .invokeMethod<Map<dynamic, dynamic>>('getPlaybackTuning');
      return m == null ? null : Map<String, dynamic>.from(m);
    } on Object catch (_) {
      return null;
    }
  }

  // ---- real frame timings -> native governor (zero cost while nothing animates) ----

  static final List<int> _spansUs = <int>[];
  static final Stopwatch _since = Stopwatch()..start();
  static bool _reporting = false;

  static void _startFrameReporting() {
    if (_reporting) return;
    _reporting = true;
    SchedulerBinding.instance.addTimingsCallback((List<FrameTiming> timings) {
      for (final FrameTiming t in timings) {
        _spansUs.add(t.totalSpan.inMicroseconds);
      }
      if (_spansUs.length >= 90 && _since.elapsedMilliseconds >= 3000) {
        _flush();
      } else if (_spansUs.length > 600) {
        _spansUs.removeRange(
          0,
          _spansUs.length - 300,
        ); // never grow without bound
      }
    });
  }

  static void _flush() {
    final List<int> spans = List<int>.of(_spansUs)..sort();
    _spansUs.clear();
    _since
      ..reset()
      ..start();
    if (spans.isEmpty) return;
    final int fps = decision.targetFps <= 0 ? 60 : decision.targetFps;
    final double budgetUs = 1000000.0 / fps;
    int idx = (spans.length * 0.95).floor();
    if (idx >= spans.length) idx = spans.length - 1;
    final int p95Ms10 = (spans[idx] / 100.0).round();
    final int drops = spans.where((int s) => s > budgetUs * 1.5).length;
    final int dropPct = (drops * 100 / spans.length).round();
    unawaited(
      _ch
          .invokeMethod<bool>('reportFrames', <String, int>{
            'p95Ms10': p95Ms10,
            'dropPct': dropPct,
          })
          .catchError((_) => null),
    );
  }
}
