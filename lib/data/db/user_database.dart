import 'dart:convert';

import 'package:drift/drift.dart';

import 'music_user_tables.dart';
import 'user_tables.dart';

part 'user_database.g.dart';

/// The "effective" per-file settings after file > folder > global lookup.
class EffectiveProfile {
  const EffectiveProfile({
    this.audioDelayMs,
    this.subtitleDelayMs,
    this.speed,
    this.aspectRatio,
    this.equalizerPresetId,
    this.preferredEngine,
    this.audioTrackPref,
    this.subtitlePref,
    this.volume,
    this.brightness,
  });
  final int? audioDelayMs;
  final int? subtitleDelayMs;
  final double? speed;
  final String? aspectRatio;
  final int? equalizerPresetId;
  final String? preferredEngine;
  final String? audioTrackPref;
  final String? subtitlePref;
  final double? volume;
  final double? brightness;
}

@DriftDatabase(
  tables: [
    ResumePositions,
    PlaybackHistory,
    WatchedRanges,
    Bookmarks,
    Favorites,
    Playlists,
    PlaylistItems,
    SmartPlaylists,
    PlaybackQueue,
    FileProfiles,
    EqualizerPresets,
    GesturePresets,
    EngineCompatibility,
    MusicStats,
    DailyStats,
    StreamLinks,
    StreamHistory,
    StreamHealth,
    AppSettings,
    Collections, CollectionItems, UserProfiles,
    // ZEB Music (schema v2, additive)
    MusicQueues, MusicQueueItems, MusicPlayLogs, TagEditHistory,
    DeviceEqProfiles, TrackSpeedPrefs, ReplayGainCache, MusicSettingsKv,
  ],
)
class UserDatabase extends _$UserDatabase {
  UserDatabase(super.e);

  /// Numbered migrations only. NEVER delete user data in a migration.
  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // ZEB Music: only new tables, nothing existing is touched.
        await MusicUserMigration.applyV2(m, [
          musicQueues,
          musicQueueItems,
          musicPlayLogs,
          tagEditHistory,
          deviceEqProfiles,
          trackSpeedPrefs,
          replayGainCache,
          musicSettingsKv,
        ]);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  // ------------------------------------------------------------ ZEB Music key-value store

  /// Music data (queues, playlists, EQ per device, settings, play log, tag history) is kept
  /// here as one JSON text per key, inside this permanent, backed-up database.
  Future<String?> getMusicKv(String key) async {
    final row = await (select(
      musicSettingsKv,
    )..where((t) => t.key.equals(key))).getSingleOrNull();
    return row?.valueJson;
  }

  Future<void> putMusicKv(String key, String valueJson) =>
      into(musicSettingsKv).insertOnConflictUpdate(
        MusicSettingsKvCompanion.insert(key: key, valueJson: valueJson),
      );

  Future<void> deleteMusicKv(String key) =>
      (delete(musicSettingsKv)..where((t) => t.key.equals(key))).go();

  // ------------------------------------------------------------ resume + history

  Future<ResumeRow?> resumeFor(String mediaKey) => (select(
    resumePositions,
  )..where((r) => r.mediaKey.equals(mediaKey))).getSingleOrNull();

  /// Call this every few seconds while playing (the caller throttles it).
  /// A file counts as finished when fewer than 30 s remain or 95% is played.
  Future<void> saveResume(
    String mediaKey,
    int positionMs,
    int durationMs,
  ) async {
    final finished =
        durationMs > 0 &&
        (positionMs >= durationMs * 0.95 || durationMs - positionMs < 30000);
    final now = DateTime.now();
    await into(resumePositions).insert(
      ResumePositionsCompanion.insert(
        mediaKey: mediaKey,
        positionMs: Value(finished ? 0 : positionMs),
        durationMs: Value(durationMs),
        lastWatchAt: Value(now),
        isFinished: Value(finished),
        finishedAt: Value(finished ? now : null),
      ),
      onConflict: DoUpdate(
        (_) => ResumePositionsCompanion(
          positionMs: Value(finished ? 0 : positionMs),
          durationMs: Value(durationMs),
          lastWatchAt: Value(now),
          isFinished: Value(finished),
          finishedAt: finished ? Value(now) : const Value.absent(),
        ),
      ),
    );
  }

