// =============================================================================
// ZEB Music Module — Car Mode & One-Handed Mode Overlay
// High-contrast, large touch targets for safe eyes-free control.
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/music_strings.dart';
import '../widgets/music_scope.dart';

class CarModeScreen extends StatelessWidget {
  const CarModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final MusicPlayerController player = MusicScope.of(context).player;
    final MusicStrings str = MusicStrings.of(context);
    final ColorScheme cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: player,
      builder: (BuildContext context, _) {
        final SongItem? song = player.currentSong;
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: Text(str.t('carMode')),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Column(
                    children: <Widget>[
                      Text(
                        song?.title ?? str.t('nothingPlaying'),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        song?.artist ?? '',
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      IconButton(
                        iconSize: 64,
                        color: Colors.white,
                        icon: const Icon(Icons.skip_previous_rounded),
                        onPressed: player.previous,
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: cs.primary,
                          minimumSize: const Size(112, 112),
                          shape: const CircleBorder(),
                        ),
                        onPressed: player.togglePlayPause,
                        child: Icon(
                          player.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 64,
                          color: cs.onPrimary,
                        ),
                      ),
                      IconButton(
                        iconSize: 64,
                        color: Colors.white,
                        icon: const Icon(Icons.skip_next_rounded),
                        onPressed: () => player.next(),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: <Widget>[
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size(140, 56),
                        ),
                        onPressed: () =>
                            player.seekRelative(const Duration(seconds: -10)),
                        icon: const Icon(Icons.replay_10_rounded),
                        label: const Text(
                          '-10s',
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          minimumSize: const Size(140, 56),
                        ),
                        onPressed: () =>
                            player.seekRelative(const Duration(seconds: 30)),
                        icon: const Icon(Icons.forward_30_rounded),
                        label: const Text(
                          '+30s',
                          style: TextStyle(fontSize: 18),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
