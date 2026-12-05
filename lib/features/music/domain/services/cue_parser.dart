// =============================================================================
// ZEB Music Module — CUE Sheet & M3U/M3U8/PLS Parser & Exporter
// =============================================================================

import '../models/music_models.dart';

class CueTrackEntry {
  final int trackNumber;
  final String title;
  final String performer;
  final Duration start;
  final Duration? end;

  const CueTrackEntry({
    required this.trackNumber,
    required this.title,
    required this.performer,
    required this.start,
    this.end,
  });
}

class CueSheetData {
  final String fileName;
  final String albumTitle;
  final String albumPerformer;
  final String genre;
  final int year;
  final List<CueTrackEntry> tracks;

  const CueSheetData({
    required this.fileName,
    required this.albumTitle,
    required this.albumPerformer,
    this.genre = '',
    this.year = 0,
    required this.tracks,
  });
}

class CueParser {
  static Duration parseCueTime(String mmSsFf) {
    final List<String> parts = mmSsFf.trim().split(':');
    if (parts.length != 3) return Duration.zero;
    final int mins = int.tryParse(parts[0]) ?? 0;
    final int secs = int.tryParse(parts[1]) ?? 0;
    final int frames = int.tryParse(parts[2]) ?? 0; // 75 frames per second
    final int ms = ((frames * 1000) / 75.0).round();
    return Duration(minutes: mins, seconds: secs, milliseconds: ms);
  }

  static String _unquote(String s) {
    final String t = s.trim();
    if (t.length >= 2 && t.startsWith('"') && t.endsWith('"')) {
      return t.substring(1, t.length - 1);
    }
    return t;
  }

  static CueSheetData parse(String content) {
    String fileName = '';
    String albumTitle = '';
    String albumPerformer = '';
    String genre = '';
    int year = 0;

    final List<CueTrackEntry> rawTracks = <CueTrackEntry>[];
    int? currentTrackNo;
    String currentTitle = '';
    String currentPerformer = '';
    Duration? currentIndex01;

    void flushTrack() {
      if (currentTrackNo != null && currentIndex01 != null) {
        rawTracks.add(
          CueTrackEntry(
            trackNumber: currentTrackNo,
            title: currentTitle.isNotEmpty
                ? currentTitle
                : 'Track $currentTrackNo',
            performer: currentPerformer.isNotEmpty
                ? currentPerformer
                : albumPerformer,
            start: currentIndex01,
          ),
        );
      }
    }

    for (final String rawLine in content.split(RegExp(r'\r?\n'))) {
      final String line = rawLine.trim();
      if (line.isEmpty) continue;
      final String upper = line.toUpperCase();

      if (upper.startsWith('REM GENRE ')) {
        genre = _unquote(line.substring(10));
      } else if (upper.startsWith('REM DATE ')) {
        year = int.tryParse(_unquote(line.substring(9))) ?? 0;
      } else if (upper.startsWith('FILE ')) {
        final Match? m = RegExp(r'^FILE\s+"([^"]+)"').firstMatch(line);
        if (m != null) fileName = m.group(1)!;
      } else if (upper.startsWith('TRACK ')) {
        flushTrack();
        final List<String> tokens = line.split(RegExp(r'\s+'));
        currentTrackNo = tokens.length >= 2 ? int.tryParse(tokens[1]) : null;
        currentTitle = '';
        currentPerformer = '';
        currentIndex01 = null;
      } else if (upper.startsWith('TITLE ')) {
        final String v = _unquote(line.substring(6));
        if (currentTrackNo == null) {
          albumTitle = v;
        } else {
          currentTitle = v;
        }
      } else if (upper.startsWith('PERFORMER ')) {
        final String v = _unquote(line.substring(10));
        if (currentTrackNo == null) {
          albumPerformer = v;
        } else {
          currentPerformer = v;
        }
      } else if (upper.startsWith('INDEX 01 ')) {
        currentIndex01 = parseCueTime(line.substring(9));
      }
    }
    flushTrack();

    final List<CueTrackEntry> resolved = <CueTrackEntry>[];
    for (int i = 0; i < rawTracks.length; i++) {
      final CueTrackEntry t = rawTracks[i];
      final Duration? nextStart = i + 1 < rawTracks.length
          ? rawTracks[i + 1].start
          : null;
      resolved.add(
        CueTrackEntry(
          trackNumber: t.trackNumber,
          title: t.title,
          performer: t.performer,
          start: t.start,
          end: nextStart,
        ),
      );
    }

    return CueSheetData(
      fileName: fileName,
      albumTitle: albumTitle,
      albumPerformer: albumPerformer,
      genre: genre,
      year: year,
      tracks: resolved,
    );
  }
}

class PlaylistFileCodec {
  static List<String> parseM3uPaths(String content) {
    final List<String> paths = <String>[];
    for (final String raw in content.split(RegExp(r'\r?\n'))) {
      final String line = raw.trim();
      if (line.isEmpty || line.startsWith('#')) continue;
      paths.add(line);
    }
    return paths;
  }

  static List<String> parsePlsPaths(String content) {
    final List<String> paths = <String>[];
    final RegExp fileRx = RegExp(r'^File\d+=(.+)$', caseSensitive: false);
    for (final String raw in content.split(RegExp(r'\r?\n'))) {
      final Match? m = fileRx.firstMatch(raw.trim());
      if (m != null) paths.add(m.group(1)!.trim());
    }
    return paths;
  }

  static String exportM3u8(String playlistName, List<SongItem> songs) {
    final StringBuffer sb = StringBuffer('#EXTM3U\n#PLAYLIST:$playlistName\n');
    for (final SongItem s in songs) {
      final int secs = (s.durationMs / 1000).round();
      sb.writeln('#EXTINF:$secs,${s.artist} - ${s.title}');
      sb.writeln(s.path.isNotEmpty ? s.path : s.uri);
    }
    return sb.toString();
  }

  static String exportPls(List<SongItem> songs) {
    final StringBuffer sb = StringBuffer('[playlist]\n');
    for (int i = 0; i < songs.length; i++) {
      final SongItem s = songs[i];
      final int idx = i + 1;
      sb.writeln('File$idx=${s.path.isNotEmpty ? s.path : s.uri}');
      sb.writeln('Title$idx=${s.artist} - ${s.title}');
      sb.writeln('Length$idx=${(s.durationMs / 1000).round()}');
    }
    sb.writeln('NumberOfEntries=${songs.length}');
    sb.writeln('Version=2');
    return sb.toString();
  }
}
