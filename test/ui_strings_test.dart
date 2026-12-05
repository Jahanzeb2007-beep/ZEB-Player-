import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/core/l10n/ui_strings.dart';
import 'package:zeb_player/engines/player_engine.dart';

void main() {
  test('English is the base text', () {
    expect(UiStrings(const Locale('en')).childLock, 'Child lock');
    expect(UiStrings(const Locale('en')).videosCount(3), '3 videos');
  });

  test('Every translated language has all keys and differs from English', () {
    final en = UiStrings(const Locale('en'));
    for (final code in UiStrings.translatedCodes) {
      if (code == 'en') continue;
      final t = UiStrings(Locale(code));
      expect(t.childLock, isNot(en.childLock), reason: '$code childLock');
      expect(t.search, isNot(en.search), reason: '$code search');
      expect(t.videosCount(5), contains('5'), reason: '$code videosCount');
    }
  });

  test('Languages without player text fall back to English', () {
    expect(UiStrings(const Locale('xh')).childLock, 'Child lock');
  });

  test('Video title drops extensions and underscores', () {
    final v = Video({
      'name': 'Prmovies-CSI_Sanatan_Hindi_Dubbed_720p.mkv.mp4',
      'uri': 'content://x/1',
      'path': '/storage/emulated/0/Movies/a.mp4',
    });
    expect(v.title, 'Prmovies-CSI Sanatan Hindi Dubbed 720p');
    expect(v.folderName, 'Movies');
  });

  test(
    'Folder falls back to the MediaStore bucket when the path is hidden',
    () {
      final v = Video({
        'name': 'a.mp4',
        'uri': 'content://x/2',
        'path': '',
        'bucket': 'Download',
        'duration': '65000',
        'size': '1048576',
      });
      expect(v.folderName, 'Download');
      expect(v.durationMs, 65000);
      expect(v.size, 1048576);
    },
  );
}
