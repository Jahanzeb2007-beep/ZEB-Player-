// =============================================================================
// ZEB Music Module — Additive User DB Tables (Schema v1 -> v2)
// Add these table classes to @DriftDatabase(tables: [...]) in user_db.dart.
// Never drop or alter existing v1 columns.
// =============================================================================

import 'package:drift/drift.dart';

/// Up to 20 independent, named playback queues with saved cursor & position (v2).
class MusicQueues extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get sourceKind => text().withDefault(const Constant('custom'))();
  TextColumn get sourceRef => text().withDefault(const Constant(''))();
  IntColumn get currentIndex => integer().withDefault(const Constant(0))();
  IntColumn get positionMs => integer().withDefault(const Constant(0))();
  BoolColumn get shuffleEnabled =>
      boolean().withDefault(const Constant(false))();
  TextColumn get repeatMode => text().withDefault(const Constant('off'))();
  BoolColumn get stopAfterCurrent =>
      boolean().withDefault(const Constant(false))();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{id};
}

/// Ordered tracks inside each MusicQueues entry (v2).
class MusicQueueItems extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get queueId => text()();
  IntColumn get sortOrder => integer()();
  TextColumn get mediaKey => text()();
  TextColumn get uri => text()();
  TextColumn get titleSnapshot => text().withDefault(const Constant(''))();
}

/// Per-play local timestamp log (NO location, NO device IDs) for week/month/year stats (v2).
class MusicPlayLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey => text()();
  IntColumn get playedAtMs => integer()();
  IntColumn get listenedMs => integer()();
  BoolColumn get completed => boolean().withDefault(const Constant(false))();
  BoolColumn get skipped => boolean().withDefault(const Constant(false))();
}

/// 30-day reversible Tag Edit History snapshots (v2).
class TagEditHistory extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get mediaKey => text()();
  TextColumn get filePath => text()();
  TextColumn get beforeJson => text()();
  TextColumn get afterJson => text()();
  IntColumn get editedAtMs => integer()();
  BoolColumn get reverted => boolean().withDefault(const Constant(false))();
}

/// Per-output & per-Bluetooth-device Equalizer profiles (v2).
class DeviceEqProfiles extends Table {
  TextColumn get deviceKey => text()();
  TextColumn get deviceLabel => text()();
  TextColumn get routeType => text()();
  TextColumn get presetName => text().withDefault(const Constant('Flat'))();
  TextColumn get bandsJson =>
      text().withDefault(const Constant('[0,0,0,0,0]'))();
  IntColumn get bass => integer().withDefault(const Constant(0))();
  IntColumn get virtualizer => integer().withDefault(const Constant(0))();
  IntColumn get boost => integer().withDefault(const Constant(100))();
  BoolColumn get limiter => boolean().withDefault(const Constant(true))();
  BoolColumn get autoLevel => boolean().withDefault(const Constant(false))();
  BoolColumn get denoise => boolean().withDefault(const Constant(false))();
  IntColumn get updatedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{deviceKey};
}

/// Remembered playback speed & audiobook/podcast resume settings per mediaKey (v2).
class TrackSpeedPrefs extends Table {
  TextColumn get mediaKey => text()();
  RealColumn get speed => real().withDefault(const Constant(1.0))();
  BoolColumn get speechMode => boolean().withDefault(const Constant(false))();
  BoolColumn get rememberPosition =>
      boolean().withDefault(const Constant(false))();
  IntColumn get resumePositionMs => integer().withDefault(const Constant(0))();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{mediaKey};
}

/// Local ReplayGain / EBU-style loudness measurements (v2).
class ReplayGainCache extends Table {
  TextColumn get mediaKey => text()();
  RealColumn get trackGainDb => real().withDefault(const Constant(0.0))();
  RealColumn get trackPeak => real().withDefault(const Constant(1.0))();
  RealColumn get albumGainDb => real().withDefault(const Constant(0.0))();
  RealColumn get albumPeak => real().withDefault(const Constant(1.0))();
  TextColumn get source => text().withDefault(const Constant('estimated'))();
  IntColumn get scannedAtMs => integer()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{mediaKey};
}

/// Key-value settings store scoped to the Music module (v2).
class MusicSettingsKv extends Table {
  TextColumn get key => text()();
  TextColumn get valueJson => text()();

  @override
  Set<Column<Object>> get primaryKey => <Column<Object>>{key};
}

/// Additive v1 -> v2 migration helper to call from UserDb.migration.onUpgrade.
class MusicUserMigration {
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
