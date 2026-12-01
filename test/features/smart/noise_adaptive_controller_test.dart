import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/smart/noise_adaptive_controller.dart';

void main() {
  group('NoiseAdaptiveController calculations', () {
    test('floor estimation ignores short loud peaks', () {
      final floor = NoiseAdaptiveController.estimateAmbientFloor([
        31,
        32,
        31,
        33,
        32,
        34,
        75,
        82,
        88,
        90,
      ]);

      expect(floor, lessThan(40));
    });

    test('smoothing moves gradually toward a new floor', () {
      final first = NoiseAdaptiveController.smoothAmbient(30, 60);
      final second = NoiseAdaptiveController.smoothAmbient(first, 60);

      expect(first, closeTo(36, 0.001));
      expect(second, greaterThan(first));
      expect(second, lessThan(60));
    });

    test('hysteresis holds the current boost for small changes', () {
      final held = NoiseAdaptiveController.applyHysteresis(
        current: 12,
        target: 20,
        ambientChangeDb: 2.5,
      );

      final changed = NoiseAdaptiveController.applyHysteresis(
        current: 12,
        target: 20,
        ambientChangeDb: 4,
      );

      expect(held, 12);
      expect(changed, 20);
    });

    test('strength scales the automatic boost', () {
      final low = NoiseAdaptiveController.targetBoostFor(
        manual: false,
        manualLevel: 0,
        ambientDb: 65,
        strength: 25,
      );

      final high = NoiseAdaptiveController.targetBoostFor(
        manual: false,
        manualLevel: 0,
        ambientDb: 65,
        strength: 100,
      );

      expect(low, 10);
      expect(high, 40);
    });

    test('boost never exceeds the adaptive cap', () {
      final result = NoiseAdaptiveController.targetBoostFor(
        manual: true,
        manualLevel: 100,
        ambientDb: 90,
        strength: 100,
      );

      expect(result, 40);
    });

    test('manual mode uses its level instead of ambient noise', () {
      final lowAmbient = NoiseAdaptiveController.targetBoostFor(
        manual: true,
        manualLevel: 50,
        ambientDb: 10,
        strength: 100,
      );

      final highAmbient = NoiseAdaptiveController.targetBoostFor(
        manual: true,
        manualLevel: 50,
        ambientDb: 90,
        strength: 100,
      );

      expect(lowAmbient, 20);
      expect(highAmbient, 20);
    });

    test('zero strength disables adaptive boost', () {
      final result = NoiseAdaptiveController.targetBoostFor(
        manual: true,
        manualLevel: 100,
        ambientDb: 90,
        strength: 0,
      );

      expect(result, 0);
    });
  });
}
