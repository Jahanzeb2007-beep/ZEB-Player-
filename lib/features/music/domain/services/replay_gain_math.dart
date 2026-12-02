// =============================================================================
// ZEB Music Module — ReplayGain Gain & Anti-Clipping Math (Pure Dart)
// =============================================================================

import 'dart:math' as math;
import '../models/music_models.dart';

class ReplayGainResult {
  final double effectiveDb;
  final double linearScalar;
  final bool clippedPrevented;

  const ReplayGainResult({
    required this.effectiveDb,
    required this.linearScalar,
    required this.clippedPrevented,
  });
}

class ReplayGainMath {
  static double dbToLinear(double db) => math.pow(10.0, db / 20.0).toDouble();
  static double linearToDb(double linear) =>
      linear <= 0.00001 ? -96.0 : 20.0 * (math.log(linear) / math.ln10);

  /// Computes effective ReplayGain adjustment in dB and linear scalar [0.0..1.0+]
  /// respecting track/album mode, preamp, and peak anti-clipping.
  static ReplayGainResult compute({
    required ReplayGainMode mode,
    double? trackGainDb,
    double? albumGainDb,
    double? peak,
    double preampDb = 0.0,
    double fallbackPreampNoRgDb = -3.0,
    bool preventClipping = true,
  }) {
    if (mode == ReplayGainMode.off) {
      return const ReplayGainResult(
        effectiveDb: 0.0,
        linearScalar: 1.0,
        clippedPrevented: false,
      );
    }

    final double? selectedGain = mode == ReplayGainMode.album
        ? (albumGainDb ?? trackGainDb)
        : (trackGainDb ?? albumGainDb);

    double gainDb = selectedGain != null
        ? (selectedGain + preampDb)
        : (fallbackPreampNoRgDb + preampDb);

    bool clipped = false;
    final double effectivePeak = (peak != null && peak > 0.0) ? peak : 1.0;

    if (preventClipping) {
      final double maxAllowedGainDb = -linearToDb(effectivePeak);
      if (gainDb > maxAllowedGainDb) {
        gainDb = maxAllowedGainDb;
        clipped = true;
      }
    }

    final double scalar = dbToLinear(gainDb).clamp(0.01, 4.0);
    return ReplayGainResult(
      effectiveDb: gainDb,
      linearScalar: scalar,
      clippedPrevented: clipped,
    );
  }
}
