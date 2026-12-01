import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/smart/replay_tracker.dart';

void main() {
  group('ReplayTracker', () {
    ReplayTracker createTracker({
      int triggerCount = 2,
      List<ReplayMoment>? moments,
    }) {
      return ReplayTracker(
        triggerCount: triggerCount,
        videoKey: 'video-1',
        videoName: 'Test video',
        videoUri: 'file:///test.mp4',
        onMoment: moments == null ? (_) {} : moments.add,
      );
    }

    test('counts repeated backward seeks and emits at trigger count 2', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 30),
      );
      expect(moments, isEmpty);

      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 30),
      );

      expect(moments, hasLength(1));
      expect(moments.first.startMs, 29000);
      expect(moments.first.endMs, 40000);
      expect(moments.first.videoKey, 'video-1');
    });

    test('rejects a 4 second range', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 20),
        const Duration(seconds: 16),
      );
      tracker.onSeek(
        const Duration(seconds: 20),
        const Duration(seconds: 16),
      );

      expect(moments, isEmpty);
    });

    test('rejects a 31 second range', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 9),
      );
      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 9),
      );

      expect(moments, isEmpty);
    });

    test('trigger count 3 requires three backward seeks', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(
        triggerCount: 3,
        moments: moments,
      );

      for (int i = 0; i < 2; i++) {
        tracker.onSeek(
          const Duration(seconds: 40),
          const Duration(seconds: 30),
        );
      }

      expect(moments, isEmpty);

      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 30),
      );

      expect(moments, hasLength(1));
    });

    test('same range watched again contributes to the count', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 30),
      );
      tracker.onPosition(const Duration(seconds: 30));
      tracker.onPosition(const Duration(seconds: 39));

      expect(moments, hasLength(1));
    });

    test('ignores forward seeks', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 20),
        const Duration(seconds: 30),
      );
      tracker.onSeek(
        const Duration(seconds: 20),
        const Duration(seconds: 30),
      );

      expect(moments, isEmpty);
    });

    test('ignores fast seekbar dragging over 60 seconds', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 100),
        const Duration(seconds: 20),
      );
      tracker.onSeek(
        const Duration(seconds: 100),
        const Duration(seconds: 20),
      );

      expect(moments, isEmpty);
    });

    test('merges overlapping replay ranges instead of duplicating', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 30),
      );
      tracker.onSeek(
        const Duration(seconds: 41),
        const Duration(seconds: 31),
      );

      expect(moments, hasLength(1));
    });

    test('reset clears replay tracking state', () {
      final List<ReplayMoment> moments = <ReplayMoment>[];
      final ReplayTracker tracker = createTracker(moments: moments);

      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 30),
      );
      tracker.reset();
      tracker.onSeek(
        const Duration(seconds: 40),
        const Duration(seconds: 30),
      );

      expect(moments, isEmpty);
    });
  });
}
