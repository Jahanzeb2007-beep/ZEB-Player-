// =============================================================================
// ZEB Music Module — Persistent Mini Player Bar
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/music_strings.dart';
import 'music_scope.dart';

class MusicMiniPlayer extends StatelessWidget {
  final VoidCallback onOpenNowPlaying;
  final VoidCallback onOpenQueues;

  const MusicMiniPlayer({
    super.key,
    required this.onOpenNowPlaying,
    required this.onOpenQueues,
  });

  @override
  Widget build(BuildContext context) {
    final MusicPlayerController player = MusicScope.of(context).player;
    final MusicStrings str = MusicStrings.of(context);
    final ColorScheme cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: player,
      builder: (BuildContext context, _) {
        final SongItem? song = player.currentSong;
        final double progress = player.duration.inMilliseconds > 0
            ? (player.position.inMilliseconds / player.duration.inMilliseconds)
                .clamp(0.0, 1.0)
            : 0.0;

        return Material(
          color: cs.surfaceContainerHigh,
          elevation: 2,
          child: InkWell(
            onTap: song != null ? onOpenNowPlaying : null,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                LinearProgressIndicator(
                  value: song != null ? progress : 0,
                  minHeight: 2.5,
                  backgroundColor: cs.surfaceContainerHighest,
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
                  child: Row(
                    children: <Widget>[
                      if (song != null)
                        SongArtworkThumb(
                          song: song,
                          cache: player.artworkCache,
                          size: 44,
                          radius: 8,
                        )
                      else
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: cs.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.audiotrack_rounded,
                              color: cs.onSurfaceVariant),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              song?.title ?? str.t('nothingPlaying'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              song != null
                                  ? '${song.artist} · ${player.activeQueue.name}'
                                  : str.t('tapSongToPlay'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: str.t('queues'),
                        icon: const Icon(Icons.queue_music_rounded),
                        onPressed: onOpenQueues,
                      ),
                      IconButton(
                        tooltip: player.isPlaying ? 'Pause' : 'Play',
                        icon: Icon(
                          player.isPlaying
                              ? Icons.pause_circle_filled_rounded
                              : Icons.play_circle_filled_rounded,
                          size: 32,
                          color: cs.primary,
                        ),
                        onPressed: player.togglePlayPause,
                      ),
                      IconButton(
                        tooltip: 'Next',
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: song != null ? () => player.next() : null,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
