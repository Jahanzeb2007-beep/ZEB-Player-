import 'package:drift/drift.dart';

/// Database 2: User Data. Permanent, included in backups, never wiped by a rescan.
/// Links to the Media Library only through the text media key, never a foreign key.

@DataClassName('ResumeRow')
@TableIndex(name: 'idx_resume_last_watch', columns: {#lastWatchAt})
class ResumePositions extends Table {
  TextColumn get mediaKey => text()();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastWatchAt => dateTime().nullable()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  BoolColumn get isFinished => boolean().withDefault(const Constant(false))();
  IntColumn get playCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {mediaKey};
}

@DataClassName('HistoryRow')
@TableIndex(name: 'idx_history_key', columns: {#mediaKey})
@TableIndex(name: 'idx_history_started', columns: {#startedAt})
class PlaybackHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey => text()();
  DateTimeColumn get startedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get endedAt => dateTime().nullable()();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  TextColumn get engineUsed => text().nullable()();
}

@DataClassName('WatchedRangeRow')
@TableIndex(name: 'idx_ranges_key', columns: {#mediaKey, #startMs})
class WatchedRanges extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey => text()();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();
}

@DataClassName('BookmarkRow')
@TableIndex(name: 'idx_bookmarks_key', columns: {#mediaKey})
class Bookmarks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey => text()();
  IntColumn get positionMs => integer()();
  TextColumn get label => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('FavoriteRow')
class Favorites extends Table {
  /// A media key, or a folder path when [isFolder] is true.
  TextColumn get subject => text()();
  BoolColumn get isFolder => boolean().withDefault(const Constant(false))();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {subject, isFolder};
}

@DataClassName('PlaylistRow')
class Playlists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// 'video', 'audio' or 'mixed'.
  TextColumn get type => text().withDefault(const Constant('mixed'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('PlaylistItemRow')
@TableIndex(name: 'idx_pl_items', columns: {#playlistId, #sortOrder})
class PlaylistItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get playlistId =>
      integer().references(Playlists, #id, onDelete: KeyAction.cascade)();
  TextColumn get mediaKey => text()();

  /// Used to find the file again if the media key no longer matches.
  TextColumn get pathFallback => text().nullable()();
  IntColumn get sortOrder => integer()();
}

@DataClassName('SmartPlaylistRow')
class SmartPlaylists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// JSON, for example {"type":"most_played","limit":50} or {"type":"added_days","days":30}
  /// or {"type":"never_played"}.
  TextColumn get ruleJson => text()();
}

@DataClassName('QueueRow')
class PlaybackQueue extends Table {
  IntColumn get position => integer()();
  TextColumn get mediaKey => text()();

  @override
  Set<Column> get primaryKey => {position};
}

/// Remembered settings per file, folder or globally. NULL column = "not set here".
@DataClassName('FileProfileRow')
class FileProfiles extends Table {
  /// 'file', 'folder' or 'global'.
  TextColumn get scope => text()();

  /// Media key (file), folder path (folder), or '' (global).
  TextColumn get key => text()();
  IntColumn get audioDelayMs => integer().nullable()();
  IntColumn get subtitleDelayMs => integer().nullable()();
  RealColumn get speed => real().nullable()();
  TextColumn get aspectRatio => text().nullable()();
  IntColumn get equalizerPresetId => integer().nullable()();
  TextColumn get preferredEngine => text().nullable()();
  TextColumn get audioTrackPref => text().nullable()();
  TextColumn get subtitlePref => text().nullable()();
  RealColumn get volume => real().nullable()();
  RealColumn get brightness => real().nullable()();

  @override
  Set<Column> get primaryKey => {scope, key};
}

@DataClassName('EqualizerPresetRow')
class EqualizerPresets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();

  /// JSON list of band gains in dB.
  TextColumn get bandsJson => text()();
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();
}

@DataClassName('GesturePresetRow')
class GesturePresets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get mappingJson => text()();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
}

/// Engine memory: which engine worked or failed for a codec combination or one file.
@DataClassName('EngineCompatRow')
class EngineCompatibility extends Table {
  /// 'codec' (subject = "videoMime|audioMime|container") or 'file' (subject = media key).
  TextColumn get subjectKind => text()();
  TextColumn get subject => text()();

  /// 'media3', 'libvlc', 'ffmpeg', 'mpv', 'zebff' or 'system'.
  TextColumn get engine => text()();

  /// 'ok' or 'fail'.
  TextColumn get result => text()();
  TextColumn get errorCode => text().nullable()();
  DateTimeColumn get lastTriedAt =>
      dateTime().withDefault(currentDateAndTime)();
  IntColumn get count => integer().withDefault(const Constant(1))();

  @override
  Set<Column> get primaryKey => {subjectKind, subject, engine, result};
}

@DataClassName('MusicStatRow')
class MusicStats extends Table {
  TextColumn get mediaKey => text()();
  IntColumn get playCount => integer().withDefault(const Constant(0))();
  IntColumn get skipCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();
  IntColumn get rating => integer().nullable()();
  IntColumn get lastPositionMs => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {mediaKey};
}

@DataClassName('DailyStatRow')
class DailyStats extends Table {
  /// Local date, 'YYYY-MM-DD'.
  TextColumn get day => text()();
  IntColumn get totalWatchMs => integer().withDefault(const Constant(0))();
  IntColumn get totalListenMs => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {day};
}

@DataClassName('StreamLinkRow')
class StreamLinks extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get url => text().unique()();
  TextColumn get title => text().nullable()();

  /// 'video', 'audio' or 'radio'.
  TextColumn get type => text().withDefault(const Constant('video'))();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get lastPlayedAt => dateTime().nullable()();
  IntColumn get lastPositionMs => integer().withDefault(const Constant(0))();
  BoolColumn get isFavorite => boolean().withDefault(const Constant(false))();
}

@DataClassName('StreamHistoryRow')
@TableIndex(name: 'idx_stream_hist_link', columns: {#linkId})
class StreamHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get linkId =>
      integer().references(StreamLinks, #id, onDelete: KeyAction.cascade)();
  DateTimeColumn get playedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get result => text()();
  TextColumn get engineUsed => text().nullable()();
  TextColumn get error => text().nullable()();
}

@DataClassName('StreamHealthRow')
class StreamHealth extends Table {
  IntColumn get linkId =>
      integer().references(StreamLinks, #id, onDelete: KeyAction.cascade)();
  IntColumn get successCount => integer().withDefault(const Constant(0))();
  IntColumn get failCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get lastFailAt => dateTime().nullable()();
  TextColumn get lastSuccessEngine => text().nullable()();

  @override
  Set<Column> get primaryKey => {linkId};
}

/// Non-sensitive settings only. Secrets never go here.
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

// ---- Added for the advanced feature set (Smart Media Library, Player Customization) ----

@DataClassName('CollectionRow')
class Collections extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('CollectionItemRow')
@TableIndex(name: 'idx_coll_items', columns: {#collectionId})
class CollectionItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get collectionId =>
      integer().references(Collections, #id, onDelete: KeyAction.cascade)();
  TextColumn get mediaKey => text()();
}

/// Player customization profiles (theme, layout, buttons) stored as JSON.
@DataClassName('UserProfileRow')
class UserProfiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text()();
  TextColumn get settingsJson => text().withDefault(const Constant('{}'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(false))();
}
