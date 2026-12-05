import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/streaming/channel_rules.dart';

void main() {
  Map<String, dynamic> good() => {
    'id': 'x',
    'name': 'Channel X',
    'licensed': true,
    'basis': 'official-free',
    'publicFree': true,
    'legalClear': true,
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
    expect(
      ChannelRules.isShowable(good()..['proof'] = 'http://insecure.example'),
      isFalse,
    );
  });

  test('the country must be a real 2-letter code', () {
    expect(ChannelRules.isShowable(good()..['country'] = 'Pakistan'), isFalse);
    expect(ChannelRules.isShowable(good()..['country'] = 'pk'), isFalse);
    expect(ChannelRules.isShowable(good()..['countryName'] = ''), isFalse);
  });

  test(
    'licence, public and legal must ALL be clear: one failure hides the channel',
    () {
      expect(ChannelRules.isShowable(good()..['publicFree'] = false), isFalse);
      expect(ChannelRules.isShowable(good()..remove('publicFree')), isFalse);
      expect(ChannelRules.isShowable(good()..['legalClear'] = false), isFalse);
      expect(ChannelRules.isShowable(good()..remove('legalClear')), isFalse);
      expect(ChannelRules.isShowable(good()..['basis'] = 'trust-me'), isFalse);
      expect(ChannelRules.isShowable(good()..['takedown'] = true), isFalse);
      expect(
        ChannelRules.isShowable(
          good()..['url'] = 'https://stream.rt.com/live.m3u8',
        ),
        isFalse,
      );
      expect(
        ChannelRules.problem(good()..['drm'] = true),
        contains('compliance gate'),
      );
    },
  );

  test('an unsafe link is never shown', () {
    expect(
      ChannelRules.isShowable(
        good()..['url'] = 'https://site.example/xxx/live.m3u8',
      ),
      isFalse,
    );
    expect(
      ChannelRules.isShowable(good()..['url'] = 'http://abcdefgh.onion/live'),
      isFalse,
    );
  });
}
