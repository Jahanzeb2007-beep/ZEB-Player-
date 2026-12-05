import 'package:drift/drift.dart';

import 'library_tables.dart';
import 'music_library_tables.dart';

part 'library_database.g.dart';

/// One file found by the scanner (before it is stored).
class ScannedFile {
  const ScannedFile({
    required this.uri,
    required this.fileName,
    required this.folderPath,
    required this.size,
    required this.modifiedAt,
    this.type = 'video',
    this.durationMs = 0,
    this.mime,
    this.mediaKey,
  });

  final String uri;
  final String fileName;
  final String folderPath;
  final int size;

  /// Milliseconds since epoch.
  final int modifiedAt;
  final String type;
  final int durationMs;
  final String? mime;
  final String? mediaKey;

  ScannedFile withKey(String key) => ScannedFile(
    uri: uri,
    fileName: fileName,
    folderPath: folderPath,
    size: size,
    modifiedAt: modifiedAt,
    type: type,
    durationMs: durationMs,
    mime: mime,
    mediaKey: key,
  );
}

class SubtitleHit {
  const SubtitleHit(this.mediaId, this.fileName, this.startMs, this.text);
  final int mediaId;
  final String fileName;
  final int startMs;
  final String text;
}

@DriftDatabase(
  tables: [
    Folders, MediaItems, MediaTracks, SubtitleFiles, SubtitleCues, SceneMarkers,
    Thumbnails, Artists, Genres, Albums, Songs, LibraryMeta,
    // ZEB Music (schema v2, additive)
    MusicTrackMeta, CueSheets, CueTracks, WaveformPeaks, LibraryHealthIssues,
  ],
)
class LibraryDatabase extends _$LibraryDatabase {
  LibraryDatabase(super.e);

  /// True when SQLite FTS5 is available in this build. If it is not, search quietly
  /// falls back to LIKE queries (slower, but it still works).
  bool ftsReady = false;

