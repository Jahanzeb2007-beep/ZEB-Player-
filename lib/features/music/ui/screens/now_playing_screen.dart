// =============================================================================
// ZEB Music Module — Full Now Playing Screen
// Swipeable tabs (Queue | Artwork | Synced Lyrics), Gesture Artwork Swipe,
// Waveform Seekbar, A-B Repeat, Bookmarks, -10s/+30s, Speed, Sleep Timer,
// Cast Sheet, and Honest Song Info (showing active Engine & Why).
// =============================================================================

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:zeb_player/core/music_host.dart';
import 'package:zeb_player/data/services/music_cast_adapter.dart'
    show CastDevice;
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/music_strings.dart';
import '../../domain/services/sleep_timer_controller.dart';
import '../widgets/music_scope.dart';
import '../widgets/karaoke_lyrics_view.dart';
import '../widgets/playlist_picker_sheet.dart';
import '../widgets/waveform_seekbar.dart';
import 'dj_deck_screen.dart';
import 'equalizer_screen.dart';
import 'lyrics_tag_editor_screen.dart';
import 'hyper_core_screen.dart';

class NowPlayingScreen extends StatefulWidget {
  const NowPlayingScreen({super.key});

  @override
  State<NowPlayingScreen> createState() => _NowPlayingScreenState();
}

