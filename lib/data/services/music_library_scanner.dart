// =============================================================================
// ZEB Music Module — Audio Library Scanner, Health Diagnostics & Duplicate Finder
// Runs heavy file work off the UI thread with progress, cancel, and resume.
// =============================================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:zeb_player/core/music_host.dart';
import '../../features/music/domain/models/music_models.dart';
import '../../features/music/domain/services/cue_parser.dart';
import '../../features/music/domain/services/mojibake_detector.dart';
import 'music_channel.dart';

class ScanProgress {
  final int scanned;
  final int total;
  final String currentFile;
  final bool completed;
  final bool cancelled;

  const ScanProgress({
    required this.scanned,
    required this.total,
    this.currentFile = '',
    this.completed = false,
    this.cancelled = false,
  });
}

class MusicLibraryScanner {
  static const Set<String> _supportedAudioExts = <String>{
    'mp3',
    'm4a',
    'aac',
    'wma',
    'flac',
    'opus',
    'ogg',
    'wav',
    'alac',
    'ape',
    'dsf',
    'dff',
    'wv',
    'tta',
    'mpc',
    'ac3',
    'eac3',
    'dts',
    'truehd',
    'amr',
    'mid',
    'midi',
    'm4b',
  };

  bool _cancelRequested = false;

  void cancel() {
    _cancelRequested = true;
  }

  Future<({List<SongItem> songs, List<CueSheetData> cues})> scanDeviceLibrary({
    void Function(ScanProgress progress)? onProgress,
  }) async {
    _cancelRequested = false;
    final List<Map<String, dynamic>> rawRows =
        await MusicChannel.queryMediaStoreAudio();

    final List<SongItem> songs = <SongItem>[];
    final List<CueSheetData> cues = <CueSheetData>[];
    final Set<String> seenFolders = <String>{};

    for (int i = 0; i < rawRows.length; i++) {
      if (_cancelRequested) {
        onProgress?.call(
          ScanProgress(scanned: i, total: rawRows.length, cancelled: true),
        );
        break;
      }

      final Map<String, dynamic> row = rawRows[i];
      final String path = (row['path'] ?? '') as String;
      final String uri = (row['uri'] ?? path) as String;
      final String fileName = (row['fileName'] ?? _basename(path)) as String;
      final String ext = _extension(fileName);
      final int size = (row['size'] as num?)?.toInt() ?? 0;
      final int durationMs = (row['durationMs'] as num?)?.toInt() ?? 0;

      final String mediaKey = MusicMediaKey.forFile(
        path.isNotEmpty ? path : uri,
        sizeBytes: size,
      );

      final String folderPath = _dirname(path);
      final String folderName = _basename(folderPath);
      if (folderPath.isNotEmpty) seenFolders.add(folderPath);

      final String title = ((row['title'] as String?) ?? '').trim().isNotEmpty
          ? (row['title'] as String).trim()
          : _stripExt(fileName);
      final String artist = ((row['artist'] as String?) ?? '').trim().isNotEmpty
          ? (row['artist'] as String).trim()
          : 'Unknown Artist';
      final String album = ((row['album'] as String?) ?? '').trim().isNotEmpty
          ? (row['album'] as String).trim()
          : 'Unknown Album';

      final bool playable = _supportedAudioExts.contains(ext) && size > 0;
      final String reason = playable
          ? ''
          : size <= 0
          ? 'Empty or unreadable 0-byte file'
          : 'Unsupported container .$ext';

      final bool lossless = <String>{
        'flac',
        'alac',
        'wav',
        'ape',
        'dsf',
        'dff',
        'wv',
        'tta',
      }.contains(ext);

      String lyricsPath = '';
      if (path.isNotEmpty) {
        final String lrcCandidate = '${_stripExtPath(path)}.lrc';
        if (await File(lrcCandidate).exists()) {
          lyricsPath = lrcCandidate;
        }
      }

      String mojibake = '';
      if (MojibakeDetector.looksCorrupted(title) ||
          MojibakeDetector.looksCorrupted(artist) ||
          MojibakeDetector.looksCorrupted(album)) {
        mojibake = 'Possible text encoding corruption detected';
      }

      final String fpLite = '${size}_${durationMs ~/ 1000}_$ext';

      songs.add(
        SongItem(
          mediaKey: mediaKey,
          uri: uri,
          path: path,
          fileName: fileName,
          folderPath: folderPath,
          folderName: folderName,
          title: title,
          artist: artist,
          album: album,
          albumArtist: (row['albumArtist'] as String?) ?? '',
          genre: ((row['genre'] as String?) ?? '').isNotEmpty
              ? row['genre'] as String
              : 'Unknown Genre',
          composer: (row['composer'] as String?) ?? '',
          trackNo: (row['trackNo'] as num?)?.toInt() ?? 0,
          discNo: (row['discNo'] as num?)?.toInt() ?? 1,
          year: (row['year'] as num?)?.toInt() ?? 0,
          durationMs: durationMs,
          sizeBytes: size,
          bitrateKbps: (row['bitrateKbps'] as num?)?.toInt() ?? 0,
          sampleRateHz: (row['sampleRateHz'] as num?)?.toInt() ?? 44100,
          bitDepth: (row['bitDepth'] as num?)?.toInt() ?? 16,
          channels: (row['channels'] as num?)?.toInt() ?? 2,
          container: ext,
          codec: (row['codec'] as String?) ?? ext,
          isLossless: lossless,
          isPlayable: playable,
          playabilityReason: reason,
          artworkPath: (row['artworkPath'] as String?) ?? '',
          lyricsPath: lyricsPath,
          addedAtMs:
              (row['addedAtMs'] as num?)?.toInt() ??
              DateTime.now().millisecondsSinceEpoch,
          modifiedAtMs: (row['modifiedAtMs'] as num?)?.toInt() ?? 0,
          fingerprintLite: fpLite,
          mojibakeHint: mojibake,
        ),
      );

      if (i % 40 == 0 || i == rawRows.length - 1) {
        onProgress?.call(
          ScanProgress(
            scanned: i + 1,
            total: rawRows.length,
            currentFile: fileName,
            completed: i == rawRows.length - 1,
          ),
        );
        // Yield to UI event loop on large libraries
        await Future<void>.delayed(Duration.zero);
      }
    }

    // Discover CUE sheets in scanned folders
    for (final String dirPath in seenFolders) {
      if (_cancelRequested) break;
      try {
        final Directory d = Directory(dirPath);
        if (!await d.exists()) continue;
        await for (final FileSystemEntity entity in d.list(
          followLinks: false,
        )) {
          if (entity is File && entity.path.toLowerCase().endsWith('.cue')) {
            final String content = await entity.readAsString();
            cues.add(CueParser.parse(content));
          }
        }
      } on Object catch (e) {
        debugPrint('CUE scan skipped in $dirPath: $e');
      }
    }

    return (songs: songs, cues: cues);
  }