  /// Starts a history row and bumps the play count. Returns the history id.
  Future<int> recordPlayStart(String mediaKey, {String? engine}) {
    return transaction(() async {
      final id = await into(playbackHistory).insert(
        PlaybackHistoryCompanion.insert(
          mediaKey: mediaKey,
          engineUsed: Value(engine),
        ),
      );
      await customStatement(
        'INSERT INTO resume_positions(media_key, play_count, last_watch_at) VALUES (?, 1, ?) '
        'ON CONFLICT(media_key) DO UPDATE SET play_count = play_count + 1, last_watch_at = excluded.last_watch_at',
        [mediaKey, DateTime.now().millisecondsSinceEpoch ~/ 1000],
      );
      return id;
    });
  }

  Future<void> recordPlayEnd(
    int historyId,
    int positionMs, {
    bool completed = false,
  }) => (update(playbackHistory)..where((h) => h.id.equals(historyId))).write(
    PlaybackHistoryCompanion(
      endedAt: Value(DateTime.now()),
      positionMs: Value(positionMs),
      completed: Value(completed),
    ),
  );

  Future<List<HistoryRow>> recentHistory({int limit = 50, int offset = 0}) =>
      (select(playbackHistory)
            ..orderBy([(h) => OrderingTerm.desc(h.startedAt)])
            ..limit(limit, offset: offset))
          .get();

  // -------------------------------------------------------------- watched ranges

  /// Adds a watched range and merges it with overlapping or touching ranges
  /// (gaps of up to 2 s count as touching), so the table stays small.
  Future<void> addWatchedRange(String mediaKey, int startMs, int endMs) async {
    if (endMs <= startMs) return;
    await transaction(() async {
      const slack = 2000;
      final overlapping =
          await (select(watchedRanges)..where(
                (r) =>
                    r.mediaKey.equals(mediaKey) &
                    r.startMs.isSmallerOrEqualValue(endMs + slack) &
                    r.endMs.isBiggerOrEqualValue(startMs - slack),
              ))
              .get();
      var s = startMs, e = endMs;
      for (final r in overlapping) {
        if (r.startMs < s) s = r.startMs;
        if (r.endMs > e) e = r.endMs;
      }
      if (overlapping.isNotEmpty) {
        await (delete(
          watchedRanges,
        )..where((r) => r.id.isIn(overlapping.map((r) => r.id)))).go();
      }
      await into(watchedRanges).insert(
        WatchedRangesCompanion.insert(mediaKey: mediaKey, startMs: s, endMs: e),
      );
    });
  }

  Future<List<WatchedRangeRow>> watchedRangesFor(String mediaKey) =>
      (select(watchedRanges)
            ..where((r) => r.mediaKey.equals(mediaKey))
            ..orderBy([(r) => OrderingTerm.asc(r.startMs)]))
          .get();

  // ------------------------------------------------------ bookmarks and favorites

  Future<int> addBookmark(String mediaKey, int positionMs, {String? label}) =>
      into(bookmarks).insert(
        BookmarksCompanion.insert(
          mediaKey: mediaKey,
          positionMs: positionMs,
          label: Value(label),
        ),
      );

  Stream<List<BookmarkRow>> watchBookmarks(String mediaKey) =>
      (select(bookmarks)
            ..where((b) => b.mediaKey.equals(mediaKey))
            ..orderBy([(b) => OrderingTerm.asc(b.positionMs)]))
          .watch();

  Future<void> deleteBookmark(int id) =>
      (delete(bookmarks)..where((b) => b.id.equals(id))).go();

  Future<List<BookmarkRow>> allBookmarks({int limit = 500}) =>
      (select(bookmarks)
            ..orderBy([(b) => OrderingTerm.desc(b.createdAt)])
            ..limit(limit))
          .get();

  Future<List<ResumeRow>> finishedVideos({int limit = 500}) =>
      (select(resumePositions)
            ..where((r) => r.isFinished.equals(true))
            ..orderBy([(r) => OrderingTerm.desc(r.finishedAt)])
            ..limit(limit))
          .get();

