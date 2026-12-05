// =============================================================================
// ZEB Music Module — Auto Playlist page. Tapping "Recently Added", "Most Played" ... opens the list of
// songs (before, the tap only started playing in the background and nothing opened). Tap a song to
// play it; the play button at the top plays the whole list from the start.
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../widgets/music_scope.dart';

class AutoPlaylistScreen extends StatelessWidget {
  final String queueId;
  final String title;
  final List<SongItem> songs;

  const AutoPlaylistScreen({
    super.key,
    required this.queueId,
    required this.title,
    required this.songs,
  });

  @override
  Widget build(BuildContext context) {
    final MusicPlayerController player = MusicScope.of(context).player;
    return ListenableBuilder(
      listenable: player,
      builder: (BuildContext context, _) {
        final String? currentKey = player.currentSong?.mediaKey;
        return Scaffold(
          appBar: AppBar(
            title: Text('$title (${songs.length})'),
            actions: <Widget>[
              if (songs.isNotEmpty)
                IconButton(
                  tooltip: 'Play all',
                  icon: const Icon(Icons.play_circle_fill_rounded),
                  onPressed: () => player.playQueueFromSongs(
                    queueId: queueId,
                    queueName: title,
                    songs: songs,
                  ),
                ),
            ],
          ),
          body: songs.isEmpty
              ? const Center(child: Text('No songs in this list yet.'))
              : ListView.builder(
                  itemCount: songs.length,
                  itemExtent: 64,
                  itemBuilder: (BuildContext context, int i) {
                    final SongItem song = songs[i];
                    return ListTile(
                      selected: song.mediaKey == currentKey,
                      leading: SongArtworkThumb(
                        song: song,
                        cache: player.artworkCache,
                        size: 44,
                      ),
                      title: Text(
                        song.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        song.artist,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => player.playQueueFromSongs(
                        queueId: queueId,
                        queueName: title,
                        songs: songs,
                        startIndex: i,
                      ),
                    );
                  },
                ),
        );
      },
    );
  }
}
