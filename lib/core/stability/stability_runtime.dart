import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'lru_cache.dart';
import '../power/power_tuner.dart';

/// Shared bounded caches. Each cache has an explicit entry ceiling.
class StabilityCaches {
  StabilityCaches._();
  static final subtitles = LruCache<String, Object>(
    maxEntries: 12,
    maxWeight: 4 * 1024 * 1024,
    weightOf: (_, value) => value is List
        ? value.fold<int>(0, (total, cue) => total + cue.toString().length * 2)
        : 1,
  );
  static final metadata = LruCache<String, Object>(
    maxEntries: 64,
    maxWeight: 512 * 1024,
    weightOf: (_, value) => value is Map ? value.toString().length * 2 : 1,
  );
  static final thumbnails = LruCache<String, Object>(
    maxEntries: 96,
    maxWeight: 8 * 1024 * 1024,
    weightOf: (_, value) => value is Uint8List ? value.lengthInBytes : 1,
  );

  static void clearAll() {
    subtitles.clear();
    metadata.clear();
    thumbnails.clear();
  }
}

class StabilityRuntime {
  StabilityRuntime._();
  static VoidCallback? onMemoryPressure;
  static const _channel = MethodChannel('zeb/system');

  static void install() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'memoryPressure') {
        StabilityCaches.clearAll();
        PowerTuner.reportMemoryPressure();
        onMemoryPressure?.call();
      }
    });
  }
}
