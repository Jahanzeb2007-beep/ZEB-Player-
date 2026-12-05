// Run by the workflow "ZEB Player - LIVE CHANNELS CHECK":
//   flutter test tool/live_check/live_network_check_test.dart
// It is NOT in test/ on purpose: it needs the internet, so the normal test run must not depend on it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/live/live_service.dart';

import 'live_check_core.dart';

void main() {
  test('live channels: real download and the app code', () async {
    HttpOverrides.global = null; // real internet, not the test framework's fake one
    final env = Platform.environment;
    final given = (env['LIVE_URL'] ?? '').trim();
    final url = given.isEmpty ? LiveConfig.url : given;
    final maxAge = int.tryParse((env['MAX_AGE_MIN'] ?? '').trim()) ?? 120;

    final result = await runLiveCheck(liveUrl: url, maxAgeMinutes: maxAge);

    final dir = Directory('live_check_report')..createSync(recursive: true);
    File('${dir.path}/LIVE_REPORT.md').writeAsStringSync(result.markdown);
    File('${dir.path}/verdict.txt').writeAsStringSync(result.ok ? 'OK' : 'FAIL');
    // ignore: avoid_print
    print(result.markdown);

    expect(result.ok, isTrue, reason: 'Open live_check_report/LIVE_REPORT.md (or the run summary) to see which check failed.');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
