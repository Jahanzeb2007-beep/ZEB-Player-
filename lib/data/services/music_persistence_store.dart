// =============================================================================
// ZEB Music Module — Crash-Safe Transactional Persistence Store
// Writes atomically (temp file -> rename) in app private directory so queues,
// playlists, stats, EQ profiles, and 30-day tag undo survive kills/crashes.
// =============================================================================

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../../features/music/domain/models/music_models.dart';
import '../../features/music/domain/services/queue_manager.dart';
import '../../features/music/domain/services/smart_playlist_evaluator.dart';
import '../app_databases.dart';
import 'music_backup_service.dart';

class MusicPersistenceStore {
  static Future<Directory> _baseDir() async {
    final Directory docs = await getApplicationDocumentsDirectory();
    final Directory dir = Directory('${docs.path}/zeb_music_state');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// The song list is a cache that a rescan rebuilds, so it stays a file. Everything the user
  /// made or chose (queues, playlists, EQ, settings, play log, tag history) lives in the
  /// permanent User Data database (table music_settings_kv).
  static const Set<String> _fileOnly = <String>{'library_songs.json'};

  static Future<void> _writeAtomic(String fileName, String content) async {
    if (!_fileOnly.contains(fileName)) {
      try {
        await AppDatabases.instance.user.putMusicKv(fileName, content);
        return;
      } on Object catch (e) {
        debugPrint(
          'MusicPersistenceStore db write($fileName) failed, using file: $e',
        );
      }
    }
    try {
      final Directory dir = await _baseDir();
      final File tmp = File('${dir.path}/$fileName.tmp');
      final File target = File('${dir.path}/$fileName');
      await tmp.writeAsString(content, flush: true);
      if (await target.exists()) {
        await target.delete();
      }
      await tmp.rename(target.path);
    } on Object catch (e) {
      debugPrint('MusicPersistenceStore writeAtomic($fileName) error: $e');
    }
  }

  static Future<String?> _readSafe(String fileName) async {
    if (!_fileOnly.contains(fileName)) {
      try {
        final String? fromDb = await AppDatabases.instance.user.getMusicKv(
          fileName,
        );
        if (fromDb != null) return fromDb;
      } on Object catch (e) {
        debugPrint(
          'MusicPersistenceStore db read($fileName) failed, trying file: $e',
        );
      }
    }
    // Older builds (or a database that could not open) kept these as files: still read them.
    try {
      final Directory dir = await _baseDir();
      final File target = File('${dir.path}/$fileName');
      if (await target.exists()) {
        return await target.readAsString();
      }
      final File tmp = File('${dir.path}/$fileName.tmp');
      if (await tmp.exists()) {
        return await tmp.readAsString();
      }
    } on Object catch (e) {
      debugPrint('MusicPersistenceStore readSafe($fileName) error: $e');
    }
    return null;
  }

  static Future<void> saveQueues(MultiQueueManager mgr) =>
      _writeAtomic('queues.json', mgr.encodeAll());

  static Future<MultiQueueManager> loadQueues() async {
    final String? raw = await _readSafe('queues.json');
    if (raw == null || raw.isEmpty) return MultiQueueManager();
    try {
      return MultiQueueManager.decodeAll(raw);
    } on Object catch (_) {
      return MultiQueueManager();
    }
  }

  static Future<void> saveSongsCache(List<SongItem> songs) async {
    final String jsonStr = jsonEncode(
      songs.map((SongItem s) => s.toJson()).toList(),
    );
    await _writeAtomic('library_songs.json', jsonStr);
  }

  static Future<List<SongItem>> loadSongsCache() async {
    final String? raw = await _readSafe('library_songs.json');
    if (raw == null || raw.isEmpty) return <SongItem>[];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((dynamic e) => SongItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object catch (_) {
      return <SongItem>[];
    }
  }

  static Future<void> savePlaylists(List<MusicPlaylist> playlists) =>
      _writeAtomic(
        'playlists.json',
        jsonEncode(playlists.map((MusicPlaylist p) => p.toJson()).toList()),
      );

  static Future<List<MusicPlaylist>> loadPlaylists() async {
    final String? raw = await _readSafe('playlists.json');
    if (raw == null || raw.isEmpty) return <MusicPlaylist>[];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((dynamic e) => MusicPlaylist.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object catch (_) {
      return <MusicPlaylist>[];
    }
  }

  static Future<void> saveSmartRules(List<SmartRuleSet> rules) => _writeAtomic(
    'smart_rules.json',
    jsonEncode(
      rules
          .map(
            (SmartRuleSet r) => <String, dynamic>{
              'id': r.id,
              'name': r.name,
              'ruleJson': r.toRuleJson(),
            },
          )
          .toList(),
    ),
  );

  static Future<List<SmartRuleSet>> loadSmartRules() async {
    final String? raw = await _readSafe('smart_rules.json');
    if (raw == null || raw.isEmpty) return _defaultSmartRules();
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list.map((dynamic e) {
        final Map<String, dynamic> m = e as Map<String, dynamic>;
        return SmartRuleSet.fromRuleJson(
          m['id'] as String,
          m['name'] as String,
          m['ruleJson'] as String,
        );
      }).toList();
    } on Object catch (_) {
      return _defaultSmartRules();
    }
  }

  static List<SmartRuleSet> _defaultSmartRules() => const <SmartRuleSet>[
    SmartRuleSet(
      id: 'auto_recent',
      name: 'Recently Added',
      presetType: 'recently_added',
      limit: 100,
    ),
    SmartRuleSet(
      id: 'auto_most_played',
      name: 'Most Played',
      presetType: 'most_played',
      limit: 100,
    ),
    SmartRuleSet(
      id: 'auto_never_played',
      name: 'Never Played',
      presetType: 'never_played',
      limit: 200,
    ),
    SmartRuleSet(
      id: 'auto_favorites',
      name: 'Favorites',
      presetType: 'favorites',
      limit: 200,
    ),
    SmartRuleSet(
      id: 'auto_forgotten',
      name: 'Forgotten Favorites',
      presetType: 'forgotten_favorites',
      limit: 50,
    ),
    SmartRuleSet(
      id: 'auto_on_this_day',
      name: 'On This Day',
      presetType: 'on_this_day',
      limit: 50,
    ),
  ];

  static Future<void> saveBookmarks(List<SongBookmark> bookmarks) =>
      _writeAtomic(
        'bookmarks.json',
        jsonEncode(bookmarks.map((SongBookmark b) => b.toJson()).toList()),
      );

  static Future<List<SongBookmark>> loadBookmarks() async {
    final String? raw = await _readSafe('bookmarks.json');
    if (raw == null || raw.isEmpty) return <SongBookmark>[];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((dynamic e) => SongBookmark.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object catch (_) {
      return <SongBookmark>[];
    }
  }

  static Future<void> saveEqProfiles(Map<String, DeviceEqProfile> profiles) =>
      _writeAtomic(
        'eq_profiles.json',
        jsonEncode(
          profiles.map(
            (String k, DeviceEqProfile v) =>
                MapEntry<String, dynamic>(k, v.toJson()),
          ),
        ),
      );

  static Future<Map<String, DeviceEqProfile>> loadEqProfiles() async {
    final String? raw = await _readSafe('eq_profiles.json');
    if (raw == null || raw.isEmpty) return <String, DeviceEqProfile>{};
    try {
      final Map<String, dynamic> m = jsonDecode(raw) as Map<String, dynamic>;
      return m.map(
        (String k, dynamic v) => MapEntry<String, DeviceEqProfile>(
          k,
          DeviceEqProfile.fromJson(v as Map<String, dynamic>),
        ),
      );
    } on Object catch (_) {
      return <String, DeviceEqProfile>{};
    }
  }

  static Future<void> savePlayLogs(List<PlayLogEntry> logs) => _writeAtomic(
    'play_logs.json',
    jsonEncode(logs.map((PlayLogEntry l) => l.toJson()).toList()),
  );

  static Future<List<PlayLogEntry>> loadPlayLogs() async {
    final String? raw = await _readSafe('play_logs.json');
    if (raw == null || raw.isEmpty) return <PlayLogEntry>[];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((dynamic e) => PlayLogEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } on Object catch (_) {
      return <PlayLogEntry>[];
    }
  }

  static Future<void> saveTagHistory(List<TagHistoryEntry> entries) {
    final int cutoff = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;
    final List<TagHistoryEntry> pruned = entries
        .where((TagHistoryEntry e) => e.editedAtMs >= cutoff)
        .toList();
    return _writeAtomic(
      'tag_history.json',
      jsonEncode(pruned.map((TagHistoryEntry t) => t.toJson()).toList()),
    );
  }

  static Future<List<TagHistoryEntry>> loadTagHistory() async {
    final String? raw = await _readSafe('tag_history.json');
    if (raw == null || raw.isEmpty) return <TagHistoryEntry>[];
    try {
      final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (dynamic e) => TagHistoryEntry.fromJson(e as Map<String, dynamic>),
          )
          .toList();
    } on Object catch (_) {
      return <TagHistoryEntry>[];
    }
  }

  static Future<void> saveSettings(Map<String, dynamic> settings) =>
      _writeAtomic('settings.json', jsonEncode(settings));

  static Future<Map<String, dynamic>> loadSettings() async {
    final String? raw = await _readSafe('settings.json');
    if (raw == null || raw.isEmpty) return <String, dynamic>{};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } on Object catch (_) {
      return <String, dynamic>{};
    }
  }

  static Future<void> eraseAllListeningData() async {
    await _writeAtomic('play_logs.json', '[]');
  }

  static Future<MusicBackupPayload> buildFullBackup({
    required MultiQueueManager queueManager,
    required List<MusicPlaylist> playlists,
    required List<SongBookmark> bookmarks,
    required Map<String, DeviceEqProfile> eqProfiles,
    required List<PlayLogEntry> playLogs,
    required List<TagHistoryEntry> tagHistory,
    required Map<String, dynamic> settings,
    required List<SongItem> songs,
  }) async {
    final Map<String, dynamic> statsMap = <String, dynamic>{};
    for (final SongItem s in songs) {
      if (s.playCount > 0 || s.skipCount > 0 || s.rating > 0 || s.isFavorite) {
        statsMap[s.mediaKey] = <String, dynamic>{
          'playCount': s.playCount,
          'skipCount': s.skipCount,
          'lastPlayedAtMs': s.lastPlayedAtMs,
          'rating': s.rating,
          'isFavorite': s.isFavorite,
          'lastPositionMs': s.lastPositionMs,
        };
      }
    }
    return MusicBackupPayload(
      queues: jsonDecode(queueManager.encodeAll()) as Map<String, dynamic>,
      playlists: playlists,
      bookmarks: bookmarks,
      eqProfiles: eqProfiles.values.toList(),
      playLogs: playLogs,
      tagHistory: tagHistory,
      settings: settings,
      songStats: statsMap,
    );
  }
}
