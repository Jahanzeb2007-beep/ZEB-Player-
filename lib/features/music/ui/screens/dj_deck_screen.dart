// =============================================================================
// ZEB Music Module — Dual-Deck DJ Crossfader, Smooth Flow Queue Sorter
// & Per-Track Intro/Outro Skipper Studio Screen
// =============================================================================

import 'package:flutter/material.dart';
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../widgets/music_scope.dart';

class DjDeckScreen extends StatelessWidget {
  const DjDeckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final MusicScope scope = MusicScope.of(context);
    final MusicPlayerController player = scope.player;
    final MusicLibraryController library = scope.library;
    final ColorScheme cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[player, library]),
      builder: (BuildContext context, _) {
        final SongItem? deckA = player.currentSong;
        final SongItem? deckB = player.deckBSong;
        final List<SongItem> allSongs = library.visibleSongs;

        return Scaffold(
          appBar: AppBar(title: const Text('Dual-Deck DJ & Smooth Flow')),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              // Deck A + Deck B Side-by-Side Cards
              Row(
                children: <Widget>[
                  Expanded(
                    child: Card(
                      color: cs.primaryContainer.withValues(alpha: 0.35),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'DECK A (LIVE)',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              deckA?.title ?? 'Nothing loaded',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              deckA?.artist ?? 'Select a song',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: <Widget>[
                                IconButton(
                                  icon: Icon(
                                    player.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                  onPressed: player.togglePlayPause,
                                ),
                                Text(
                                  '${((1.0 - player.deckCrossfader) * 100).round()}%',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.labelMedium,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Card(
                      color: cs.secondaryContainer.withValues(alpha: 0.35),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'DECK B (CUE)',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              deckB?.title ?? 'Load track below',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              deckB?.artist ?? 'Cue next mix track',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: <Widget>[
                                IconButton(
                                  icon: Icon(
                                    player.isDeckBPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                  ),
                                  onPressed: deckB == null
                                      ? null
                                      : player.toggleDeckBPlay,
                                ),
                                Text(
                                  '${(player.deckCrossfader * 100).round()}%',
                                  style: Theme.of(
                                    context,
                                  ).textTheme.labelMedium,
                                ),
                                const Spacer(),
                                if (deckB != null)
                                  TextButton(
                                    onPressed: player.swapToDeckB,
                                    child: const Text('Promote'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Live Manual DJ Crossfader
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          const Text('Deck A'),
                          Expanded(
                            child: Text(
                              'Manual DJ Crossfader',
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          ),
                          const Text('Deck B'),
                        ],
                      ),
                      Slider(
                        value: player.deckCrossfader,
                        min: 0.0,
                        max: 1.0,
                        onChanged: player.setDeckCrossfader,
                      ),
                      if (deckB != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: player.unloadDeckB,
                            icon: const Icon(Icons.eject_rounded, size: 18),
                            label: const Text('Eject Deck B'),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Smooth Acoustic Flow Queue Sorter (World-First On-Device BPM/Energy Curve)
              Card(
                child: ListTile(
                  leading: Icon(Icons.auto_graph_rounded, color: cs.primary),
                  title: const Text('Smooth DJ Flow Queue Sorter'),
                  subtitle: const Text(
                    'Analyzes queued tracks locally (BPM + energy + crest factor) and builds a warm-up -> peak -> cool-down mix arc.',
                  ),
                  trailing: player.isAnalyzingDna
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : FilledButton.tonal(
                          onPressed: player.analyzeQueueAndSortSmoothFlow,
                          child: const Text('Sort Flow'),
                        ),
                ),
              ),
              const SizedBox(height: 12),

              // Intro / Outro Auto-Skipper
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Intro & Outro Auto-Skipper',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Automatically skips silence or long intros/outros on tracks over 15s.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Row(
                        children: <Widget>[
                          SizedBox(
                            width: 110,
                            child: Text(
                              'Skip Intro: ${player.introOutroRule.skipIntroSeconds}s',
                            ),
                          ),
                          Expanded(
                            child: Slider(
                              value: player.introOutroRule.skipIntroSeconds
                                  .toDouble(),
                              min: 0,
                              max: 45,
                              divisions: 45,
                              onChanged: (double v) => player.setIntroOutroRule(
                                IntroOutroRule(
                                  skipIntroSeconds: v.round(),
                                  skipOutroSeconds:
                                      player.introOutroRule.skipOutroSeconds,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: <Widget>[
                          SizedBox(
                            width: 110,
                            child: Text(
                              'Skip Outro: ${player.introOutroRule.skipOutroSeconds}s',
                            ),
                          ),
                          Expanded(
                            child: Slider(
                              value: player.introOutroRule.skipOutroSeconds
                                  .toDouble(),
                              min: 0,
                              max: 45,
                              divisions: 45,
                              onChanged: (double v) => player.setIntroOutroRule(
                                IntroOutroRule(
                                  skipIntroSeconds:
                                      player.introOutroRule.skipIntroSeconds,
                                  skipOutroSeconds: v.round(),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Cue Deck B from Library
              Text(
                'Load Track to Deck B',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              ...allSongs
                  .take(40)
                  .map(
                    (SongItem s) => ListTile(
                      dense: true,
                      leading: const Icon(Icons.album_rounded),
                      title: Text(
                        s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        '${s.artist} · ${formatDurationMs(s.durationMs)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: FilledButton.tonal(
                        onPressed: () => player.loadDeckB(s),
                        child: const Text('Cue B'),
                      ),
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }
}
