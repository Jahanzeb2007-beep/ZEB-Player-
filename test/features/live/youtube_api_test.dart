import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/live/live_channel.dart';
import 'package:zeb_player/features/live/live_verifier.dart';
import 'package:zeb_player/features/streaming/youtube_api.dart';
import 'package:zeb_player/features/streaming/zeb_player_frame.dart';

YoutubeVideoInfo _info(
  String id, {
  bool embeddable = true,
  String privacy = 'public',
  bool kids = false,
  String live = 'live',
  List<String> blocked = const [],
}) => YoutubeVideoInfo.fromItem({
  'id': id,
  'snippet': {'title': 'T', 'liveBroadcastContent': live},
  'status': {
    'embeddable': embeddable,
    'privacyStatus': privacy,
    'madeForKids': kids,
  },
  'contentDetails': {
    if (blocked.isNotEmpty) 'regionRestriction': {'blocked': blocked},
  },
})!;

LiveSnapshot _snap() => LiveSnapshot.parse({
  'channels': [
    {'name': 'A', 'video_id': 'AAAAAAAAAAA'},
    {'name': 'B', 'video_id': 'BBBBBBBBBBB'},
    {'name': 'C', 'video_id': 'CCCCCCCCCCC'},
    {'name': 'D', 'video_id': 'DDDDDDDDDDD'},
  ],
});

void main() {
  group('player box (YouTube asks for at least 200 x 200)', () {
    test('normal phone is 16:9 and full width', () {
      final s = ZebPlayerFrame.boxSize(400);
      expect(s.width, 400);
      expect(s.height, 225);
    });
    test('narrow space never goes below 200 x 200', () {
      final s = ZebPlayerFrame.boxSize(250);
      expect(s.width, greaterThanOrEqualTo(200));
      expect(s.height, greaterThanOrEqualTo(200));
      expect(ZebPlayerFrame.boxSize(100).width, 200);
    });
  });

  group('autoplay only when visible', () {
    const screen = Size(400, 800);
    test('fully visible: allowed', () {
      expect(
        ZebPlayerFrame.mayAutoplay(const Rect.fromLTWH(0, 80, 400, 225), screen),
        isTrue,
      );
    });
    test('scrolled mostly off screen: not allowed', () {
      expect(
        ZebPlayerFrame.mayAutoplay(const Rect.fromLTWH(0, 700, 400, 225), screen),
        isFalse,
      );
    });
    test('completely off screen: zero visible', () {
      expect(
        ZebPlayerFrame.visibleFraction(
          const Rect.fromLTWH(0, 900, 400, 225),
          screen,
        ),
        0,
      );
    });
    test('too small a box never autoplays', () {
      expect(
        ZebPlayerFrame.mayAutoplay(const Rect.fromLTWH(0, 80, 150, 150), screen),
        isFalse,
      );
    });
  });

  group('YouTube Data API answer', () {
    test('reads the fields we use', () {
      final i = _info('AAAAAAAAAAA', kids: true, blocked: ['pk']);
      expect(i.madeForKids, isTrue);
      expect(i.isLive, isTrue);
      expect(i.visibleIn('PK'), isFalse);
      expect(i.visibleIn('IN'), isTrue);
    });
    test('missing fields do not mean "blocked"', () {
      final i = YoutubeVideoInfo.fromItem({'id': 'AAAAAAAAAAA'})!;
      expect(i.embeddable, isTrue);
      expect(i.madeForKids, isFalse);
    });
    test('an item without id is ignored', () {
      expect(YoutubeVideoInfo.fromItem({'snippet': {}}), isNull);
    });
  });

  group('LiveVerifier', () {
    test('API could not be asked: list is unchanged', () {
      final s = _snap();
      expect(LiveVerifier.apply(s, null, 'PK').channels.length, 4);
    });

    test('hides ended, non-embeddable, blocked and deleted streams', () {
      final out = LiveVerifier.apply(
        _snap(),
        {
          'AAAAAAAAAAA': _info('AAAAAAAAAAA'),
          'BBBBBBBBBBB': _info('BBBBBBBBBBB', live: 'none'),
          'CCCCCCCCCCC': _info('CCCCCCCCCCC', embeddable: false),
          // D is missing in the answer: deleted / private.
        },
        'PK',
      );
      expect(out.channels.map((c) => c.name), ['A']);
      expect(out.skipped.length, 3);
    });

    test('made-for-kids from YouTube is added to the channel', () {
      final out = LiveVerifier.apply(
        _snap(),
        {
          for (final id in ['AAAAAAAAAAA', 'BBBBBBBBBBB', 'CCCCCCCCCCC', 'DDDDDDDDDDD'])
            id: _info(id, kids: id == 'AAAAAAAAAAA'),
        },
        null,
      );
      final a = out.channels.firstWhere((c) => c.name == 'A');
      expect(a.treatAsKids, isTrue);
      expect(out.channels.firstWhere((c) => c.name == 'B').treatAsKids, isFalse);
    });
  });
}
