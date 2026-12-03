// =============================================================================
// ZEB Music Module — Full Backup & Restore Service (Pure-Dart ZIP + Checksum)
// Backs up queues, playlists, stats, bookmarks, EQ profiles, tag history,
// ratings, smart playlists, and settings. Supports integrity check & preview.
// =============================================================================

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import '../../features/music/domain/models/music_models.dart';
import '../../features/music/domain/services/zip_codec.dart';

class BackupPreviewSummary {
  final int version;
  final int createdAtMs;
  final int queueCount;
  final int playlistCount;
  final int bookmarkCount;
  final int eqProfileCount;
  final int statsCount;
  final int playLogCount;
  final bool checksumValid;
  final String sha256Hex;

  const BackupPreviewSummary({
    required this.version,
    required this.createdAtMs,
    required this.queueCount,
    required this.playlistCount,
    required this.bookmarkCount,
    required this.eqProfileCount,
    required this.statsCount,
    required this.playLogCount,
    required this.checksumValid,
    required this.sha256Hex,
  });
}

class MusicBackupPayload {
  final Map<String, dynamic> queues;
  final List<MusicPlaylist> playlists;
  final List<SongBookmark> bookmarks;
  final List<DeviceEqProfile> eqProfiles;
  final List<PlayLogEntry> playLogs;
  final List<TagHistoryEntry> tagHistory;
  final Map<String, dynamic> settings;
  final Map<String, dynamic> songStats;

  const MusicBackupPayload({
    required this.queues,
    required this.playlists,
    required this.bookmarks,
    required this.eqProfiles,
    required this.playLogs,
    required this.tagHistory,
    required this.settings,
    required this.songStats,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'version': 2,
        'createdAtMs': DateTime.now().millisecondsSinceEpoch,
        'queues': queues,
        'playlists': playlists.map((MusicPlaylist p) => p.toJson()).toList(),
        'bookmarks': bookmarks.map((SongBookmark b) => b.toJson()).toList(),
        'eqProfiles':
            eqProfiles.map((DeviceEqProfile e) => e.toJson()).toList(),
        'playLogs': playLogs.map((PlayLogEntry l) => l.toJson()).toList(),
        'tagHistory':
            tagHistory.map((TagHistoryEntry t) => t.toJson()).toList(),
        'settings': settings,
        'songStats': songStats,
      };

  factory MusicBackupPayload.fromJson(Map<String, dynamic> m) =>
      MusicBackupPayload(
        queues: Map<String, dynamic>.from(
            (m['queues'] as Map?) ?? <String, dynamic>{}),
        playlists: ((m['playlists'] as List<dynamic>?) ?? <dynamic>[])
            .map((dynamic e) =>
                MusicPlaylist.fromJson(e as Map<String, dynamic>))
            .toList(),
        bookmarks: ((m['bookmarks'] as List<dynamic>?) ?? <dynamic>[])
            .map(
                (dynamic e) => SongBookmark.fromJson(e as Map<String, dynamic>))
            .toList(),
        eqProfiles: ((m['eqProfiles'] as List<dynamic>?) ?? <dynamic>[])
            .map((dynamic e) =>
                DeviceEqProfile.fromJson(e as Map<String, dynamic>))
            .toList(),
        playLogs: ((m['playLogs'] as List<dynamic>?) ?? <dynamic>[])
            .map(
                (dynamic e) => PlayLogEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        tagHistory: ((m['tagHistory'] as List<dynamic>?) ?? <dynamic>[])
            .map((dynamic e) =>
                TagHistoryEntry.fromJson(e as Map<String, dynamic>))
            .toList(),
        settings: Map<String, dynamic>.from(
            (m['settings'] as Map?) ?? <String, dynamic>{}),
        songStats: Map<String, dynamic>.from(
            (m['songStats'] as Map?) ?? <String, dynamic>{}),
      );
}

class MusicBackupService {
  static Uint8List buildBackupZipBytes(MusicBackupPayload payload) {
    final String payloadJson = jsonEncode(payload.toJson());
    final Uint8List payloadBytes = Uint8List.fromList(utf8.encode(payloadJson));
    final String checksum = sha256.convert(payloadBytes).toString();

    final Map<String, dynamic> manifest = <String, dynamic>{
      'module': 'zeb_music',
      'version': 2,
      'createdAtMs': DateTime.now().millisecondsSinceEpoch,
      'payloadSha256': checksum,
    };

    return PureZipCodec.encode(<ZipEntryData>[
      ZipEntryData('zeb_music_payload.json', payloadBytes),
      ZipEntryData(
        'manifest.json',
        Uint8List.fromList(utf8.encode(jsonEncode(manifest))),
      ),
    ]);
  }

  static ({BackupPreviewSummary preview, MusicBackupPayload? payload})
      inspectBackupZipBytes(Uint8List zipBytes) {
    final List<ZipEntryData> entries = PureZipCodec.decode(zipBytes);
    ZipEntryData? payloadEntry;
    ZipEntryData? manifestEntry;

    for (final ZipEntryData e in entries) {
      if (e.name == 'zeb_music_payload.json') payloadEntry = e;
      if (e.name == 'manifest.json') manifestEntry = e;
    }

    if (payloadEntry == null || manifestEntry == null) {
      throw const FormatException('Not a valid ZEB Music backup archive');
    }

    final Map<String, dynamic> manifest =
        jsonDecode(utf8.decode(manifestEntry.bytes)) as Map<String, dynamic>;
    final String actualSha = sha256.convert(payloadEntry.bytes).toString();
    final String expectedSha = (manifest['payloadSha256'] ?? '') as String;
    final bool valid = actualSha == expectedSha;

    final Map<String, dynamic> rawPayload =
        jsonDecode(utf8.decode(payloadEntry.bytes)) as Map<String, dynamic>;
    final MusicBackupPayload parsed = MusicBackupPayload.fromJson(rawPayload);

    final List<dynamic> qList =
        (parsed.queues['queues'] as List<dynamic>?) ?? const <dynamic>[];

    return (
      preview: BackupPreviewSummary(
        version: (manifest['version'] as num?)?.toInt() ?? 2,
        createdAtMs: (manifest['createdAtMs'] as num?)?.toInt() ?? 0,
        queueCount: qList.length,
        playlistCount: parsed.playlists.length,
        bookmarkCount: parsed.bookmarks.length,
        eqProfileCount: parsed.eqProfiles.length,
        statsCount: parsed.songStats.length,
        playLogCount: parsed.playLogs.length,
        checksumValid: valid,
        sha256Hex: actualSha,
      ),
      payload: valid ? parsed : null,
    );
  }

  static Future<File> writeBackupToAppDir(
    MusicBackupPayload payload, {
    String? customFileName,
  }) async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final Directory backupDir = Directory('${dir.path}/zeb_music_backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    final String stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final String name = customFileName ?? 'zeb_music_backup_$stamp.zip';
    final File out = File('${backupDir.path}/$name');
    await out.writeAsBytes(buildBackupZipBytes(payload), flush: true);
    return out;
  }
}
