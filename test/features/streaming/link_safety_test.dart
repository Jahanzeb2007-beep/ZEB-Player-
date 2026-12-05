import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/link_safety.dart';

void main() {
  SafetyVerdict check(String u, {bool strict = false}) =>
      LinkSafety.check(Uri.parse(u), strict: strict);

  test('blocks well-known adult sites and words', () {
    expect(
      check('https://www.pornhub.com/view_video.php?viewkey=abc').reason,
      SafetyReason.adult,
    );
    expect(
      check('https://example.com/xxx/live.m3u8').reason,
      SafetyReason.adult,
    );
  });

  test('blocks dark web addresses', () {
    expect(
      check('http://abcdefghijklmnop.onion/stream').reason,
      SafetyReason.darkWeb,
    );
  });

  test('does not block ordinary names that merely contain letters', () {
    expect(check('https://essex.example.com/live.m3u8').allowed, isTrue);
    expect(check('https://sussex.example.org/news.m3u8').allowed, isTrue);
    expect(
      check(
        'https://dwamdstream102.akamaized.net/hls/live/2015525/dwstream102/index.m3u8',
      ).allowed,
      isTrue,
    );
  });

  test('strict mode (VPN active) also looks at the query string', () {
    expect(check('https://example.com/live?cat=adult').allowed, isTrue);
    expect(
      check('https://example.com/live?cat=adult', strict: true).reason,
      SafetyReason.adult,
    );
  });

  test('rejects local and unknown schemes', () {
    expect(
      check('file:///sdcard/a.mp4').reason,
      SafetyReason.unsupportedScheme,
    );
  });
}
