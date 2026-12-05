import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/live/live_channel.dart';
import 'package:zeb_player/features/live/live_geo.dart';

void main() {
  group('countries: any spelling is one country', () {
    test('pakistan in many spellings', () {
      for (final s in [
        'pakistan',
        'PAKISTAN',
        ' Pakistan ',
        'PaKiStAn',
        'PK',
        'pk',
        'pak',
        'پاکستان',
      ]) {
        expect(LiveGeo.country(s)?.name, 'Pakistan', reason: s);
      }
    });
    test('flag comes from the country code', () {
      expect(LiveGeo.country('pakistan')!.flag, '\u{1F1F5}\u{1F1F0}');
      expect(LiveGeo.flagEmoji('xx1'), '\u{1F310}');
    });
    test('short names and dotted names', () {
      expect(LiveGeo.country('U.S.A.')?.iso, 'US');
      expect(LiveGeo.country('uk')?.iso, 'GB');
      expect(LiveGeo.country('U.A.E')?.iso, 'AE');
      expect(LiveGeo.country('The Netherlands')?.iso, 'NL');
    });
    test('unknown or empty is not a country', () {
      expect(LiveGeo.country('Other'), isNull);
      expect(LiveGeo.country('  '), isNull);
    });
  });

  group('categories', () {
    test('spellings and synonyms give the same category', () {
      for (final s in ['news', 'NEWS', ' News ', 'Khabar']) {
        expect(LiveGeo.category(s).key, 'news', reason: s);
      }
      expect(LiveGeo.category('sport').name, 'Sports');
      expect(LiveGeo.category('CARTOONS').name, 'Kids');
      expect(LiveGeo.category('Islamic').name, 'Religious');
      expect(LiveGeo.category('').key, 'general');
    });
    test('a brand-new category keeps its own tidy name and one stable key', () {
      expect(LiveGeo.category('uRDU  fairy tales').name, 'Urdu Fairy Tales');
      expect(
        LiveGeo.category('Urdu Fairy Tales').key,
        LiveGeo.category('urdu fairy TALES').key,
      );
    });
  });

  group('live_now.json', () {
    final sample = jsonDecode('''
    {"generated_at":"2026-12-05T10:00:00Z","countries":[
      {"country":"pakistan","channels":[
        {"name":"A","url":"https://www.youtube.com/@a","video_id":"AAAAAAAAAAA","category":"news","subscribers":1200,"verified":true,"score":90},
        {"name":"NoVideo","url":"https://www.youtube.com/@b"}]},
      {"country":"PAKISTAN","channels":[
        {"name":"C","url":"https://www.youtube.com/@c","video_id":"CCCCCCCCCCC","category":"NEWS"},
        {"name":"Dup","url":"https://www.youtube.com/@a","video_id":"AAAAAAAAAAA"}]},
      {"country":"Other","channels":[
        {"name":"D","url":"https://youtu.be/DDDDDDDDDDD","category":"Kids","blocked_in":["pk"]},
        {"name":"E","url":"https://x.com","video_id":"EEEEEEEEEEE","available_in":["IN","US"],"logo":"https://x.com/l.png"}]}
    ]}''');

    test(
      'same country written two ways is merged, bad rows and duplicates are skipped',
      () {
        final snap = LiveSnapshot.parse(sample);
        expect(snap.channels.length, 4);
        final pk = snap.channels
            .where((c) => c.countryKey == 'pakistan')
            .toList();
        expect(pk.length, 2);
        expect(pk.first.iso, 'PK');
        expect(pk.map((c) => c.categoryKey).toSet().length, 1);
        expect(pk.first.name, 'A'); // higher score first
        expect(snap.generatedAt, isNotNull);
      },
    );

    test('video id is found inside the links when video_id is missing', () {
      final d = LiveSnapshot.parse(
        sample,
      ).channels.firstWhere((c) => c.name == 'D');
      expect(d.videoId, 'DDDDDDDDDDD');
    });

    test('blocked_in / available_in decide where a channel is shown', () {
      final snap = LiveSnapshot.parse(sample);
      final d = snap.channels.firstWhere((c) => c.name == 'D');
      final e = snap.channels.firstWhere((c) => c.name == 'E');
      expect(d.visibleIn('PK'), isFalse);
      expect(d.visibleIn('IN'), isTrue);
      expect(d.visibleIn(null), isTrue);
      expect(e.visibleIn('PK'), isFalse);
      expect(e.visibleIn('us'), isTrue);
      expect(e.logo, 'https://x.com/l.png');
      expect(e.iso, '');
    });

    test('both file shapes are read and garbage never throws', () {
      expect(
        LiveSnapshot.parse(
          jsonDecode(
            '{"channels":[{"name":"Z","url":"x","video_id":"ZZZZZZZZZZZ","country":"india"}]}',
          ),
        ).channels.single.iso,
        'IN',
      );
      expect(LiveSnapshot.parse(jsonDecode('[1,2,3]')).channels, isEmpty);
      expect(LiveSnapshot.parse(null).channels, isEmpty);
    });
  });

  group('kids, switched-off and skipped entries', () {
    final data = jsonDecode('''
    {"channels":[
      {"name":"K1","url":"https://www.youtube.com/@k1","video_id":"KKKKKKKKKKK","category":"kids","made_for_kids":true,"country":"pakistan"},
      {"name":"K2","url":"https://www.youtube.com/@k2","video_id":"LLLLLLLLLLL","category":"cartoons","country":"india"},
      {"name":"N1","url":"https://www.youtube.com/@n1","video_id":"NNNNNNNNNNN","category":"news","made_for_kids":"false"},
      {"name":"Off","url":"https://www.youtube.com/@off","video_id":"OOOOOOOOOOO","enabled":false},
      {"name":"Off2","url":"https://www.youtube.com/@off2","video_id":"PPPPPPPPPPP","active":"false"},
      {"name":"HandleOnly","url":"https://www.youtube.com/@handle"},
      {"name":"Twin","url":"https://www.youtube.com/@twin","video_id":"KKKKKKKKKKK"}
    ]}''');
    final snap = LiveSnapshot.parse(data);

    test('made_for_kids flag is read; the Kids category counts as kids too', () {
      final k1 = snap.channels.firstWhere((c) => c.name == 'K1');
      final k2 = snap.channels.firstWhere((c) => c.name == 'K2');
      final n1 = snap.channels.firstWhere((c) => c.name == 'N1');
      expect(k1.madeForKids, isTrue);
      expect(k1.treatAsKids, isTrue);
      expect(k2.madeForKids, isFalse);
      expect(k2.treatAsKids, isTrue); // category kids, flag missing
      expect(n1.madeForKids, isFalse); // the text "false" is false
      expect(n1.treatAsKids, isFalse);
    });

    test('switched-off entries are not shown', () {
      final names = snap.channels.map((c) => c.name).toSet();
      expect(names, {'K1', 'K2', 'N1'});
    });

    test('nothing is dropped silently: every skipped entry has a reason', () {
      final byName = {for (final e in snap.skipped) e.name: e.reason};
      expect(byName.keys.toSet(), {'Off', 'Off2', 'HandleOnly', 'Twin'});
      expect(byName['Off'], contains('switched off'));
      expect(byName['HandleOnly'], contains('no YouTube video id'));
      expect(byName['Twin'], contains('twice'));
    });

    test('an empty list is a normal, working result (zero live channels)', () {
      final empty = LiveSnapshot.parse(jsonDecode('{"channels":[]}'));
      expect(empty.channels, isEmpty);
      expect(empty.skipped, isEmpty);
    });
  });
}