  Future<List<ResumeRow>> continueWatching({int limit = 500}) =>
      (select(resumePositions)
            ..where(
              (r) =>
                  r.isFinished.equals(false) &
                  r.positionMs.isBiggerThanValue(3000),
            )
            ..orderBy([(r) => OrderingTerm.desc(r.lastWatchAt)])
            ..limit(limit))
          .get();

  Future<void> clearPlaybackHistory() => delete(playbackHistory).go();

  Future<void> removePlaylistItem(int id) =>
      (delete(playlistItems)..where((i) => i.id.equals(id))).go();

  Future<bool> toggleFavorite(String subject, {bool isFolder = false}) async {
    final existing =
        await (select(favorites)..where(
              (f) => f.subject.equals(subject) & f.isFolder.equals(isFolder),
            ))
            .getSingleOrNull();
    if (existing != null) {
      await (delete(favorites)..where(
            (f) => f.subject.equals(subject) & f.isFolder.equals(isFolder),
          ))
          .go();
      return false;
    }
    await into(favorites).insert(
      FavoritesCompanion.insert(subject: subject, isFolder: Value(isFolder)),
    );
    return true;
  }

  Stream<List<FavoriteRow>> watchFavorites() => (select(
    favorites,
  )..orderBy([(f) => OrderingTerm.desc(f.addedAt)])).watch();

  // -------------------------------------------------------------------- playlists

  Future<int> createPlaylist(String name, {String type = 'mixed'}) => into(
    playlists,
  ).insert(PlaylistsCompanion.insert(name: name, type: Value(type)));

  Stream<List<PlaylistRow>> watchPlaylists() =>
      (select(playlists)..orderBy([(p) => OrderingTerm.asc(p.name)])).watch();

  Future<void> addToPlaylist(
    int playlistId,
    String mediaKey, {
    String? pathFallback,
  }) async {
    final existing =
        await (select(playlistItems)..where(
              (i) =>
                  i.playlistId.equals(playlistId) & i.mediaKey.equals(mediaKey),
            ))
            .getSingleOrNull();
    if (existing != null) return;
    final next =
        await (selectOnly(playlistItems)
              ..addColumns([playlistItems.sortOrder.max()])
              ..where(playlistItems.playlistId.equals(playlistId)))
            .map((r) => r.read(playlistItems.sortOrder.max()))
            .getSingle();
    await into(playlistItems).insert(
      PlaylistItemsCompanion.insert(
        playlistId: playlistId,
        mediaKey: mediaKey,
        pathFallback: Value(pathFallback),
        sortOrder: (next ?? -1) + 1,
      ),
    );
  }

  Future<List<PlaylistItemRow>> playlistItemsOf(int playlistId) =>
      (select(playlistItems)
            ..where((i) => i.playlistId.equals(playlistId))
            ..orderBy([(i) => OrderingTerm.asc(i.sortOrder)]))
          .get();

  Future<void> deletePlaylist(int id) =>
      (delete(playlists)..where((p) => p.id.equals(id))).go();

  Future<int> addSmartPlaylist(String name, Map<String, Object?> rule) =>
      into(smartPlaylists).insert(
        SmartPlaylistsCompanion.insert(name: name, ruleJson: jsonEncode(rule)),
      );

  /// Media keys of the most played files (used by the "most played" smart playlist).
  Future<List<String>> mostPlayedKeys({int limit = 50}) async {
    final rows =
        await (select(resumePositions)
              ..where((r) => r.playCount.isBiggerThanValue(0))
              ..orderBy([(r) => OrderingTerm.desc(r.playCount)])
              ..limit(limit))
            .get();
    return rows.map((r) => r.mediaKey).toList();
  }

  Future<Set<String>> playedKeys() async {
    final rows = await (select(
      resumePositions,
    )..where((r) => r.playCount.isBiggerThanValue(0))).get();
    return rows.map((r) => r.mediaKey).toSet();
  }

  Future<void> saveQueue(List<String> mediaKeys) => transaction(() async {
    await delete(playbackQueue).go();
    await batch((b) {
      b.insertAll(playbackQueue, [
        for (var i = 0; i < mediaKeys.length; i++)
          PlaybackQueueCompanion.insert(
            position: Value(i),
            mediaKey: mediaKeys[i],
          ),
      ]);
    });
  });

