import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/smart/sleep_detector.dart';
import 'package:zeb_player/features/smart/smart_sensors.dart';

void main() {
  group('SleepDetector', () {
    final start = DateTime(2026, 1, 1, 12);

    SleepDetector createDetector({
      bool useMotion = true,
      bool useTouch = true,
      bool useCamera = false,
      bool useMic = false,
      int sensitivity = 1,
      int waitMinutes = 1,
    }) {
      return SleepDetector(
        SleepConfig(
          useMotion: useMotion,
          useTouch: useTouch,
          useCamera: useCamera,
          useMic: useMic,
          sensitivity: sensitivity,
          waitMinutes: waitMinutes,
        ),
      );
    }

    void setStill(SleepDetector detector, DateTime time) {
      detector.onMotion(
        const MotionEvent(still: true, level: 0.01),
        time,
      );
    }

    test('sensitivity thresholds are applied', () {
      final cases = <({int sensitivity, bool expected})>[
        (sensitivity: 0, expected: false),
        (sensitivity: 1, expected: true),
        (sensitivity: 2, expected: true),
      ];

      for (final item in cases) {
        final detector = createDetector(
          sensitivity: item.sensitivity,
          waitMinutes: 5,
        );

        detector.onTouch(start);

        // At five minutes touch evidence is full. The phone has been still for
        // 76 s, so motion evidence is about 0.63 (both signals "agree") and the
        // score is about 0.847: below the low threshold (0.85) but above
        // normal (0.75) and high (0.65).
        final firstCheck = start.add(const Duration(minutes: 5));
        setStill(detector, firstCheck.subtract(const Duration(seconds: 76)));
        final secondCheck = firstCheck.add(const Duration(seconds: 60));

        detector.shouldWarn(firstCheck);
        final result = detector.shouldWarn(secondCheck);

        expect(
          result,
          item.expected,
          reason: 'Sensitivity ${item.sensitivity}',
        );
      }
    });

    test('touch and motion mode can warn when both signals agree', () {
      final detector = createDetector(
        useMotion: true,
        useTouch: true,
        waitMinutes: 1,
      );

      detector.onTouch(start);
      setStill(detector, start);

      final firstCheck = start.add(const Duration(minutes: 2));
      final secondCheck = firstCheck.add(const Duration(seconds: 60));

      expect(detector.shouldWarn(firstCheck), isFalse);
      expect(detector.shouldWarn(secondCheck), isTrue);
    });

    test('camera-only closed eyes produce a score but cannot warn alone', () {
      final detector = createDetector(
        useMotion: false,
        useTouch: false,
        useCamera: true,
      );

      for (int i = 0; i < 10; i++) {
        detector.onEyes(
          const EyesEvent(face: true, closed: 0.95),
          start.add(Duration(seconds: i * 5)),
        );
      }

      final check = start.add(const Duration(seconds: 55));

      expect(detector.score(check), greaterThan(0.8));
      expect(detector.shouldWarn(check), isFalse);
    });

    test('microphone events are ignored when microphone is disabled', () {
      final detector = createDetector(
        useMotion: false,
        useTouch: false,
        useCamera: false,
        useMic: false,
      );

      for (int i = 0; i < 30; i++) {
        detector.onMic(
          MicEvent(db: i.isEven ? 20.0 : 30.0),
          start.add(Duration(seconds: i * 2)),
        );
      }

      expect(
        detector.score(start.add(const Duration(seconds: 58))),
        0.0,
      );
    });

    test('a touch resets the continuous warning period', () {
      final detector = createDetector(waitMinutes: 1);

      detector.onTouch(start);
      setStill(detector, start);

      final firstCheck = start.add(const Duration(minutes: 2));
      final secondCheck = firstCheck.add(const Duration(seconds: 60));

      expect(detector.shouldWarn(firstCheck), isFalse);

      detector.onTouch(secondCheck);
      final afterTouch = secondCheck.add(const Duration(seconds: 10));

      expect(detector.shouldWarn(afterTouch), isFalse);
    });

    test('warning is blocked during the first two minutes of video', () {
      final detector = createDetector(waitMinutes: 1);

      detector.onTouch(start);
      setStill(detector, start);

      final firstCheck = start.add(const Duration(minutes: 1));
      final secondCheck = start.add(const Duration(minutes: 2));

      expect(detector.shouldWarn(firstCheck), isFalse);
      expect(detector.shouldWarn(secondCheck), isFalse);
    });

    test('score must remain above threshold for 60 seconds', () {
      final detector = createDetector(waitMinutes: 1);

      detector.onTouch(start);
      setStill(detector, start);

      final firstCheck = start.add(const Duration(minutes: 2));
      final beforeSixtySeconds =
          firstCheck.add(const Duration(seconds: 59));
      final afterSixtySeconds =
          firstCheck.add(const Duration(seconds: 60));

      expect(detector.shouldWarn(firstCheck), isFalse);
      expect(detector.shouldWarn(beforeSixtySeconds), isFalse);
      expect(detector.shouldWarn(afterSixtySeconds), isTrue);
    });

    test('looksAwake is true shortly after a touch', () {
      final detector = createDetector(waitMinutes: 1);

      detector.onTouch(start);

      expect(
        detector.looksAwake(start.add(const Duration(seconds: 30))),
        isTrue,
      );
    });

    test('reset clears all collected signals and timing', () {
      final detector = createDetector();

      detector.onTouch(start);
      setStill(detector, start);

      detector.reset();

      expect(detector.score(start.add(const Duration(minutes: 5))), 0.0);
    });
  });
}
