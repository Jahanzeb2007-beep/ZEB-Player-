import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/channel_rules.dart';

void main() {
  Map<String, dynamic> good() => {
        'id': 'x',
        'name': 'Channel X',
        'licensed': true,
        'country': 'PK',
        'countryName': 'Pakistan',
        'proof': 'https://broadcaster.example/live',
        'url': 'https://stream.example/live.m3u8',
      };

  test('a fully documented channel is shown', () {
    expect(ChannelRules.problem(good()), isNull);
  });

  test('a channel that is not licensed is never shown', () {
    expect(ChannelRules.isShowable(good()..['licensed'] = false), isFalse);
    expect(ChannelRules.isShowable(good()..remove('licensed')), isFalse);
  });

  test('no proof page, no channel', () {
    expect(ChannelRules.isShowable(good()..remove('proof')), isFalse);
    expect(ChannelRules.isShowable(good()..['proof'] = 'http://insecure.example'), isFalse);
  });

  test('the country must be a real 2-letter code', () {
    expect(ChannelRules.isShowable(good()..['country'] = 'Pakistan'), isFalse);
    expect(ChannelRules.isShowable(good()..['country'] = 'pk'), isFalse);
    expect(ChannelRules.isShowable(good()..['countryName'] = ''), isFalse);
  });

  test('an unsafe link is never shown', () {
    expect(ChannelRules.isShowable(good()..['url'] = 'https://site.example/xxx/live.m3u8'), isFalse);
    expect(ChannelRules.isShowable(good()..['url'] = 'http://abcdefgh.onion/live'), isFalse);
  });
}