  Future<List<String>> loadQueue() async =>
      (await (select(
            playbackQueue,
          )..orderBy([(q) => OrderingTerm.asc(q.position)])).get())
          .map((q) => q.mediaKey)
          .toList();

  // -------------------------------------------------------------- file profiles

  Future<void> saveProfile(
    String scope,
    String key,
    FileProfilesCompanion values,
  ) => into(fileProfiles).insert(
    values.copyWith(scope: Value(scope), key: Value(key)),
    onConflict: DoUpdate(
      (_) => values.copyWith(scope: Value(scope), key: Value(key)),
    ),
  );

  /// File settings win over folder settings, which win over global ones, field by field.
  Future<EffectiveProfile> effectiveProfile({
    required String mediaKey,
    String? folderPath,
  }) async {
    final rows =
        await (select(fileProfiles)..where(
              (p) =>
                  (p.scope.equals('file') & p.key.equals(mediaKey)) |
                  (p.scope.equals('folder') &
                      p.key.equals(folderPath ?? '\u0000')) |
                  (p.scope.equals('global') & p.key.equals('')),
            ))
            .get();
    FileProfileRow? pick(String scope) {
      for (final r in rows) {
        if (r.scope == scope) return r;
      }
      return null;
    }

    final chain = [
      pick('file'),
      pick('folder'),
      pick('global'),
    ].whereType<FileProfileRow>().toList();
    T? first<T>(T? Function(FileProfileRow) f) {
      for (final r in chain) {
        final v = f(r);
        if (v != null) return v;
      }
      return null;
    }

    return EffectiveProfile(
      audioDelayMs: first((r) => r.audioDelayMs),
      subtitleDelayMs: first((r) => r.subtitleDelayMs),
      speed: first((r) => r.speed),
      aspectRatio: first((r) => r.aspectRatio),
      equalizerPresetId: first((r) => r.equalizerPresetId),
      preferredEngine: first((r) => r.preferredEngine),
      audioTrackPref: first((r) => r.audioTrackPref),
      subtitlePref: first((r) => r.subtitlePref),
      volume: first((r) => r.volume),
      brightness: first((r) => r.brightness),
    );
  }

  // ------------------------------------------------------------- engine memory

  /// subjectKind: 'codec' (subject "videoMime|audioMime|container") or 'file' (media key).
  Future<void> recordEngineResult(
    String subjectKind,
    String subject,
    String engine,
    bool ok, {
    String? errorCode,
  }) async {
    final result = ok ? 'ok' : 'fail';
    await customStatement(
      'INSERT INTO engine_compatibility(subject_kind, subject, engine, result, error_code, last_tried_at, count) '
      'VALUES (?,?,?,?,?,?,1) ON CONFLICT(subject_kind, subject, engine, result) DO UPDATE SET '
      'count = count + 1, last_tried_at = excluded.last_tried_at, error_code = excluded.error_code',
      [
        subjectKind,
        subject,
        engine,
        result,
        errorCode,
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
      ],
    );
  }

  /// Engines that worked for this subject, best first; engines that failed more often
  /// than they worked are left out.
  Future<List<String>> goodEngines(String subjectKind, String subject) async {
    final rows =
        await (select(engineCompatibility)..where(
              (e) =>
                  e.subjectKind.equals(subjectKind) & e.subject.equals(subject),
            ))
            .get();
    final ok = <String, int>{}, fail = <String, int>{};
    for (final r in rows) {
      (r.result == 'ok' ? ok : fail)[r.engine] = r.count;
    }
    final good = ok.keys.where((e) => (ok[e] ?? 0) > (fail[e] ?? 0)).toList()
      ..sort((a, b) => (ok[b] ?? 0).compareTo(ok[a] ?? 0));
    return good;
  }

  Future<Set<String>> badEngines(String subjectKind, String subject) async {
    final rows =
        await (select(engineCompatibility)..where(
              (e) =>
                  e.subjectKind.equals(subjectKind) & e.subject.equals(subject),
            ))
            .get();
    final ok = <String, int>{}, fail = <String, int>{};
    for (final r in rows) {
      (r.result == 'ok' ? ok : fail)[r.engine] = r.count;
    }
    return fail.keys.where((e) => (fail[e] ?? 0) > (ok[e] ?? 0)).toSet();
  }

