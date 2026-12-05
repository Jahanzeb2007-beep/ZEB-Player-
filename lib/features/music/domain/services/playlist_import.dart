// =============================================================================
// ZEB Music Module — Playlist Importer (PLS / M3U / M3U8)
// Pure Dart. Parses a playlist file and matches every entry against the songs
// already in the library (by full path, then file name, then "artist - title").
// =============================================================================

import '../models/music_models.dart';
import '../../../../core/stability/ignored_error.dart';

class PlaylistImportResult {
  final String name;
  final List<String> mediaKeys;
  final int totalEntries;
  final List<String> unmatched;

  const PlaylistImportResult({
    required this.name,
    required this.mediaKeys,
    required this.totalEntries,
    required this.unmatched,
  });

  int get matchedCount => mediaKeys.length;
}

class _Entry {
  final String path;
  final String title;
  const _Entry(this.path, this.title);
}

class PlaylistImporter {
  static final RegExp _norm = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

  static bool isPlaylistFileName(String name) {
    final String n = name.toLowerCase();
    return n.endsWith('.m3u') || n.endsWith('.m3u8') || n.endsWith('.pls');
  }

  static String _key(String s) => s.toLowerCase().replaceAll(_norm, '');

  static String _cleanPath(String raw) {
    String p = raw.trim();
    if (p.startsWith('file://')) {
      p = p.substring(7);
      try {
        p = Uri.decodeFull(p);
      } on Object catch (caught) {
        ignoredError('playlist_import._cleanPath', caught);
      }
    }
    return p.replaceAll('\\', '/');
  }

  static String _baseName(String path) {
    final String p = _cleanPath(path);
    final int i = p.lastIndexOf('/');
    return (i >= 0 ? p.substring(i + 1) : p).toLowerCase();
  }

  static List<_Entry> _parseM3u(String text) {
    final List<_Entry> out = <_Entry>[];
    String pendingTitle = '';
    for (final String raw in text.split(RegExp(r'\r?\n'))) {
      final String line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith('#')) {
        if (line.toUpperCase().startsWith('#EXTINF:')) {
          final int comma = line.indexOf(',');
          pendingTitle = comma >= 0 ? line.substring(comma + 1).trim() : '';
        }
        continue;
      }
      out.add(_Entry(line, pendingTitle));
      pendingTitle = '';
    }
    return out;
  }

  static List<_Entry> _parsePls(String text) {
    final Map<int, String> files = <int, String>{};
    final Map<int, String> titles = <int, String>{};
    final RegExp fileRx = RegExp(r'^File(\d+)=(.*)$', caseSensitive: false);
    final RegExp titleRx = RegExp(r'^Title(\d+)=(.*)$', caseSensitive: false);
    for (final String raw in text.split(RegExp(r'\r?\n'))) {
      final String line = raw.trim();
      final Match? f = fileRx.firstMatch(line);
      if (f != null) {
        files[int.parse(f.group(1)!)] = f.group(2)!.trim();
        continue;
      }
      final Match? t = titleRx.firstMatch(line);
      if (t != null) titles[int.parse(t.group(1)!)] = t.group(2)!.trim();
    }
    final List<int> order = files.keys.toList()..sort();
    return <_Entry>[
      for (final int i in order) _Entry(files[i]!, titles[i] ?? ''),
    ];
  }

  static String _nameFromFile(String fileName, String text) {
    for (final String raw in text.split(RegExp(r'\r?\n'))) {
      final String line = raw.trim();
      if (line.toUpperCase().startsWith('#PLAYLIST:')) {
        final String v = line.substring(10).trim();
        if (v.isNotEmpty) return v;
      }
    }
    final int dot = fileName.lastIndexOf('.');
    final String base = dot > 0 ? fileName.substring(0, dot) : fileName;
    return base.trim().isEmpty ? 'Imported playlist' : base.trim();
  }

  static int _commonTail(String a, String b) {
    final List<String> x = a.split('/');
    final List<String> y = b.split('/');
    int n = 0;
    while (n < x.length &&
        n < y.length &&
        x[x.length - 1 - n] == y[y.length - 1 - n]) {
      n++;
    }
    return n;
  }

  /// [fileName] decides the format (.pls vs m3u/m3u8) and the default name.
  static PlaylistImportResult parse({
    required String fileName,
    required String text,
    required List<SongItem> library,
  }) {
    final bool isPls =
        fileName.toLowerCase().endsWith('.pls') ||
        text.trimLeft().toLowerCase().startsWith('[playlist]');
    final List<_Entry> entries = isPls ? _parsePls(text) : _parseM3u(text);

    final Map<String, SongItem> byPath = <String, SongItem>{};
    final Map<String, List<SongItem>> byBase = <String, List<SongItem>>{};
    final Map<String, SongItem> byArtistTitle = <String, SongItem>{};
    final Map<String, SongItem> byTitle = <String, SongItem>{};
    final Map<String, int> titleCount = <String, int>{};

    for (final SongItem s in library) {
      if (s.path.isNotEmpty) byPath[_cleanPath(s.path).toLowerCase()] = s;
      byPath[_cleanPath(s.uri).toLowerCase()] = s;
      final String base = s.fileName.isNotEmpty
          ? s.fileName.toLowerCase()
          : _baseName(s.path);
      byBase.putIfAbsent(base, () => <SongItem>[]).add(s);
      byArtistTitle.putIfAbsent(_key('${s.artist} - ${s.title}'), () => s);
      final String tk = _key(s.title);
      byTitle.putIfAbsent(tk, () => s);
      titleCount[tk] = (titleCount[tk] ?? 0) + 1;
    }

    final List<String> keys = <String>[];
    final List<String> unmatched = <String>[];
    final Set<String> seen = <String>{};

    for (final _Entry e in entries) {
      final String clean = _cleanPath(e.path);
      SongItem? hit = byPath[clean.toLowerCase()];

      if (hit == null) {
        final List<SongItem>? cands = byBase[_baseName(clean)];
        if (cands != null && cands.isNotEmpty) {
          if (cands.length == 1) {
            hit = cands.first;
          } else {
            SongItem best = cands.first;
            int bestScore = -1;
            for (final SongItem c in cands) {
              final int sc = _commonTail(
                clean.toLowerCase(),
                _cleanPath(c.path).toLowerCase(),
              );
              if (sc > bestScore) {
                best = c;
                bestScore = sc;
              }
            }
            hit = best;
          }
        }
      }

      if (hit == null && e.title.isNotEmpty) {
        hit = byArtistTitle[_key(e.title)];
        if (hit == null) {
          final String tk = _key(e.title);
          if ((titleCount[tk] ?? 0) == 1) hit = byTitle[tk];
        }
      }

      if (hit != null) {
        // Keep duplicates out: a playlist file may list the same song twice.
        if (seen.add(hit.mediaKey)) keys.add(hit.mediaKey);
      } else {
        unmatched.add(e.title.isNotEmpty ? e.title : clean);
      }
    }

    return PlaylistImportResult(
      name: _nameFromFile(fileName, text),
      mediaKeys: keys,
      totalEntries: entries.length,
      unmatched: unmatched,
    );
  }

  /// Safe file name for Save-As dialogs.
  static String safeFileName(String playlistName, String extension) {
    String base = playlistName.replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_').trim();
    if (base.isEmpty) base = 'playlist';
    return '$base.$extension';
  }
}
