import 'dart:math' as math;
import 'dart:typed_data';

/// Lightweight, deterministic speech-band cleanup for the ASR input only.
/// This is not a neural separator: it attenuates stationary/low-level noise,
/// removes DC/low rumble, and limits high-frequency hiss without changing playback.
class AutoSubtitleAudioEnhancer {
  const AutoSubtitleAudioEnhancer({
    this.sampleRate = 16000,
    this.frameMs = 20,
    this.gateRatio = 2.2,
    this.minimumGate = 0.0012,
    this.floorGain = 0.16,
  });

  final int sampleRate;
  final int frameMs;
  final double gateRatio;
  final double minimumGate;
  final double floorGain;

  AudioEnhancementResult process(Float32List input) {
    if (input.isEmpty) {
      return AudioEnhancementResult(Float32List(0), 0, 0, 0, 0);
    }

    final frameSize = math.max(1, sampleRate * frameMs ~/ 1000);
    final frameRms = <double>[];
    for (var start = 0; start < input.length; start += frameSize) {
      final end = math.min(input.length, start + frameSize);
      var energy = 0.0;
      for (var i = start; i < end; i++) {
        final v = input[i].toDouble();
        energy += v * v;
      }
      frameRms.add(math.sqrt(energy / math.max(1, end - start)));
    }

    final sorted = [...frameRms]..sort();
    final noiseFloor = sorted[(sorted.length * 0.20).floor().clamp(0, sorted.length - 1)];
    final gate = math.max(minimumGate, noiseFloor * gateRatio).toDouble();
    final speechFrames = frameRms.where((v) => v >= gate).length;
    // Continuous/steady speech can have no frame above a percentile-derived
    // threshold. In that case preserve the signal instead of gating it away.
    final steadySignalFallback = speechFrames == 0 &&
        frameRms.reduce((a, b) => a > b ? a : b) >= minimumGate * 2;
    final speechRatio = steadySignalFallback ? 1.0 : speechFrames / frameRms.length;
    final estimatedSnrDb = steadySignalFallback
        ? 3.0
        : 20 * math.log((frameRms.reduce((a, b) => a > b ? a : b) + 1e-8) / (noiseFloor + 1e-8)) / math.ln10;

    final output = Float32List(input.length);
    // First-order 85 Hz high-pass and 7.2 kHz low-pass for speech-band focus.
    final hpA = math.exp(-2 * math.pi * 85 / sampleRate);
    final lpA = 1 - math.exp(-2 * math.pi * 7200 / sampleRate);
    var previousInput = 0.0;
    var highPassed = 0.0;
    var lowPassed = 0.0;
    var envelopeGain = 1.0;
    final attack = math.exp(-1 / (sampleRate * 0.008));
    final release = math.exp(-1 / (sampleRate * 0.085));

    for (var i = 0; i < input.length; i++) {
      final x = input[i].toDouble().clamp(-1.0, 1.0);
      highPassed = hpA * (highPassed + x - previousInput);
      previousInput = x;
      lowPassed += lpA * (highPassed - lowPassed);
      final frameIndex = math.min(frameRms.length - 1, i ~/ frameSize);
      final active = steadySignalFallback || frameRms[frameIndex] >= gate;
      final targetGain = active ? 1.0 : floorGain;
      final coefficient = targetGain < envelopeGain ? attack : release;
      envelopeGain = targetGain + coefficient * (envelopeGain - targetGain);
      output[i] = (lowPassed * envelopeGain).clamp(-0.98, 0.98).toDouble();
    }

    var energy = 0.0;
    for (final sample in output) {
      energy += sample * sample;
    }
    final outputRms = math.sqrt(energy / output.length);
    return AudioEnhancementResult(output, noiseFloor, speechRatio, estimatedSnrDb, outputRms);
  }
}

class AudioEnhancementResult {
  const AudioEnhancementResult(
    this.samples,
    this.estimatedNoiseFloor,
    this.speechFrameRatio,
    this.estimatedSnrDb,
    this.outputRms,
  );

  final Float32List samples;
  final double estimatedNoiseFloor;
  final double speechFrameRatio;
  final double estimatedSnrDb;
  final double outputRms;
}

/// Conservative transcript plausibility gate. sherpa-onnx's Flutter result used
/// by this project exposes text, not calibrated per-word probabilities; this
/// score is therefore a quality heuristic, NOT an ASR confidence probability.
class SubtitleConfidenceFilter {
  const SubtitleConfidenceFilter({
    this.minimumSpeechFrameRatio = 0.025,
    this.minimumSnrDb = 0.0,
    this.minimumTextLength = 2,
  });

  final double minimumSpeechFrameRatio;
  final double minimumSnrDb;
  final int minimumTextLength;

  SubtitleQualityDecision evaluate({
    required String text,
    required double speechFrameRatio,
    required double estimatedSnrDb,
  }) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.length < minimumTextLength) {
      return const SubtitleQualityDecision.reject('transcript_too_short', 0);
    }
    if (speechFrameRatio < minimumSpeechFrameRatio) {
      return SubtitleQualityDecision.reject('too_little_speech', speechFrameRatio);
    }
    if (estimatedSnrDb < minimumSnrDb) {
      return SubtitleQualityDecision.reject('very_noisy_audio', estimatedSnrDb / 20);
    }

    final chars = cleaned.replaceAll(RegExp(r'\s'), '').runes.toList();
    if (chars.length >= 8) {
      final uniqueRatio = chars.toSet().length / chars.length;
      if (uniqueRatio < 0.16) {
        return SubtitleQualityDecision.reject('repetitive_hallucination', uniqueRatio);
      }
    }
    final words = cleaned.toLowerCase().split(' ');
    if (words.length >= 6) {
      var repeats = 0;
      for (var i = 1; i < words.length; i++) {
        if (words[i] == words[i - 1]) repeats++;
      }
      if (repeats / (words.length - 1) > 0.65) {
        return SubtitleQualityDecision.reject('repeated_words', 1 - repeats / (words.length - 1));
      }
    }
    final score = (0.45 * speechFrameRatio.clamp(0.0, 1.0) +
            0.35 * (estimatedSnrDb / 25).clamp(0.0, 1.0) +
            0.20 * (cleaned.length / 40).clamp(0.0, 1.0))
        .clamp(0.0, 1.0).toDouble();
    return SubtitleQualityDecision.accept(score);
  }
}

class SubtitleQualityDecision {
  const SubtitleQualityDecision._(this.accepted, this.reason, this.score);
  const SubtitleQualityDecision.accept(double score)
      : this._(true, 'accepted', score);
  const SubtitleQualityDecision.reject(String reason, double score)
      : this._(false, reason, score);

  final bool accepted;
  final String reason;
  /// Heuristic 0..1 quality indicator, not a calibrated model confidence.
  final double score;
}