class _NowPlayingScreenState extends State<NowPlayingScreen> {
  final PageController _pageController = PageController(initialPage: 1);
  int _pageIndex = 1; // 0: Queue, 1: Artwork, 2: Lyrics
  bool _blurredBackdrop = true;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MusicScope scope = MusicScope.of(context);
    final MusicPlayerController player = scope.player;
    final MusicLibraryController library = scope.library;
    final MusicStrings str = MusicStrings.of(context);
    final ColorScheme cs = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[player, library]),
      builder: (BuildContext context, _) {
        final SongItem? song = player.currentSong;
        if (song == null) {
          return Scaffold(
            appBar: AppBar(title: Text(str.t('nowPlaying'))),
            body: Center(child: Text(str.t('nothingPlaying'))),
          );
        }

        final bool childLock = MusicHost.childLock;
        final List<SongBookmark> songBookmarks = library.bookmarks
            .where((SongBookmark b) => b.mediaKey == song.mediaKey)
            .toList();

        return Scaffold(
          body: Container(
            decoration: BoxDecoration(
              gradient:
                  (_blurredBackdrop && player.hardwareTier.enableBackdropBlur)
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: <Color>[
                        cs.primaryContainer.withValues(alpha: 0.55),
                        cs.surface,
                        cs.surface,
                      ],
                    )
                  : null,
            ),
            child: SafeArea(
              child: Column(
                children: <Widget>[
                  // Top Bar
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: Row(
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Back',
                          icon: const Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 30,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                        Expanded(
                          child: Column(
                            children: <Widget>[
                              Text(
                                player.activeQueue.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              SegmentedButton<int>(
                                showSelectedIcon: false,
                                segments: <ButtonSegment<int>>[
                                  ButtonSegment<int>(
                                    value: 0,
                                    label: Text(str.t('queues')),
                                  ),
                                  const ButtonSegment<int>(
                                    value: 1,
                                    label: Text('Art'),
                                  ),
                                  ButtonSegment<int>(
                                    value: 2,
                                    label: Text(str.t('lyrics')),
                                  ),
                                ],
                                selected: <int>{_pageIndex},
                                onSelectionChanged: (Set<int> sel) {
                                  final int target = sel.first;
                                  unawaited(
                                    _pageController.animateToPage(
                                      target,
                                      duration: const Duration(
                                        milliseconds: 220,
                                      ),
                                      curve: Curves.easeOutCubic,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Cast',
                          icon: Icon(
                            player.castAdapter.isConnected
                                ? Icons.cast_connected_rounded
                                : Icons.cast_rounded,
                            color: player.castAdapter.isConnected
                                ? cs.primary
                                : null,
                          ),
                          onPressed: () =>
                              _showCastSheet(context, player, song),
                        ),
                        IconButton(
                          tooltip: str.t('songInfo'),
                          icon: const Icon(Icons.info_outline_rounded),
                          onPressed: () =>
                              _showSongInfoDialog(context, player, song),
                        ),
                      ],
                    ),
                  ),

                  if (player.statusNotice != null)
                    Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: cs.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        player.statusNotice!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),

                  // Swipeable Center Area
                  Expanded(
                    child: PageView(
                      controller: _pageController,
                      onPageChanged: (int p) => setState(() => _pageIndex = p),
                      children: <Widget>[
                        _buildInlineQueue(context, player, library),
                        _buildArtworkView(context, player, library, song),
                        _buildLyricsView(context, player, library, song),
                      ],
                    ),
                  ),

                  // Song Metadata + Favorite + Rating + Bookmarks
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                song.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                '${song.artist} · ${song.album}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: cs.onSurfaceVariant),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Favorite',
                          icon: Icon(
                            song.isFavorite
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: song.isFavorite ? cs.error : null,
                          ),
                          onPressed: () =>
                              library.toggleFavorite(song.mediaKey),
                        ),
                        IconButton(
                          tooltip: str.t('addToPlaylists'),
                          icon: const Icon(Icons.playlist_add_rounded),
                          onPressed: () =>
                              PlaylistPickerSheet.show(context, library, song),
                        ),
                      ],
                    ),
                  ),

                  // Waveform Seekbar & Times
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      children: <Widget>[
                        WaveformSeekBar(
                          position: player.position,
                          duration: player.duration,
                          peaks: player.waveformPeaks,
                          abLoop: player.abLoop,
                          bookmarks: songBookmarks,
                          onSeek: player.seek,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: <Widget>[
                            Text(
                              formatDurationMs(player.position.inMilliseconds),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                            Text(
                              '${player.activeEngineKind?.name.toUpperCase() ?? 'AUTO'} · ${song.extension.toUpperCase()}',
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                            Text(
                              formatDurationMs(player.duration.inMilliseconds),
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Primary Playback Controls (-10s, Prev, Play/Pause, Next, +30s)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Back 10s',
                          icon: const Icon(Icons.replay_10_rounded),
                          onPressed: () =>
                              player.seekRelative(const Duration(seconds: -10)),
                        ),
                        IconButton(
                          tooltip: 'Previous',
                          icon: const Icon(
                            Icons.skip_previous_rounded,
                            size: 36,
                          ),
                          onPressed: player.previous,
                        ),
                        IconButton(
                          tooltip: player.isPlaying ? 'Pause' : 'Play',
                          icon: Icon(
                            player.isPlaying
                                ? Icons.pause_circle_filled_rounded
                                : Icons.play_circle_filled_rounded,
                            size: 64,
                            color: cs.primary,
                          ),
                          onPressed: player.togglePlayPause,
                        ),
                        IconButton(
                          tooltip: 'Next',
                          icon: const Icon(Icons.skip_next_rounded, size: 36),
                          onPressed: () => player.next(),
                        ),
                        IconButton(
                          tooltip: 'Forward 30s',
                          icon: const Icon(Icons.forward_30_rounded),
                          onPressed: () =>
                              player.seekRelative(const Duration(seconds: 30)),
                        ),
                      ],
                    ),
                  ),

                  // Secondary Utility Strip (Shuffle, Repeat, EQ, Speed, Sleep Timer, Bookmark, A-B)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    child: Row(
                      children: <Widget>[
                        IconButton(
                          tooltip: 'Shuffle',
                          icon: Icon(
                            Icons.shuffle_rounded,
                            color: player.activeQueue.shuffleEnabled
                                ? cs.primary
                                : null,
                          ),
                          onPressed: player.toggleShuffle,
                        ),
                        IconButton(
                          tooltip:
                              'Repeat: ${player.activeQueue.repeatMode.name}',
                          icon: Icon(
                            player.activeQueue.repeatMode ==
                                    RepeatModeAdvanced.repeatOne
                                ? Icons.repeat_one_rounded
                                : Icons.repeat_rounded,
                            color:
                                player.activeQueue.repeatMode !=
                                    RepeatModeAdvanced.off
                                ? cs.primary
                                : null,
                          ),
                          onPressed: player.cycleRepeatMode,
                        ),
                        ActionChip(
                          avatar: const Icon(Icons.equalizer_rounded, size: 18),
                          label: Text(str.t('equalizer')),
                          onPressed: () => Navigator.push(
                            context,
                            MusicScope.route<void>(
                              context,
                              const EqualizerScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          avatar: Icon(
                            player.abBypass
                                ? Icons.hearing_disabled_rounded
                                : Icons.hearing_rounded,
                            size: 18,
                          ),
                          label: Text(player.abBypass ? 'RAW' : 'DSP'),
                          onPressed: player.toggleAbBypass,
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          avatar: const Icon(Icons.tune_rounded, size: 18),
                          label: const Text('DJ Deck'),
                          onPressed: () => Navigator.push(
                            context,
                            MusicScope.route<void>(
                              context,
                              const DjDeckScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          avatar: const Icon(Icons.bolt_rounded, size: 18),
                          label: const Text('HyperCore'),
                          onPressed: () => Navigator.push(
                            context,
                            MusicScope.route<void>(
                              context,
                              const HyperCoreScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          label: Text(
                            '${player.currentSpeed.toStringAsFixed(2)}x',
                          ),
                          onPressed: () => _showSpeedDialog(context, player),
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          avatar: const Icon(Icons.bedtime_outlined, size: 18),
                          label: Text(
                            player.sleepTimer.snapshot().isActive
                                ? 'Timer ON'
                                : str.t('sleepTimer'),
                          ),
                          onPressed: () =>
                              _showSleepTimerSheet(context, player),
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          avatar: const Icon(
                            Icons.bookmark_add_outlined,
                            size: 18,
                          ),
                          label: const Text('Bookmark'),
                          onPressed: () => _addBookmarkDialog(
                            context,
                            library,
                            player,
                            song,
                          ),
                        ),
                        const SizedBox(width: 6),
                        ActionChip(
                          label: Text(
                            player.abLoop.isActive
                                ? 'A-B ON'
                                : player.abLoop.pointA != null
                                ? 'Set B'
                                : 'A-B',
                          ),
                          onPressed: () {
                            if (player.abLoop.isActive) {
                              player.clearAbLoop();
                            } else if (player.abLoop.pointA == null) {
                              player.setAbPointA();
                            } else {
                              player.setAbPointB();
                            }
                          },
                        ),
                        if (!childLock) ...<Widget>[
                          const SizedBox(width: 6),
                          ActionChip(
                            avatar: const Icon(
                              Icons.edit_note_rounded,
                              size: 18,
                            ),
                            label: Text(str.t('tagEditor')),
                            onPressed: () => Navigator.push(
                              context,
                              MusicScope.route<void>(
                                context,
                                LyricsTagEditorScreen(songs: <SongItem>[song]),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildArtworkView(
    BuildContext context,
    MusicPlayerController player,
    MusicLibraryController library,
    SongItem song,
  ) {
    return GestureDetector(
      onHorizontalDragEnd: (DragEndDetails details) {
        final double v = details.primaryVelocity ?? 0;
        if (v < -300) {
          unawaited(player.next());
        } else if (v > 300) {
          unawaited(player.previous());
        }
      },
      onLongPress: () => setState(() => _blurredBackdrop = !_blurredBackdrop),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            SongArtworkThumb(
              song: song,
              cache: player.artworkCache,
              size: 250,
              radius: 20,
            ),
            const SizedBox(height: 12),
            // Half-star rating bar
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List<Widget>.generate(5, (int idx) {
                final double starVal = idx + 1.0;
                final IconData icon = song.rating >= starVal
                    ? Icons.star_rounded
                    : song.rating >= starVal - 0.5
                    ? Icons.star_half_rounded
                    : Icons.star_border_rounded;
                return IconButton(
                  icon: Icon(icon, color: Colors.amber),
                  onPressed: () {
                    final double next = (song.rating == starVal)
                        ? starVal - 0.5
                        : starVal;
                    unawaited(library.setRating(song.mediaKey, next));
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInlineQueue(
    BuildContext context,
    MusicPlayerController player,
    MusicLibraryController library,
  ) {
    final q = player.activeQueue;
    if (q.mediaKeys.isEmpty) {
      return const Center(child: Text('Active queue is empty'));
    }
    return Column(
      children: <Widget>[
        SwitchListTile(
          dense: true,
          title: Text(MusicStrings.of(context).t('stopAfterCurrent')),
          value: q.stopAfterCurrent,
          onChanged: (_) => player.toggleStopAfterCurrent(),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: q.mediaKeys.length,
            itemExtent: 58,
            itemBuilder: (BuildContext context, int i) {
              final SongItem? s = library.songMap[q.mediaKeys[i]];
              if (s == null) return const SizedBox.shrink();
              final bool current = i == q.currentIndex;
              return ListTile(
                dense: true,
                selected: current,
                leading: Text('${i + 1}'),
                title: Text(
                  s.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  s.artist,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () {
                  player.queueManager.updateQueue(q.copyWith(currentIndex: i));
                  unawaited(player.playSong(s, resetPosition: true));
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLyricsView(
    BuildContext context,
    MusicPlayerController player,
    MusicLibraryController library,
    SongItem song,
  ) {
    // The .lrc file is read in the background, so building the screen never blocks on disk.
    // The file is read again on every rebuild (as before), so edits made in the lyrics editor show up.
    if (song.embeddedLyrics.isNotEmpty || song.lyricsPath.isEmpty) {
      return _lyricsBody(context, player, song, song.embeddedLyrics);
    }
    return FutureBuilder<String>(
      future: _readLyricsFile(song.lyricsPath),
      builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
        // While the file is being read again, the last text stays on screen (no flicker).
        if (!snapshot.hasData) return const SizedBox.shrink();
        return _lyricsBody(context, player, song, snapshot.data!);
      },
    );
  }

  Future<String> _readLyricsFile(String path) async {
    try {
      final File f = File(path);
      if (await f.exists()) return await f.readAsString();
    } on Object catch (e) {
      debugPrint('lyrics file could not be read: $e');
    }
    return '';
  }

  Widget _lyricsBody(
    BuildContext context,
    MusicPlayerController player,
    SongItem song,
    String rawLyrics,
  ) {
    if (rawLyrics.trim().isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text('No embedded or .lrc lyrics found for this song.'),
            const SizedBox(height: 12),
            if (!MusicHost.childLock)
              FilledButton.tonal(
                onPressed: () => Navigator.push(
                  context,
                  MusicScope.route<void>(
                    context,
                    LyricsTagEditorScreen(
                      songs: <SongItem>[song],
                      openLyricsTab: true,
                    ),
                  ),
                ),
                child: const Text('Add or Sync Lyrics'),
              ),
          ],
        ),
      );
    }

    return KaraokeLyricsView(player: player, rawLyrics: rawLyrics);
  }

  void _showSongInfoDialog(
    BuildContext context,
    MusicPlayerController player,
    SongItem song,
  ) {
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(MusicStrings.of(context).t('songInfo')),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _kv('Active Engine', player.activeEngineKind?.name ?? 'Idle'),
                _kv(
                  'Routing Reason',
                  player.lastEngineDecision?.reason ?? 'Not started',
                ),
                _kv(
                  'Format / Codec',
                  '${song.container.toUpperCase()} / ${song.codec}',
                ),
                _kv('Bitrate', '${song.bitrateKbps} kbps'),
                _kv(
                  'Sample Rate',
                  '${song.sampleRateHz} Hz · ${song.bitDepth}-bit · ${song.channels}ch',
                ),
                _kv(
                  'ReplayGain Track',
                  song.replayGainTrackDb != null
                      ? '${song.replayGainTrackDb!.toStringAsFixed(2)} dB'
                      : 'Not scanned',
                ),
                if (player.currentSongDna != null)
                  _kv(
                    'Acoustic DNA',
                    '${player.currentSongDna!.moodLabel} · ${player.currentSongDna!.estimatedBpm} BPM · DR ${player.currentSongDna!.dynamicRangeDb.toStringAsFixed(1)} dB',
                  ),
                if (player.currentSpectrumCheck != null)
                  _kv('Spectrum Check', player.currentSpectrumCheck!.verdict),
                _kv(
                  'File Size',
                  '${(song.sizeBytes / (1024 * 1024)).toStringAsFixed(2)} MB',
                ),
                _kv('Path', song.path.isNotEmpty ? song.path : song.uri),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(String k, String v) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: RichText(
      text: TextSpan(
        style: DefaultTextStyle.of(context).style,
        children: <InlineSpan>[
          TextSpan(
            text: '$k: ',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          TextSpan(text: v),
        ],
      ),
    ),
  );

  void _showSpeedDialog(BuildContext context, MusicPlayerController player) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => ListenableBuilder(
          listenable: player,
          builder: (BuildContext context, _) => Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  'Playback Speed (${player.currentSpeed.toStringAsFixed(2)}x)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Slider(
                  value: player.currentSpeed,
                  min: 0.5,
                  max: 3.0,
                  divisions: 25,
                  label: '${player.currentSpeed.toStringAsFixed(2)}x',
                  onChanged: player.setSpeed,
                ),
                SwitchListTile(
                  title: const Text('Remember speed per song'),
                  value: player.speedMode == SpeedModeAdvanced.perTrack,
                  onChanged: (bool v) => player.setSpeedMode(
                    v ? SpeedModeAdvanced.perTrack : SpeedModeAdvanced.global,
                  ),
                ),
                SwitchListTile(
                  title: const Text('Speech / Podcast clarity mode'),
                  value: player.speechPodcastMode,
                  onChanged: player.setSpeechPodcastMode,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showSleepTimerSheet(
    BuildContext context,
    MusicPlayerController player,
  ) {
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => StatefulBuilder(
          builder: (BuildContext context, StateSetter setLocal) {
            final SleepTimerSnapshot snap = player.sleepTimer.snapshot();
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    MusicStrings.of(context).t('sleepTimer'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (snap.isActive)
                    ListTile(
                      title: Text(
                        snap.mode == SleepTimerMode.duration
                            ? 'Stops in ${snap.remainingTime.inMinutes}m ${snap.remainingTime.inSeconds % 60}s'
                            : 'Stops after ${snap.remainingSongs} song(s)',
                      ),
                      trailing: TextButton(
                        onPressed: () {
                          player.sleepTimer.cancel();
                          setLocal(() {});
                        },
                        child: const Text('Cancel'),
                      ),
                    ),
                  const Text('Quick timers (minutes):'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: player.sleepTimer.recentMinutePresets.map((
                      int mins,
                    ) {
                      return FilledButton.tonal(
                        onPressed: () {
                          player.sleepTimer.startMinutes(mins, fadeOut: true);
                          Navigator.pop(context);
                        },
                        child: Text('$mins min'),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  const Text('Stop after N songs:'),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: <int>[1, 2, 3, 5].map((int count) {
                      return OutlinedButton(
                        onPressed: () {
                          player.sleepTimer.startSongs(count, fadeOut: true);
                          Navigator.pop(context);
                        },
                        child: Text('$count song${count > 1 ? 's' : ''}'),
                      );
                    }).toList(),
                  ),
                  SwitchListTile(
                    title: const Text('Gradually fade out last song'),
                    value: player.sleepTimer.fadeOutLastSong,
                    onChanged: (bool v) {
                      player.sleepTimer.fadeOutLastSong = v;
                      setLocal(() {});
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _addBookmarkDialog(
    BuildContext context,
    MusicLibraryController library,
    MusicPlayerController player,
    SongItem song,
  ) {
    final TextEditingController ctrl = TextEditingController();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(
            'Bookmark at ${formatDurationMs(player.position.inMilliseconds)}',
          ),
          content: TextField(
            controller: ctrl,
            decoration: const InputDecoration(
              hintText: 'Note (e.g. Guitar solo)',
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                await library.addBookmark(
                  song.mediaKey,
                  player.position.inMilliseconds,
                  ctrl.text,
                );
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCastSheet(
    BuildContext context,
    MusicPlayerController player,
    SongItem song,
  ) async {
    final List<CastDevice> devices = await player.castAdapter.discoverDevices();
    if (!context.mounted) return;
    unawaited(
      showModalBottomSheet<void>(
        context: context,
        builder: (_) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Cast Music (Local LAN)',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (player.castAdapter.isConnected)
                ListTile(
                  leading: const Icon(Icons.cast_connected_rounded),
                  title: Text(
                    'Connected to ${player.castAdapter.activeDevice?.name ?? 'Device'}',
                  ),
                  trailing: TextButton(
                    onPressed: () async {
                      await player.castAdapter.disconnect();
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: const Text('Disconnect'),
                  ),
                ),
              if (devices.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'No Chromecast devices found on local Wi-Fi. Make sure speaker/TV is on the same network.',
                  ),
                )
              else
                ...devices.map(
                  (CastDevice d) => ListTile(
                    leading: const Icon(Icons.speaker_rounded),
                    title: Text(d.name),
                    subtitle: Text('${d.host}:${d.port}'),
                    onTap: () async {
                      await player.castAdapter.connectAndCastSong(
                        device: d,
                        song: song,
                        position: player.position,
                      );
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
