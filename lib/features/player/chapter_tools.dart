import 'package:shared_preferences/shared_preferences.dart';

import '../../engines/player_engine.dart' show ChapterInfo;
import '../../core/stability/ignored_error.dart';

/// Chapters from the file and the viewer's own chapters, shown as one sorted list.
/// Two chapters closer than one second are treated as the same place (the first one stays).
List<ChapterInfo> mergeChapters(
  List<ChapterInfo> fromFile,
  List<ChapterInfo> mine,
) {
  final List<ChapterInfo> all = <ChapterInfo>[...fromFile, ...mine]
    ..sort((ChapterInfo a, ChapterInfo b) => a.start.compareTo(b.start));
  final List<ChapterInfo> out = <ChapterInfo>[];
  for (final ChapterInfo c in all) {
    if (out.isNotEmpty &&
        (c.start - out.last.start).inMilliseconds.abs() < 1000)
      continue;
    out.add(c);
  }
  return out;
}

/// Index of the chapter playing at [pos], or -1 before the first chapter.
int chapterIndexAt(List<ChapterInfo> list, Duration pos) {
  int cur = -1;
  for (int i = 0; i < list.length; i++) {
    if (list[i].start <= pos) {
      cur = i;
    } else {
      break;
    }
  }
  return cur;
}

/// Even parts for a long movie that has no chapters ("Part 1" ... "Part 8").
/// Movies shorter than 4 minutes get none.
List<ChapterInfo> autoChapters(Duration total, {int parts = 8}) {
  if (total < const Duration(minutes: 4) || parts < 2)
    return const <ChapterInfo>[];
  final int step = total.inMilliseconds ~/ parts;
  return <ChapterInfo>[
    for (int i = 0; i < parts; i++)
      ChapterInfo(
        title: 'Part ${i + 1}',
        start: Duration(milliseconds: step * i),
      ),
  ];
}

/// The viewer's own chapters, saved on the phone for each video (no internet, no account).
class ChapterStore {
  ChapterStore._();

  static String _key(String uri) => 'zeb_my_chapters_v1:$uri';

  static Future<List<ChapterInfo>> load(String uri) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final List<String> rows = p.getStringList(_key(uri)) ?? const <String>[];
      final List<ChapterInfo> out = <ChapterInfo>[];
      for (final String r in rows) {
        final int cut = r.indexOf('|');
        if (cut <= 0) continue;
        final int? ms = int.tryParse(r.substring(0, cut));
        if (ms == null || ms < 0) continue;
        final String title = r.substring(cut + 1).trim();
        out.add(
          ChapterInfo(
            title: title.isEmpty ? 'Chapter' : title,
            start: Duration(milliseconds: ms),
          ),
        );
      }
      out.sort((ChapterInfo a, ChapterInfo b) => a.start.compareTo(b.start));
      return out;
    } on Object catch (_) {
      return const <ChapterInfo>[];
    }
  }

  static Future<void> save(String uri, List<ChapterInfo> list) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      if (list.isEmpty) {
        await p.remove(_key(uri));
      } else {
        await p.setStringList(_key(uri), <String>[
          for (final ChapterInfo c in list)
            '${c.start.inMilliseconds}|${c.title}',
        ]);
      }
    } on Object catch (caught) {
      ignoredError('chapter_tools.save', caught);
    }
  }
}
