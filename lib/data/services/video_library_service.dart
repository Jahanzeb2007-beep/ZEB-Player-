import 'package:flutter/services.dart';

import '../db/media_key.dart';
import '../db/user_database.dart';
import '../../engines/player_engine.dart';

/// Resolves persistent user-data keys back to videos currently visible in MediaStore.
class VideoLibraryService {
  static const _channel = MethodChannel('zeb/media');

  static Future<List<Video>> loadVideos() async {
    final rows =
        await _channel.invokeListMethod<Map<dynamic, dynamic>>('videos') ??
        <Map<dynamic, dynamic>>[];
    return rows.map((row) => Video(Map<String, Object?>.from(row))).toList();
  }

  static Future<String> keyFor(Video video) =>
      MediaKey.forFile(video.path.isNotEmpty ? video.path : video.uri);

  static Future<Map<String, Video>> keyedVideos() async {
    final videos = await loadVideos();
    final result = <String, Video>{};
    for (final video in videos) {
      result[await keyFor(video)] = video;
    }
    return result;
  }

  static Future<void> addCurrentToPlaylist(
    UserDatabase db,
    int playlistId,
    Video video,
  ) async {
    await db.addToPlaylist(
      playlistId,
      await keyFor(video),
      pathFallback: video.uri,
    );
  }
}
