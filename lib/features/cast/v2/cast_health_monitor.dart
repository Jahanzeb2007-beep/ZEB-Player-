import 'dart:collection';

class CastHealthSnapshot {
  const CastHealthSnapshot({
    required this.roundTrip,
    required this.bufferingCount,
    this.wifiHint,
  });
  final Duration roundTrip;
  final int bufferingCount;
  final String? wifiHint;
  String get quality =>
      roundTrip > const Duration(seconds: 2) || bufferingCount >= 5
      ? 'Poor'
      : roundTrip > const Duration(milliseconds: 700) || bufferingCount >= 2
      ? 'Fair'
      : 'Good';
}

class CastHealthMonitor {
  final Queue<Duration> _samples = Queue();
  int _buffer = 0;
  void recordRoundTrip(Duration d) {
    _samples.add(d);
    if (_samples.length > 20) _samples.removeFirst();
  }

  void recordBuffering() => _buffer++;
  CastHealthSnapshot snapshot({String? wifiHint}) {
    final avg = _samples.isEmpty
        ? Duration.zero
        : Duration(
            microseconds:
                (_samples.map((x) => x.inMicroseconds).reduce((a, b) => a + b) /
                        _samples.length)
                    .round(),
          );
    return CastHealthSnapshot(
      roundTrip: avg,
      bufferingCount: _buffer,
      wifiHint: wifiHint,
    );
  }

  void reset() {
    _samples.clear();
    _buffer = 0;
  }
}