  // --------------------------------------------------------------------- stats

  static String dayKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> addWatchTime(int ms, {bool audio = false}) async {
    final day = dayKey(DateTime.now());
    final col = audio ? 'total_listen_ms' : 'total_watch_ms';
    await customStatement(
      'INSERT INTO daily_stats(day, $col) VALUES (?, ?) ON CONFLICT(day) DO UPDATE SET $col = $col + excluded.$col',
      [day, ms],
    );
  }

  Future<List<DailyStatRow>> lastDays(int days) =>
      (select(dailyStats)
            ..orderBy([(d) => OrderingTerm.desc(d.day)])
            ..limit(days))
          .get();

  Future<void> musicPlayed(
    String mediaKey, {
    int positionMs = 0,
  }) => customStatement(
    'INSERT INTO music_stats(media_key, play_count, last_played_at, last_position_ms) VALUES (?,1,?,?) '
    'ON CONFLICT(media_key) DO UPDATE SET play_count = play_count + 1, last_played_at = excluded.last_played_at, '
    'last_position_ms = excluded.last_position_ms',
    [mediaKey, DateTime.now().millisecondsSinceEpoch ~/ 1000, positionMs],
  );

  Future<void> musicSkipped(String mediaKey) => customStatement(
    'INSERT INTO music_stats(media_key, skip_count) VALUES (?,1) '
    'ON CONFLICT(media_key) DO UPDATE SET skip_count = skip_count + 1',
    [mediaKey],
  );

  Future<void> rateSong(String mediaKey, int? rating) => customStatement(
    'INSERT INTO music_stats(media_key, rating) VALUES (?,?) ON CONFLICT(media_key) DO UPDATE SET rating = excluded.rating',
    [mediaKey, rating],
  );

  // ------------------------------------------------------------------- streams

  Future<int> saveStreamLink(
    String url, {
    String? title,
    String type = 'video',
  }) async {
    await into(streamLinks).insert(
      StreamLinksCompanion.insert(
        url: url,
        title: Value(title),
        type: Value(type),
      ),
      mode: InsertMode.insertOrIgnore,
    );
    return (await (select(
      streamLinks,
    )..where((s) => s.url.equals(url))).getSingle()).id;
  }

  Future<void> recordStreamResult(
    int linkId, {
    required bool ok,
    String? engine,
    String? error,
    int positionMs = 0,
  }) {
    return transaction(() async {
      await into(streamHistory).insert(
        StreamHistoryCompanion.insert(
          linkId: linkId,
          result: ok ? 'ok' : 'fail',
          engineUsed: Value(engine),
          error: Value(error),
        ),
      );
      final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await customStatement(
        'INSERT INTO stream_health(link_id, success_count, fail_count, last_fail_at, last_success_engine) VALUES (?,?,?,?,?) '
        'ON CONFLICT(link_id) DO UPDATE SET success_count = success_count + ?, fail_count = fail_count + ?, '
        'last_fail_at = COALESCE(?, last_fail_at), last_success_engine = COALESCE(?, last_success_engine)',
        [
          linkId,
          ok ? 1 : 0,
          ok ? 0 : 1,
          ok ? null : now,
          ok ? engine : null,
          ok ? 1 : 0,
          ok ? 0 : 1,
          ok ? null : now,
          ok ? engine : null,
        ],
      );
      await (update(streamLinks)..where((s) => s.id.equals(linkId))).write(
        StreamLinksCompanion(
          lastPlayedAt: Value(DateTime.now()),
          lastPositionMs: Value(positionMs),
        ),
      );
    });
  }

  /// True when a saved link failed at least 3 times and never worked: warn before playing.
  Future<bool> looksDead(int linkId) async {
    final h = await (select(
      streamHealth,
    )..where((s) => s.linkId.equals(linkId))).getSingleOrNull();
    return h != null && h.failCount >= 3 && h.successCount == 0;
  }

  // ------------------------------------------------------------------ settings

  Future<String?> getSetting(String key) async => (await (select(
    appSettings,
  )..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setSetting(String key, String value) => into(
    appSettings,
  ).insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));
}
