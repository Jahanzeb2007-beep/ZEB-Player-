import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zeb_player/engines/player_engine.dart' show ChapterInfo;
import 'package:zeb_player/features/player/chapter_tools.dart';

ChapterInfo _c(String t, int sec) => ChapterInfo(
  title: t,
  start: Duration(seconds: sec),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'mergeChapters sorts and drops a chapter less than 1 s from the previous one',
    () {
      final List<ChapterInfo> out = mergeChapters(
        <ChapterInfo>[_c('Intro', 0), _c('Fight', 600)],
        <ChapterInfo>[
          _c('Mine', 300),
          const ChapterInfo(
            title: 'Same spot',
            start: Duration(seconds: 600, milliseconds: 400),
          ),
        ],
      );
      expect(out.map((ChapterInfo c) => c.start.inSeconds).toList(), <int>[
        0,
        300,
        600,
      ]);
      expect(out.last.title, 'Fight');
    },
  );

  test('chapterIndexAt finds the chapter playing now', () {
    final List<ChapterInfo> list = <ChapterInfo>[_c('A', 10), _c('B', 100)];
    expect(chapterIndexAt(list, const Duration(seconds: 5)), -1);
    expect(chapterIndexAt(list, const Duration(seconds: 10)), 0);
    expect(chapterIndexAt(list, const Duration(seconds: 99)), 0);
    expect(chapterIndexAt(list, const Duration(seconds: 100)), 1);
    expect(
      chapterIndexAt(const <ChapterInfo>[], const Duration(seconds: 1)),
      -1,
    );
  });

  test(
    'autoChapters splits long movies in even parts and skips short ones',
    () {
      final List<ChapterInfo> parts = autoChapters(const Duration(minutes: 80));
      expect(parts.length, 8);
      expect(parts.first.start, Duration.zero);
      expect(parts[1].start, const Duration(minutes: 10));
      expect(parts.last.title, 'Part 8');
      expect(autoChapters(const Duration(minutes: 3)), isEmpty);
    },
  );

  test(
    'ChapterStore saves and loads my chapters, titles may contain |',
    () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await ChapterStore.save('content://v/1', <ChapterInfo>[
        _c('Best | scene', 90),
        _c('Ending', 30),
      ]);
      final List<ChapterInfo> back = await ChapterStore.load('content://v/1');
      expect(back.map((ChapterInfo c) => c.title).toList(), <String>[
        'Ending',
        'Best | scene',
      ]);
      expect(back.first.start, const Duration(seconds: 30));
      await ChapterStore.save('content://v/1', const <ChapterInfo>[]);
      expect(await ChapterStore.load('content://v/1'), isEmpty);
    },
  );
}