  /// Pure-Dart library health & duplicate analyzer (runs cleanly in compute/isolate).
  static LibraryHealthReport analyzeHealth(List<SongItem> songs) {
    int unplayable = 0;
    int missingArt = 0;
    int missingTags = 0;
    int missingLyrics = 0;
    int mojibake = 0;

    final List<LibraryHealthIssueItem> issues = <LibraryHealthIssueItem>[];
    final Map<String, List<SongItem>> byTagDuration =
        <String, List<SongItem>>{};
    final Map<String, List<SongItem>> byFingerprint =
        <String, List<SongItem>>{};

    for (final SongItem s in songs) {
      if (!s.isPlayable) {
        unplayable++;
        issues.add(
          LibraryHealthIssueItem(
            mediaKey: s.mediaKey,
            filePath: s.path,
            issueType: 'unplayable',
            detail: s.playabilityReason,
          ),
        );
      }
      if (s.artworkPath.isEmpty) missingArt++;
      if (!s.hasLyrics) missingLyrics++;
      if (s.artist == 'Unknown Artist' ||
          s.album == 'Unknown Album' ||
          s.year == 0) {
        missingTags++;
      }
      if (s.mojibakeHint.isNotEmpty) {
        mojibake++;
        issues.add(
          LibraryHealthIssueItem(
            mediaKey: s.mediaKey,
            filePath: s.path,
            issueType: 'mojibake',
            detail: 'Possible corrupted text encoding in "${s.title}"',
          ),
        );
      }

      final String tagKey =
          '${s.title.toLowerCase()}|${s.artist.toLowerCase()}|${s.durationMs ~/ 2000}';
      byTagDuration.putIfAbsent(tagKey, () => <SongItem>[]).add(s);

      if (s.fingerprintLite.isNotEmpty) {
        byFingerprint.putIfAbsent(s.fingerprintLite, () => <SongItem>[]).add(s);
      }
    }

    final List<DuplicateGroup> duplicates = <DuplicateGroup>[];
    final Set<String> reportedPairs = <String>{};

    byTagDuration.forEach((String k, List<SongItem> list) {
      if (list.length > 1) {
        final String sig = list.map((SongItem s) => s.mediaKey).join(',');
        if (reportedPairs.add(sig)) {
          duplicates.add(
            DuplicateGroup(
              reason: 'Matching Title + Artist + Duration',
              songs: list,
            ),
          );
        }
      }
    });

    byFingerprint.forEach((String k, List<SongItem> list) {
      if (list.length > 1) {
        final String sig = list.map((SongItem s) => s.mediaKey).join(',');
        if (reportedPairs.add(sig)) {
          duplicates.add(
            DuplicateGroup(
              reason: 'Matching File Size + Duration + Codec',
              songs: list,
            ),
          );
        }
      }
    });

    return LibraryHealthReport(
      totalSongs: songs.length,
      unplayableCount: unplayable,
      missingArtCount: missingArt,
      missingTagsCount: missingTags,
      missingLyricsCount: missingLyrics,
      mojibakeCount: mojibake,
      duplicates: duplicates,
      issues: issues,
    );
  }

  static String _basename(String p) {
    final int idx = p.lastIndexOf('/');
    return idx >= 0 ? p.substring(idx + 1) : p;
  }

  static String _dirname(String p) {
    final int idx = p.lastIndexOf('/');
    return idx > 0 ? p.substring(0, idx) : '';
  }

  static String _extension(String fileName) {
    final int idx = fileName.lastIndexOf('.');
    return idx >= 0 && idx < fileName.length - 1
        ? fileName.substring(idx + 1).toLowerCase()
        : '';
  }

  static String _stripExt(String fileName) {
    final int idx = fileName.lastIndexOf('.');
    return idx > 0 ? fileName.substring(0, idx) : fileName;
  }

  static String _stripExtPath(String path) {
    final int idx = path.lastIndexOf('.');
    return idx > 0 ? path.substring(0, idx) : path;
  }
}
