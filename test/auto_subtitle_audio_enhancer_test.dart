import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/player/auto_subtitle_audio_enhancer.dart';

void main() {
  test('enhancer returns finite speech samples and metrics', () {
    final samples = Float32List(16000);
    for (var i = 0; i < samples.length; i++) {
      final t = i / 16000;
      samples[i] = (0.12 * math.sin(2 * math.pi * 440 * t) + 0.004).toDouble();
    }
    final result = const AutoSubtitleAudioEnhancer().process(samples);
    expect(result.samples.length, samples.length);
    expect(result.outputRms.isFinite, isTrue);
    expect(result.speechFrameRatio, inInclusiveRange(0.0, 1.0));
    expect(result.samples.every((v) => v.isFinite && v.abs() <= 0.98), isTrue);
  });

  test('quality filter rejects empty and repeated hallucination-like text', () {
    const filter = SubtitleConfidenceFilter();
    expect(filter.evaluate(text: '', speechFrameRatio: 1, estimatedSnrDb: 20).accepted, isFalse);
    expect(filter.evaluate(
      text: 'la la la la la la la la la',
      speechFrameRatio: 1,
      estimatedSnrDb: 20,
    ).accepted, isFalse);
  });

  test('quality filter accepts plausible text with speech present', () {
    const filter = SubtitleConfidenceFilter();
    final result = filter.evaluate(
      text: 'This is a clear spoken sentence.',
      speechFrameRatio: 0.8,
      estimatedSnrDb: 12,
    );
    expect(result.accepted, isTrue);
    expect(result.score, inInclusiveRange(0.0, 1.0));
  });
}
