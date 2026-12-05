import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';
import 'package:zeb_player/features/music/domain/services/cue_parser.dart';
import 'package:zeb_player/features/music/domain/services/playlist_import.dart';

SongItem _song(String key, String path, String artist, String title) =>
    SongItem(
      mediaKey: key,
      uri: 'content://media/$key',
      path: path,
      fileName: path.split('/').last,
      folderPath: path.substring(0, path.lastIndexOf('/')),
      folderName: 'Music',
      title: title,
      artist: artist,
      durationMs: 200000,
    );

void main() {
  final List<SongItem> lib = <SongItem>[
    _song('a', '/storage/emulated/0/Music/Tajdar.mp3', 'Atif', 'Tajdar'),
    _song('b', '/storage/emulated/0/Music/Rock/Song B.flac', 'Band', 'Song B'),
    _song('c', '/storage/emulated/0/Music/Other/Song B.flac', 'Band', 'Song B'),
  ];

  test(
    'Imports M3U8 by exact path and file name, skips unknown, de-duplicates',
    () {
      const String m3u = '''
#EXTM3U
#PLAYLIST:Road Trip
#EXTINF:200,Atif - Tajdar
/storage/emulated/0/Music/Tajdar.mp3
#EXTINF:200,Band - Song B
C:\\Old PC\\Music\\Rock\\Song B.flac
/storage/emulated/0/Music/Tajdar.mp3
/nowhere/ghost.mp3
''';
      final PlaylistImportResult r = PlaylistImporter.parse(
        fileName: 'x.m3u8',
        text: m3u,
        library: lib,
      );
      expect(r.name, 'Road Trip');
      expect(r.totalEntries, 4);
      expect(r.mediaKeys, <String>['a', 'b']); // Rock/Song B wins on path tail
      expect(r.unmatched.length, 1);
    },
  );

  test('Imports PLS with titles and falls back to artist - title', () {
    const String pls = '''
[playlist]
File1=/old/location/whatever.mp3
Title1=Atif - Tajdar
File2=file:///storage/emulated/0/Music/Rock/Song%20B.flac
Title2=Band - Song B
NumberOfEntries=2
Version=2
''';
    final PlaylistImportResult r = PlaylistImporter.parse(
      fileName: 'Favs.pls',
      text: pls,
      library: lib,
    );
    expect(r.name, 'Favs');
    expect(r.mediaKeys, <String>['a', 'b']);
  });

  test('Export then import round-trips', () {
    final String out = PlaylistFileCodec.exportM3u8(
      'Mix',
      lib.take(2).toList(),
    );
    final PlaylistImportResult r = PlaylistImporter.parse(
      fileName: 'Mix.m3u8',
      text: out,
      library: lib,
    );
    expect(r.mediaKeys, <String>['a', 'b']);
    expect(r.name, 'Mix');
  });

  test('safeFileName strips illegal characters', () {
    expect(PlaylistImporter.safeFileName('a/b:c', 'm3u8'), 'a_b_c.m3u8');
  });
}
