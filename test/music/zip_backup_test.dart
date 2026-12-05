import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:zeb_player/data/services/music_backup_service.dart';
import 'package:zeb_player/features/music/domain/models/music_models.dart';

void main() {
  test('Round-trips backup ZIP with valid SHA-256 checksum preview', () {
    const MusicBackupPayload payload = MusicBackupPayload(
      queues: <String, dynamic>{
        'activeQueueId': 'default',
        'queues': <dynamic>[
          <String, dynamic>{
            'id': 'default',
            'name': 'Now Playing',
            'mediaKeys': <String>['k1'],
          },
        ],
      },
      playlists: <MusicPlaylist>[
        MusicPlaylist(
          id: 'p1',
          name: 'Favorites',
          mediaKeys: <String>['k1'],
          createdAtMs: 100,
        ),
      ],
      bookmarks: <SongBookmark>[],
      eqProfiles: <DeviceEqProfile>[],
      playLogs: <PlayLogEntry>[],
      tagHistory: <TagHistoryEntry>[],
      settings: <String, dynamic>{'globalSpeed': 1.25},
      songStats: <String, dynamic>{},
    );

    final Uint8List zipBytes = MusicBackupService.buildBackupZipBytes(payload);
    final res = MusicBackupService.inspectBackupZipBytes(zipBytes);
    expect(res.preview.checksumValid, true);
    expect(res.preview.playlistCount, 1);
    expect(res.preview.queueCount, 1);
    expect(res.payload?.settings['globalSpeed'], 1.25);
  });
}
