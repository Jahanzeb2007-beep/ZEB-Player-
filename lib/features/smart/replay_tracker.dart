import 'dart:math' as math;

class ReplayMoment {
  ReplayMoment({
    required this.id,
    required this.videoKey,
    required this.videoName,
    required this.videoUri,
    required this.startMs,
    required this.endMs,
    required this.title,
    required this.createdMs,
  });

  final String id;
  final String videoKey;
  final String videoName;
  final String videoUri;
  final int startMs;
  final int endMs;
  final String title;
  final int createdMs;

  Map<String, Object> toJson() => {
        'id': id,
        'videoKey': videoKey,
        'videoName': videoName,
        'videoUri': videoUri,
        'startMs': startMs,
        'endMs': endMs,
        'title': title,
        'createdMs': createdMs,
      };

  factory ReplayMoment.fromJson(Map<String, dynamic> json) {
    return ReplayMoment(
      id: json['id']?.toString() ?? '',
      videoKey: json['videoKey']?.toString() ?? '',
      videoName: json['videoName']?.toString() ?? '',
      videoUri: json['videoUri']?.toString() ?? '',
      startMs: _readInt(json['startMs']),
      endMs: _readInt(json['endMs']),
      title: json['title']?.toString() ?? 'Replayed scene',
      createdMs: _readInt(json['createdMs']),
    );
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is num) return value.round();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}

class ReplayTracker {
  ReplayTracker({
    required int triggerCount,
    required void Function(ReplayMoment) onMoment,
    this.videoKey = '',
    this.videoName = '',
    this.videoUri = '',
  })  : triggerCount = triggerCount.clamp(2, 5),
        onMoment = onMoment;

  final int triggerCount;
  final void Function(ReplayMoment) onMoment;
  final String videoKey;
  final String videoName;
  final String videoUri;

  final List<_ReplayRange> _ranges = <_ReplayRange>[];

  Duration? _lastPosition;
  _ReplayRange? _watchingRange;
  bool _watchCounted = false;

  static const int _minimumRangeMs = 5000;
  static const int _maximumRangeMs = 30000;
  static const int _minimumBackwardMs = 2000;
  static const int _dragDistanceMs = 60000;
  static const double _overlapThreshold = 0.8;

  void onSeek(Duration from, Duration to) {
    final int fromMs = from.inMilliseconds;
    final int toMs = to.inMilliseconds;
    final int distance = fromMs - toMs;

    _lastPosition = to;
    _watchingRange = null;
    _watchCounted = false;

    if (distance < _minimumBackwardMs || distance > _dragDistanceMs) {
      return;
    }

    if (distance < _minimumRangeMs || distance > _maximumRangeMs) {
      return;
    }

    final int startMs = math.max(0, toMs - 1000);
    final int endMs = fromMs;

    final _ReplayRange range = _findMatchingRange(startMs, endMs);
    range.count++;

    _watchingRange = range;
    _checkTrigger(range);
  }

  void onPosition(Duration position) {
    final Duration? previous = _lastPosition;
    _lastPosition = position;

    final _ReplayRange? range = _watchingRange;
    if (range == null || _watchCounted) return;

    final int currentMs = position.inMilliseconds;
    final int previousMs = previous?.inMilliseconds ?? currentMs;

    if (currentMs < previousMs) return;

    final int rangeLength = range.endMs - range.startMs;
    if (rangeLength <= 0) return;

    final int requiredEnd =
        range.startMs + (rangeLength * _overlapThreshold).ceil();

    if (previousMs <= requiredEnd && currentMs >= requiredEnd) {
      _watchCounted = true;
      range.count++;
      _checkTrigger(range);
    }
  }

  _ReplayRange _findMatchingRange(int startMs, int endMs) {
    for (final _ReplayRange existing in _ranges) {
      if (_overlapRatio(
            existing.startMs,
            existing.endMs,
            startMs,
            endMs,
          ) >=
          _overlapThreshold) {
        existing.startMs = math.min(existing.startMs, startMs);
        existing.endMs = math.max(existing.endMs, endMs);
        return existing;
      }
    }

    final _ReplayRange range = _ReplayRange(startMs, endMs);
    _ranges.add(range);
    return range;
  }

  double _overlapRatio(
    int firstStart,
    int firstEnd,
    int secondStart,
    int secondEnd,
  ) {
    final int overlap =
        math.max(0, math.min(firstEnd, secondEnd) - math.max(firstStart, secondStart));
    final int shorter = math.min(firstEnd - firstStart, secondEnd - secondStart);

    if (shorter <= 0) return 0;
    return overlap / shorter;
  }

  void _checkTrigger(_ReplayRange range) {
    if (range.emitted || range.count < triggerCount) return;

    range.emitted = true;

    final int roundedStart = (range.startMs ~/ 1000) * 1000;
    final int roundedEnd = ((range.endMs + 999) ~/ 1000) * 1000;
    // The 1 second lead-in is already inside startMs (see onSeek).
    final int startWithLeadIn = math.max(0, roundedStart);

    final int now = DateTime.now().millisecondsSinceEpoch;

    onMoment(
      ReplayMoment(
        id: now.toString(),
        videoKey: videoKey,
        videoName: videoName,
        videoUri: videoUri,
        startMs: startWithLeadIn,
        endMs: roundedEnd,
        title: 'Replayed scene',
        createdMs: now,
      ),
    );
  }

  void reset() {
    _ranges.clear();
    _lastPosition = null;
    _watchingRange = null;
    _watchCounted = false;
  }
}

class _ReplayRange {
  _ReplayRange(this.startMs, this.endMs);

  int startMs;
  int endMs;
  int count = 0;
  bool emitted = false;
}
