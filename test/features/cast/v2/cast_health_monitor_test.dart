import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/cast/v2/cast_health_monitor.dart';

void main() {
  test('latency sample recorded', () {
    final h = CastHealthMonitor()
      ..recordRoundTrip(const Duration(milliseconds: 100));
    expect(h.snapshot().quality, 'Good');
  });
}
