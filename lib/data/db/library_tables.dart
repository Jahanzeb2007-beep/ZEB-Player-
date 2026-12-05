import 'package:drift/drift.dart';

/// Database 1: Media Library. A rebuildable cache of what is on the phone.
/// It can be wiped and rescanned at any time; nothing the user did lives here.

@DataClassName('FolderRow')
@TableIndex(name: 'idx_folders_parent', columns: {#parentId})
class Folders extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get path => text().unique()();
  TextColumn get name => text()();
  IntColumn get parentId => integer().nullable()();
  IntColumn get itemCount => integer().withDefault(const Constant(0))();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
}

@DataClassName('MediaItemRow')
@TableIndex(name: 'idx_media_key', columns: {#mediaKey})
@TableIndex(name: 'idx_media_folder', columns: {#folderId})
@TableIndex(name: 'idx_media_added', columns: {#addedAt})
@TableIndex(name: 'idx_media_name', columns: {#fileName})
@TableIndex(name: 'idx_media_type_missing', columns: {#type, #isMissing})
class MediaItems extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Content key (see media_key.dart). History in the User database links to this.
  TextColumn get mediaKey => text()();

  /// content:// URI or file path, exactly as the player opens it.
  TextColumn get uri => text().unique()();
  TextColumn get fileName => text()();
  IntColumn get folderId => integer().nullable().references(Folders, #id)();

  /// 'video' or 'audio'.
  TextColumn get type => text().withDefault(const Constant('video'))();
  IntColumn get size => integer().withDefault(const Constant(0))();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  IntColumn get modifiedAt => integer().withDefault(const Constant(0))();
  DateTimeColumn get addedAt => dateTime().withDefault(currentDateAndTime)();
  TextColumn get mime => text().nullable()();
  TextColumn get container => text().nullable()();
  IntColumn get bitrate => integer().nullable()();
  BoolColumn get isMissing => boolean().withDefault(const Constant(false))();
  BoolColumn get isNew => boolean().withDefault(const Constant(true))();
}

@DataClassName('MediaTrackRow')
@TableIndex(name: 'idx_tracks_media', columns: {#mediaId})
class MediaTracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();

  /// 'video', 'audio' or 'subtitle'.
  TextColumn get kind => text()();
  TextColumn get codec => text().nullable()();
  TextColumn get language => text().nullable()();
  IntColumn get width => integer().nullable()();
  IntColumn get height => integer().nullable()();
  RealColumn get fps => real().nullable()();
  IntColumn get channels => integer().nullable()();
  IntColumn get sampleRate => integer().nullable()();
  BoolColumn get isExternal => boolean().withDefault(const Constant(false))();
}

@DataClassName('SubtitleFileRow')
@TableIndex(name: 'idx_subfiles_media', columns: {#mediaId})
class SubtitleFiles extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();
  TextColumn get path => text()();
  TextColumn get format => text().nullable()();
  TextColumn get language => text().nullable()();
  TextColumn get encoding => text().nullable()();
}

@DataClassName('SubtitleCueRow')
@TableIndex(name: 'idx_cues_file_start', columns: {#subtitleFileId, #startMs})
class SubtitleCues extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get subtitleFileId =>
      integer().references(SubtitleFiles, #id, onDelete: KeyAction.cascade)();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer()();
  TextColumn get cueText => text().named('text')();
}

@DataClassName('SceneMarkerRow')
@TableIndex(name: 'idx_scenes_media', columns: {#mediaId, #startMs})
class SceneMarkers extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer().nullable()();
  TextColumn get title => text().nullable()();

  /// 'chapter' (stored in the file) or 'auto' (detected by ZEB).
  TextColumn get source => text().withDefault(const Constant('chapter'))();
  TextColumn get thumbnailPath => text().nullable()();
}

@DataClassName('ThumbnailRow')
class Thumbnails extends Table {
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();

  /// 'poster' or 'seek'.
  TextColumn get kind => text()();

  /// File on disk. Images are never stored as blobs in the database.
  TextColumn get path => text()();
  DateTimeColumn get generatedAt =>
      dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {mediaId, kind};
}

@DataClassName('ArtistRow')
class Artists extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

@DataClassName('GenreRow')
class Genres extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
}

@DataClassName('AlbumRow')
@TableIndex(name: 'idx_albums_artist', columns: {#artistId})
class Albums extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get title => text()();
  IntColumn get artistId => integer().nullable().references(Artists, #id)();
  IntColumn get year => integer().nullable()();
  TextColumn get artworkPath => text().nullable()();
}

@DataClassName('SongRow')
@TableIndex(name: 'idx_songs_album', columns: {#albumId})
@TableIndex(name: 'idx_songs_artist', columns: {#artistId})
@TableIndex(name: 'idx_songs_genre', columns: {#genreId})
class Songs extends Table {
  IntColumn get mediaId =>
      integer().references(MediaItems, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text().nullable()();
  IntColumn get albumId => integer().nullable().references(Albums, #id)();
  IntColumn get artistId => integer().nullable().references(Artists, #id)();
  IntColumn get genreId => integer().nullable().references(Genres, #id)();
  IntColumn get trackNo => integer().nullable()();
  IntColumn get discNo => integer().nullable()();
  IntColumn get year => integer().nullable()();
  TextColumn get artworkPath => text().nullable()();
  TextColumn get lyricsPath => text().nullable()();

  @override
  Set<Column> get primaryKey => {mediaId};
}

/// Small key/value table for the library database itself (for example "fts5" = "1").
@DataClassName('LibraryMetaRow')
class LibraryMeta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}