  /// Every schema change is a numbered migration. Never drop user data here: user data
  /// lives in the other database, and this one can be rebuilt by a rescan anyway.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _createFts();
    },
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // ZEB Music: only new tables, nothing existing is touched.
        await MusicLibraryMigration.applyV2(m, [
          musicTrackMeta,
          cueSheets,
          cueTracks,
          waveformPeaks,
          libraryHealthIssues,
        ]);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      final rows = await customSelect(
        "SELECT name FROM sqlite_master WHERE type='table' AND name='search_index'",
      ).get();
      ftsReady = rows.isNotEmpty;
      if (!ftsReady) ftsReady = await _createFts();
    },
  );

  Future<bool> _createFts() async {
    try {
      await customStatement(
        "CREATE VIRTUAL TABLE IF NOT EXISTS search_index USING fts5("
        "file_name, title, artist, album, tokenize='unicode61 remove_diacritics 2')",
      );
      await customStatement(
        "CREATE VIRTUAL TABLE IF NOT EXISTS subtitle_cues_fts USING fts5("
        "text, content='subtitle_cues', content_rowid='id', tokenize='unicode61 remove_diacritics 2')",
      );
      await customStatement(
        'CREATE TRIGGER IF NOT EXISTS subtitle_cues_ai AFTER INSERT ON subtitle_cues BEGIN '
        'INSERT INTO subtitle_cues_fts(rowid, text) VALUES (new.id, new.text); END',
      );
      await customStatement(
        'CREATE TRIGGER IF NOT EXISTS subtitle_cues_ad AFTER DELETE ON subtitle_cues BEGIN '
        "INSERT INTO subtitle_cues_fts(subtitle_cues_fts, rowid, text) VALUES('delete', old.id, old.text); END",
      );
      await customStatement(
        'CREATE TRIGGER IF NOT EXISTS subtitle_cues_au AFTER UPDATE ON subtitle_cues BEGIN '
        "INSERT INTO subtitle_cues_fts(subtitle_cues_fts, rowid, text) VALUES('delete', old.id, old.text); "
        'INSERT INTO subtitle_cues_fts(rowid, text) VALUES (new.id, new.text); END',
      );
      await into(libraryMeta).insertOnConflictUpdate(
        LibraryMetaCompanion.insert(key: 'fts5', value: '1'),
      );
      return true;
    } on Object catch (_) {
      await into(libraryMeta).insertOnConflictUpdate(
        LibraryMetaCompanion.insert(key: 'fts5', value: '0'),
      );
      return false;
    }
  }

  // ------------------------------------------------------------------ scanning

  /// uri -> (size, modifiedAt) of everything stored, for incremental scans.
  Future<Map<String, ({int id, int size, int modifiedAt, bool missing})>>
  knownStamps() async {
    final rows =
        await (selectOnly(mediaItems)..addColumns([
              mediaItems.id,
              mediaItems.uri,
              mediaItems.size,
              mediaItems.modifiedAt,
              mediaItems.isMissing,
            ]))
            .get();
    return {
      for (final r in rows)
        r.read(mediaItems.uri)!: (
          id: r.read(mediaItems.id)!,
          size: r.read(mediaItems.size)!,
          modifiedAt: r.read(mediaItems.modifiedAt)!,
          missing: r.read(mediaItems.isMissing) ?? false,
        ),
    };
  }

  Future<Map<String, int>> _ensureFolders(Iterable<String> paths) async {
    final existing = {
      for (final f in await select(folders).get()) f.path: f.id,
    };
    final missing = paths
        .toSet()
        .where((p) => !existing.containsKey(p))
        .toList();
    if (missing.isNotEmpty) {
      await batch((b) {
        for (final p in missing) {
          final trimmed = p.endsWith('/') ? p.substring(0, p.length - 1) : p;
          final name = trimmed.contains('/')
              ? trimmed.substring(trimmed.lastIndexOf('/') + 1)
              : trimmed;
          b.insert(
            folders,
            FoldersCompanion.insert(path: p, name: name.isEmpty ? p : name),
            mode: InsertMode.insertOrIgnore,
          );
        }
      });
      for (final f in await select(folders).get()) {
        existing[f.path] = f.id;
      }
    }
    return existing;
  }

  /// Inserts new files and updates changed ones (same row id, so tracks and subtitle
  /// links stay valid). Runs in one transaction. Returns the number of rows written.
  Future<int> upsertFiles(List<ScannedFile> files) async {
    if (files.isEmpty) return 0;
    return transaction(() async {
      final folderIds = await _ensureFolders(files.map((f) => f.folderPath));
      await batch((b) {
        for (final f in files) {
          final fresh = MediaItemsCompanion.insert(
            mediaKey: f.mediaKey ?? 'p:${f.size}:${f.uri}',
            uri: f.uri,
            fileName: f.fileName,
            folderId: Value(folderIds[f.folderPath]),
            type: Value(f.type),
            size: Value(f.size),
            durationMs: Value(f.durationMs),
            modifiedAt: Value(f.modifiedAt),
            mime: Value(f.mime),
            isMissing: const Value(false),
          );
          // On update: keep id, added date and the "new" flag as they are.
          final changed = MediaItemsCompanion(
            mediaKey: Value(f.mediaKey ?? 'p:${f.size}:${f.uri}'),
            fileName: Value(f.fileName),
            folderId: Value(folderIds[f.folderPath]),
            type: Value(f.type),
            size: Value(f.size),
            durationMs: Value(f.durationMs),
            modifiedAt: Value(f.modifiedAt),
            mime: Value(f.mime),
            isMissing: const Value(false),
          );
          b.insert(
            mediaItems,
            fresh,
            onConflict: DoUpdate((_) => changed, target: [mediaItems.uri]),
          );
        }
      });
      final ids =
          await (selectOnly(mediaItems)
                ..addColumns([mediaItems.id])
                ..where(mediaItems.uri.isIn(files.map((f) => f.uri))))
              .map((r) => r.read(mediaItems.id)!)
              .get();
      await _reindex(ids);
      return files.length;
    });
  }

  /// Marks files that were not seen in the latest scan as missing (never deletes them,
  /// so a removed SD card does not lose its metadata), and un-marks files that came back.
  Future<void> applySeen({
    required Set<String> seenUris,
    required Map<String, ({int id, int size, int modifiedAt, bool missing})>
    known,
  }) async {
    final goneIds = <int>[];
    final backIds = <int>[];
    known.forEach((uri, v) {
      final seen = seenUris.contains(uri);
      if (!seen && !v.missing) goneIds.add(v.id);
      if (seen && v.missing) backIds.add(v.id);
    });
    await transaction(() async {
      for (var i = 0; i < goneIds.length; i += 500) {
        final chunk = goneIds.sublist(
          i,
          i + 500 > goneIds.length ? goneIds.length : i + 500,
        );
        await (update(mediaItems)..where((t) => t.id.isIn(chunk))).write(
          const MediaItemsCompanion(isMissing: Value(true)),
        );
      }
      for (var i = 0; i < backIds.length; i += 500) {
        final chunk = backIds.sublist(
          i,
          i + 500 > backIds.length ? backIds.length : i + 500,
        );
        await (update(mediaItems)..where((t) => t.id.isIn(chunk))).write(
          const MediaItemsCompanion(isMissing: Value(false)),
        );
      }
      await customStatement(
        'UPDATE folders SET item_count = (SELECT COUNT(*) FROM media_items '
        'WHERE media_items.folder_id = folders.id AND media_items.is_missing = 0)',
      );
    });
  }

  Future<void> _reindex(List<int> ids) async {
    if (!ftsReady || ids.isEmpty) return;
    for (var i = 0; i < ids.length; i += 400) {
      final chunk = ids.sublist(i, i + 400 > ids.length ? ids.length : i + 400);
      final marks = List.filled(chunk.length, '?').join(',');
      final rows = await customSelect(
        'SELECT m.id AS id, m.file_name AS file_name, s.title AS title, ar.name AS artist, al.title AS album '
        'FROM media_items m LEFT JOIN songs s ON s.media_id = m.id '
        'LEFT JOIN artists ar ON ar.id = s.artist_id LEFT JOIN albums al ON al.id = s.album_id '
        'WHERE m.id IN ($marks)',
        variables: [for (final id in chunk) Variable.withInt(id)],
      ).get();
      for (final r in rows) {
        final id = r.read<int>('id');
        await customStatement('DELETE FROM search_index WHERE rowid = ?', [id]);
        await customStatement(
          'INSERT INTO search_index(rowid, file_name, title, artist, album) VALUES (?,?,?,?,?)',
          [
            id,
            r.read<String>('file_name'),
            r.readNullable<String>('title') ?? '',
            r.readNullable<String>('artist') ?? '',
            r.readNullable<String>('album') ?? '',
          ],
        );
      }
    }
  }

  // ------------------------------------------------------------------ reading

  /// One page of the library. Never loads everything at once.
  Future<List<MediaItemRow>> pageMedia({
    String type = 'video',
    int? folderId,
    String sort = 'added', // added | name | duration | size
    bool descending = true,
    int limit = 100,
    int offset = 0,
  }) {
    final q = select(mediaItems)
      ..where((t) {
        Expression<bool> w = t.type.equals(type) & t.isMissing.equals(false);
        if (folderId != null) w = w & t.folderId.equals(folderId);
        return w;
      })
      ..orderBy([
        (t) {
          final col = switch (sort) {
            'name' => t.fileName as Expression<Object>,
            'duration' => t.durationMs,
            'size' => t.size,
            _ => t.addedAt,
          };
          return OrderingTerm(
            expression: col,
            mode: descending ? OrderingMode.desc : OrderingMode.asc,
          );
        },
        (t) => OrderingTerm.asc(t.id),
      ])
      ..limit(limit, offset: offset);
    return q.get();
  }

  Stream<List<FolderRow>> watchFolders() =>
      (select(folders)
            ..where((f) => f.itemCount.isBiggerThanValue(0))
            ..orderBy([(f) => OrderingTerm.asc(f.name)]))
          .watch();

  Future<void> clearNewFlag(int mediaId) =>
      (update(mediaItems)..where((t) => t.id.equals(mediaId))).write(
        const MediaItemsCompanion(isNew: Value(false)),
      );

  static String ftsQuery(String input) {
    final tokens = input
        .split(RegExp(r'\s+'))
        .map((t) => t.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), ''))
        .where((t) => t.isNotEmpty)
        .toList();
    return tokens.map((t) => '"$t"*').join(' ');
  }

  /// Search by file name, title, artist and album.
  Future<List<MediaItemRow>> search(String input, {int limit = 50}) async {
    final fts = ftsQuery(input);
    if (fts.isEmpty) return [];
    if (ftsReady) {
      try {
        final rows = await customSelect(
          'SELECT m.* FROM search_index JOIN media_items m ON m.id = search_index.rowid '
          'WHERE search_index MATCH ? AND m.is_missing = 0 ORDER BY rank LIMIT ?',
          variables: [Variable.withString(fts), Variable.withInt(limit)],
          readsFrom: {mediaItems},
        ).get();
        return rows.map((r) => mediaItems.map(r.data)).toList();
      } on Object catch (_) {
        // fall through to LIKE
      }
    }
    final like = '%${input.trim().replaceAll('%', '').replaceAll('_', '')}%';
    return (select(mediaItems)
          ..where((t) => t.fileName.like(like) & t.isMissing.equals(false))
          ..limit(limit))
        .get();
  }

  // ----------------------------------------------------------------- subtitles

  Future<int> addSubtitleFile(
    int mediaId,
    String path, {
    String? format,
    String? language,
    String? encoding,
  }) => into(subtitleFiles).insert(
    SubtitleFilesCompanion.insert(
      mediaId: mediaId,
      path: path,
      format: Value(format),
      language: Value(language),
      encoding: Value(encoding),
    ),
  );

  /// Replaces all cues of one subtitle file in one transaction (batch insert).
  Future<void> replaceCues(
    int subtitleFileId,
    List<({int startMs, int endMs, String text})> cues,
  ) {
    return transaction(() async {
      await (delete(
        subtitleCues,
      )..where((c) => c.subtitleFileId.equals(subtitleFileId))).go();
      await batch((b) {
        b.insertAll(subtitleCues, [
          for (final c in cues)
            SubtitleCuesCompanion.insert(
              subtitleFileId: subtitleFileId,
              startMs: c.startMs,
              endMs: c.endMs,
              cueText: c.text,
            ),
        ]);
      });
    });
  }

  /// Search dialogue lines and jump to the moment.
  Future<List<SubtitleHit>> searchSubtitles(
    String input, {
    int limit = 50,
  }) async {
    final fts = ftsQuery(input);
    if (fts.isEmpty) return [];
    final List<QueryRow> rows;
    if (ftsReady) {
      rows = await customSelect(
        'SELECT sf.media_id AS media_id, m.file_name AS file_name, c.start_ms AS start_ms, c.text AS text '
        'FROM subtitle_cues_fts JOIN subtitle_cues c ON c.id = subtitle_cues_fts.rowid '
        'JOIN subtitle_files sf ON sf.id = c.subtitle_file_id JOIN media_items m ON m.id = sf.media_id '
        'WHERE subtitle_cues_fts MATCH ? ORDER BY rank LIMIT ?',
        variables: [Variable.withString(fts), Variable.withInt(limit)],
      ).get();
    } else {
      final like = '%${input.trim().replaceAll('%', '').replaceAll('_', '')}%';
      rows = await customSelect(
        'SELECT sf.media_id AS media_id, m.file_name AS file_name, c.start_ms AS start_ms, c.text AS text '
        'FROM subtitle_cues c JOIN subtitle_files sf ON sf.id = c.subtitle_file_id '
        'JOIN media_items m ON m.id = sf.media_id WHERE c.text LIKE ? LIMIT ?',
        variables: [Variable.withString(like), Variable.withInt(limit)],
      ).get();
    }
    return [
      for (final r in rows)
        SubtitleHit(
          r.read<int>('media_id'),
          r.read<String>('file_name'),
          r.read<int>('start_ms'),
          r.read<String>('text'),
        ),
    ];
  }

  // -------------------------------------------------------------------- rebuild

  /// "Rescan or reset": clears ONLY this database. User data is untouched.
  Future<void> resetLibrary() async {
    await transaction(() async {
      for (final t in allTables.toList().reversed) {
        if (t == libraryMeta) continue;
        await delete(t).go();
      }
      if (ftsReady) {
        await customStatement('DELETE FROM search_index');
        await customStatement(
          "INSERT INTO subtitle_cues_fts(subtitle_cues_fts) VALUES('delete-all')",
        );
      }
    });
  }
}
