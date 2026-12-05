// =============================================================================
// ZEB Music Module — Additive Library DB Tables (Schema v1 -> v2)
// Add these table classes to @DriftDatabase(tables: [...]) in library_db.dart.
// Never drop or alter existing v1 columns.
// =============================================================================

import 'package:drift/drift.dart';

/// Extended audio metadata linked 1:1 to MediaItems.id (v2).
class MusicTrackMeta extends Table {
  IntColumn get mediaId => integer()();
  TextColumn get mediaKey => text()();
  TextColumn get albumArtist => text().withDefault(const Constant(''))();
  TextColumn get composer => text().withDefault(const Constant(''))();
  TextColumn get comment => text().withDefault(const Constant(''))();
  TextColumn get codec => text().withDefault(const Constant(''))();
  IntColumn get sampleRateHz => integer().withDefault(const Constant(0))();
  IntColumn get bitDepth => integer().withDefault(const Constant(0))();
  IntColumn get channels => integer().withDefault(const Constant(2))();
  BoolColumn get isLossless => boolean().withDefault(const Constant(false))();
  BoolColumn get isPlayable => boolean().withDefault(const Constant(true))();
  TextColumn get playabilityReason => text().withDefault(const Constant(''))();
  TextColumn get fingerprintLite => text().withDefault(const Constant(''))();
  BoolColumn get hasEmbeddedArt =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get hasLyrics => boolean().withDefault(const Constant(false))();
  BoolColumn get isHidden => boolean().withDefault(const Constant(false))();
  BoolColumn get isInVault => boolean().withDefault(const Constant(false))();
  TextColumn get mojibakeHint => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{mediaId};
}

/// CUE sheet descriptors for single-file albums (v2).
class CueSheets extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get cuePath => text().unique()();
  TextColumn get audioPath => text()();
  TextColumn get albumTitle => text().withDefault(const Constant(''))();
  TextColumn get albumPerformer => text().withDefault(const Constant(''))();
  IntColumn get year => integer().withDefault(const Constant(0))();
  TextColumn get genre => text().withDefault(const Constant(''))();
}

/// Individual tracks inside a CUE sheet (v2).
class CueTracks extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get cueSheetId => integer()();
  IntColumn get trackNumber => integer()();
  TextColumn get title => text()();
  TextColumn get performer => text().withDefault(const Constant(''))();
  IntColumn get startMs => integer()();
  IntColumn get endMs => integer().withDefault(const Constant(0))();
}

/// Downsampled waveform peaks (120 bars) cached per mediaKey (v2).
class WaveformPeaks extends Table {
  TextColumn get mediaKey => text()();
  TextColumn get peaksCsv => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{mediaKey};
}

/// Library health diagnostics (corrupt, unreadable, mojibake, missing art) (v2).
class LibraryHealthIssues extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey => text()();
  TextColumn get filePath => text()();
  TextColumn get issueType => text()();
  TextColumn get detail => text()();
  IntColumn get detectedAt => integer()();
}

/// Additive v1 -> v2 migration helper to call from LibraryDb.migration.onUpgrade.
class MusicLibraryMigration {
  /// Creates ONLY the music tables (never touches the existing ones).
  static Future<void> applyV2(
    Migrator m,
    List<TableInfo<Table, dynamic>> tables,
  ) async {
    for (final TableInfo<Table, dynamic> t in tables) {
      await m.createTable(t);
    }
  }
}
