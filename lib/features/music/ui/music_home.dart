// =============================================================================
// ZEB Music Module — MusicHome (Single Entry Widget for HomeScreen Tab 4)
// Hosts internal navigation (Home, Songs, Albums, Artists, Genres, Folders
// [linear + hierarchical], Playlists, Queues), Search, Quick Access, Mini Player.
// =============================================================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:zeb_player/data/services/music_replay_gain_service.dart';
import 'package:zeb_player/core/music_host.dart';
import 'package:zeb_player/core/theme/zeb_theme.dart';
import '../controller/music_library_controller.dart';
import '../controller/music_player_controller.dart';
import 'package:zeb_player/data/services/music_channel.dart';
import '../domain/models/music_models.dart';
import '../domain/services/music_strings.dart';
import '../domain/services/smart_playlist_evaluator.dart';
import 'widgets/mini_player.dart';
import 'widgets/music_scope.dart';
import 'widgets/playlist_picker_sheet.dart';
import 'widgets/song_list_tile.dart';
import 'screens/car_mode_screen.dart';
import 'screens/dj_deck_screen.dart';
import 'screens/equalizer_screen.dart';
import 'screens/hyper_core_screen.dart';
import 'screens/library_tools_screen.dart';
import 'screens/lyrics_tag_editor_screen.dart';
import 'screens/now_playing_screen.dart';
import 'screens/privacy_trust_screen.dart';
import 'screens/auto_playlist_screen.dart';
import 'screens/queues_screen.dart';

class MusicHome extends StatefulWidget {
  const MusicHome({super.key});

  @override
  State<MusicHome> createState() => _MusicHomeState();
}

class _MusicHomeState extends State<MusicHome> {
  late final MusicLibraryController _library;
  late final MusicPlayerController _player;
  bool _initialized = false;

  int _sectionIndex = 0;
  bool _folderTreeMode = false;
  String? _currentTreePath;
  bool _selectionMode = false;
  final Set<String> _selectedKeys = <String>{};
  bool _amoledOverride = false;
  bool _oneHandedMode = false;

  @override
  void initState() {
    super.initState();
    MusicHost.context = context;
    _library = MusicLibraryController();
    _player = MusicPlayerController(library: _library);
    MusicScope.register(_library, _player);
    unawaited(_boot());
  }

  Future<void> _boot() async {
    await MusicHost.loadChildLock();
    await _library.init();
    await _player.init();
    _player.addListener(_maybeShowVolumeGuide);
    if (mounted) setState(() => _initialized = true);
    unawaited(_autoReplayGain());
  }

  final MusicReplayGainService _rgAuto = MusicReplayGainService();

  /// Quietly measures loudness for songs that have none, a few per app start, so volume stays
  /// even between songs. Skipped while the phone is hot or the battery is nearly empty.
  Future<void> _autoReplayGain() async {
    await Future<void>.delayed(const Duration(seconds: 20));
    if (!mounted) return;
    final PowerSnapshot power = await MusicPower.refresh();
    if (power.isConstrained) return;
    final List<SongItem> todo = _library.allSongs
        .where((SongItem s) => s.replayGainTrackDb == null)
        .take(40)
        .toList();
    if (todo.isEmpty) return;
    final res = await _rgAuto.scanSongs(todo);
    if (!mounted) return;
    await _library.applyReplayGainResults(res);
  }

  void _maybeShowVolumeGuide() {
    if (!mounted || !_player.takeVolumeGuide()) return;
    final MusicStrings str = MusicStrings.of(context);
    ScaffoldMessenger.maybeOf(context)
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(str.t('volumeGuide')),
          duration: const Duration(seconds: 6),
        ),
      );
  }

  @override
  void dispose() {
    _rgAuto.cancel();
    _player.removeListener(_maybeShowVolumeGuide);
    MusicScope.unregister(_player);
    _player.dispose();
    _library.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MusicStrings str = MusicStrings.of(context);
    final ThemeData effectiveTheme = _amoledOverride
        ? ZebTheme.dark()
        : Theme.of(context);

    return Theme(
      data: effectiveTheme,
      child: Directionality(
        textDirection: str.isRtl ? TextDirection.rtl : TextDirection.ltr,
        child: MusicScope(
          library: _library,
          player: _player,
          child: ListenableBuilder(
            listenable: Listenable.merge(<Listenable>[
              _library,
              _player,
              MusicHost.childLockNotifier,
            ]),
            builder: (BuildContext context, _) {
              return Scaffold(
                appBar: AppBar(
                  title: _selectionMode
                      ? Text('${_selectedKeys.length} selected')
                      : Text(str.t('musicTab')),
                  actions: <Widget>[
                    if (_selectionMode) ...<Widget>[
                      if (!MusicHost.childLock)
                        IconButton(
                          tooltip: 'Batch Tag Edit',
                          icon: const Icon(Icons.edit_note_rounded),
                          onPressed: () {
                            final List<SongItem> picked = _selectedKeys
                                .map((String k) => _library.songMap[k])
                                .whereType<SongItem>()
                                .toList();
                            if (picked.isEmpty) return;
                            unawaited(
                              Navigator.push(
                                context,
                                MusicScope.route<void>(
                                  context,
                                  LyricsTagEditorScreen(songs: picked),
                                ),
                              ),
                            );
                          },
                        ),
                      IconButton(
                        tooltip: 'Clear selection',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => setState(() {
                          _selectionMode = false;
                          _selectedKeys.clear();
                        }),
                      ),
                    ] else ...<Widget>[
                      IconButton(
                        tooltip: str.t('scanLibrary'),
                        icon: _library.isScanning
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.refresh_rounded),
                        onPressed: _library.isScanning
                            ? _library.cancelScan
                            : _library.scanLibrary,
                      ),
                      IconButton(
                        tooltip: str.t('carMode'),
                        icon: const Icon(Icons.directions_car_rounded),
                        onPressed: () => Navigator.push(
                          context,
                          MusicScope.route<void>(
                            context,
                            const CarModeScreen(),
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        onSelected: (String act) {
                          if (act == 'eq') {
                            unawaited(
                              Navigator.push(
                                context,
                                MusicScope.route<void>(
                                  context,
                                  const EqualizerScreen(),
                                ),
                              ),
                            );
                          } else if (act == 'dj') {
                            unawaited(
                              Navigator.push(
                                context,
                                MusicScope.route<void>(
                                  context,
                                  const DjDeckScreen(),
                                ),
                              ),
                            );
                          } else if (act == 'hyper') {
                            unawaited(
                              Navigator.push(
                                context,
                                MusicScope.route<void>(
                                  context,
                                  const HyperCoreScreen(),
                                ),
                              ),
                            );
                          } else if (act == 'tools') {
                            unawaited(
                              Navigator.push(
                                context,
                                MusicScope.route<void>(
                                  context,
                                  const LibraryToolsScreen(),
                                ),
                              ),
                            );
                          } else if (act == 'privacy') {
                            unawaited(
                              Navigator.push(
                                context,
                                MusicScope.route<void>(
                                  context,
                                  const PrivacyTrustScreen(),
                                ),
                              ),
                            );
                          } else if (act == 'amoled') {
                            setState(() => _amoledOverride = !_amoledOverride);
                          } else if (act == 'childlock') {
                            unawaited(
                              MusicHost.setChildLock(!MusicHost.childLock),
                            );
                          } else if (act == 'onehand') {
                            setState(() => _oneHandedMode = !_oneHandedMode);
                          }
                        },
                        itemBuilder: (_) => <PopupMenuEntry<String>>[
                          PopupMenuItem<String>(
                            value: 'eq',
                            child: Text(str.t('equalizer')),
                          ),
                          const PopupMenuItem<String>(
                            value: 'dj',
                            child: Text('Dual-Deck DJ & Flow'),
                          ),
                          const PopupMenuItem<String>(
                            value: 'hyper',
                            child: Text('HyperCore Engine (C/C++)'),
                          ),
                          PopupMenuItem<String>(
                            value: 'tools',
                            child: Text(str.t('tools')),
                          ),
                          PopupMenuItem<String>(
                            value: 'privacy',
                            child: Text(str.t('privacyProof')),
                          ),
                          PopupMenuItem<String>(
                            value: 'childlock',
                            child: Text(
                              MusicHost.childLock
                                  ? 'Child Lock: ON (tap to unlock)'
                                  : 'Child Lock',
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'amoled',
                            child: Text(
                              _amoledOverride
                                  ? 'Standard Theme'
                                  : 'AMOLED Black Theme',
                            ),
                          ),
                          PopupMenuItem<String>(
                            value: 'onehand',
                            child: Text(
                              _oneHandedMode
                                  ? 'Disable One-Handed Spacer'
                                  : 'One-Handed Mode',
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                body: !_initialized
                    ? const Center(child: CircularProgressIndicator())
                    : Column(
                        children: <Widget>[
                          if (_oneHandedMode) const SizedBox(height: 110),
                          if (_library.isScanning &&
                              _library.scanProgress != null)
                            LinearProgressIndicator(
                              value: _library.scanProgress!.total > 0
                                  ? _library.scanProgress!.scanned /
                                        _library.scanProgress!.total
                                  : null,
                            ),
                          // Search & Section Switcher
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                            child: TextField(
                              decoration: InputDecoration(
                                hintText: str.t('searchHint'),
                                prefixIcon: const Icon(Icons.search_rounded),
                                isDense: true,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              onChanged: _library.setSearchQuery,
                            ),
                          ),
                          SizedBox(
                            height: 46,
                            child: ListView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              children: <Widget>[
                                _tabChip(0, str.t('home')),
                                _tabChip(1, str.t('songs')),
                                _tabChip(2, str.t('albums')),
                                _tabChip(3, str.t('artists')),
                                _tabChip(4, str.t('genres')),
                                _tabChip(5, str.t('folders')),
                                _tabChip(6, str.t('playlists')),
                              ],
                            ),
                          ),
                          Expanded(child: _buildActiveSection(context, str)),
                          MusicMiniPlayer(
                            onOpenNowPlaying: () => Navigator.push(
                              context,
                              MusicScope.route<void>(
                                context,
                                const NowPlayingScreen(),
                              ),
                            ),
                            onOpenQueues: () => Navigator.push(
                              context,
                              MusicScope.route<void>(
                                context,
                                const QueuesScreen(),
                              ),
                            ),
                          ),
                        ],
                      ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _tabChip(int idx, String label) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        selected: _sectionIndex == idx,
        label: Text(label),
        onSelected: (_) => setState(() => _sectionIndex = idx),
      ),
    );
  }

  Widget _buildActiveSection(BuildContext context, MusicStrings str) {
    switch (_sectionIndex) {
      case 0:
        return _buildQuickHome(context, str);
      case 1:
        return _buildSongsList(context, _library.visibleSongs, 'All Songs');
      case 2:
        return _buildAlbums(context);
      case 3:
        return _buildArtists(context);
      case 4:
        return _buildGenres(context);
      case 5:
        return _buildFolders(context, str);
      case 6:
        return _buildPlaylists(context);
      default:
        return _buildSongsList(context, _library.visibleSongs, 'All Songs');
    }
  }

  Widget _buildQuickHome(BuildContext context, MusicStrings str) {
    final List<SongItem> songs = _library.visibleSongs;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            FilledButton.icon(
              icon: const Icon(Icons.shuffle_rounded),
              label: Text(str.t('shuffleAll')),
              onPressed: songs.isEmpty
                  ? null
                  : () async {
                      await _player.playQueueFromSongs(
                        queueId: 'all_shuffled',
                        queueName: 'Shuffled Library',
                        songs: songs,
                      );
                      _player.toggleShuffle();
                    },
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.queue_music_rounded),
              label: Text(
                '${str.t('queues')} (${_player.queueManager.queues.length})',
              ),
              onPressed: () => Navigator.push(
                context,
                MusicScope.route<void>(context, const QueuesScreen()),
              ),
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.equalizer_rounded),
              label: Text(str.t('equalizer')),
              onPressed: () => Navigator.push(
                context,
                MusicScope.route<void>(context, const EqualizerScreen()),
              ),
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.tune_rounded),
              label: const Text('DJ Deck & Flow'),
              onPressed: () => Navigator.push(
                context,
                MusicScope.route<void>(context, const DjDeckScreen()),
              ),
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.bolt_rounded),
              label: const Text('HyperCore Engine'),
              onPressed: () => Navigator.push(
                context,
                MusicScope.route<void>(context, const HyperCoreScreen()),
              ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.verified_user_outlined),
              label: Text(str.t('privacyProof')),
              onPressed: () => Navigator.push(
                context,
                MusicScope.route<void>(context, const PrivacyTrustScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (songs.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: <Widget>[
                  const Icon(Icons.library_music_outlined, size: 42),
                  const SizedBox(height: 8),
                  const Text('No local music scanned yet.'),
                  const SizedBox(height: 10),
                  FilledButton(
                    onPressed: _library.scanLibrary,
                    child: Text(str.t('scanLibrary')),
                  ),
                ],
              ),
            ),
          )
        else ...<Widget>[
          Text(
            'Auto Playlists',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ..._library.smartRules.map((SmartRuleSet r) {
            final List<SongItem> list = _library.evaluateSmartRule(r);
            return ListTile(
              leading: const Icon(Icons.auto_awesome_rounded),
              title: Text(r.name),
              subtitle: Text('${list.length} songs'),
              onTap: () => Navigator.push(
                context,
                MusicScope.route<void>(
                  context,
                  AutoPlaylistScreen(queueId: r.id, title: r.name, songs: list),
                ),
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildSongsList(
    BuildContext context,
    List<SongItem> songs,
    String queueName,
  ) {
    if (songs.isEmpty) {
      return const Center(child: Text('No matching songs.'));
    }
    return ListView.builder(
      itemCount: songs.length,
      itemExtent: 68,
      itemBuilder: (BuildContext context, int i) {
        final SongItem song = songs[i];
        return SongListTile(
          song: song,
          cache: _player.artworkCache,
          isCurrent: _player.currentSong?.mediaKey == song.mediaKey,
          selectionMode: _selectionMode,
          isSelected: _selectedKeys.contains(song.mediaKey),
          onTap: () {
            if (_selectionMode) {
              setState(() {
                if (!_selectedKeys.add(song.mediaKey)) {
                  _selectedKeys.remove(song.mediaKey);
                }
              });
              return;
            }
            unawaited(
              _player.playQueueFromSongs(
                queueId: 'q_${queueName.hashCode}',
                queueName: queueName,
                songs: songs,
                startIndex: i,
              ),
            );
          },
          onLongPress: () => setState(() {
            _selectionMode = true;
            _selectedKeys.add(song.mediaKey);
          }),
          onPlayNext: () => _player.queueManager.enqueueNext(
            _player.activeQueue.id,
            <String>[song.mediaKey],
          ),
          onAddToQueue: () => _player.queueManager.enqueueEnd(
            _player.activeQueue.id,
            <String>[song.mediaKey],
          ),
          onPickPlaylists: () =>
              PlaylistPickerSheet.show(context, _library, song),
          onEditTags: () => Navigator.push(
            context,
            MusicScope.route<void>(
              context,
              LyricsTagEditorScreen(songs: <SongItem>[song]),
            ),
          ),
          onShowInfo: () => showDialog<void>(
            context: context,
            builder: (_) => AlertDialog(
              title: Text(song.title),
              content: Text(
                'Format: ${song.container.toUpperCase()} (${song.codec})\n'
                'Bitrate: ${song.bitrateKbps} kbps\n'
                'Sample Rate: ${song.sampleRateHz} Hz / ${song.bitDepth}-bit\n'
                'Path: ${song.path}',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
          onToggleHidden: () => _library.toggleHidden(song.mediaKey),
          onMoveToVault: () => _library.moveToVault(song),
          onDelete: () =>
              _library.deleteSongsWithSystemPrompt(<SongItem>[song]),
        );
      },
    );
  }

  Widget _buildAlbums(BuildContext context) {
    final List<AlbumGroup> albums = _library.albums;
    return ListView.builder(
      itemCount: albums.length,
      itemBuilder: (BuildContext context, int i) {
        final AlbumGroup a = albums[i];
        return ListTile(
          leading: SongArtworkThumb(
            song: a.songs.first,
            cache: _player.artworkCache,
            size: 48,
          ),
          title: Text(a.title, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text('${a.artist} · ${a.songs.length} tracks'),
          trailing: IconButton(
            tooltip: 'Pin home shortcut',
            icon: const Icon(Icons.add_to_home_screen_rounded),
            onPressed: () => MusicChannel.createPinnedShortcut(
              id: 'alb_${a.key.hashCode}',
              label: a.title,
              kind: 'album',
              ref: a.key,
            ),
          ),
          onTap: () => _player.playQueueFromSongs(
            queueId: 'album_${a.key.hashCode}',
            queueName: a.title,
            songs: a.songs,
            sourceKind: 'album',
            sourceRef: a.key,
          ),
        );
      },
    );
  }

  Widget _buildArtists(BuildContext context) {
    final List<ArtistGroup> artists = _library.artists;
    return ListView.builder(
      itemCount: artists.length,
      itemBuilder: (BuildContext context, int i) {
        final ArtistGroup a = artists[i];
        return ListTile(
          leading: const CircleAvatar(child: Icon(Icons.person_rounded)),
          title: Text(a.name),
          subtitle: Text('${a.songs.length} songs'),
          onTap: () => _player.playQueueFromSongs(
            queueId: 'artist_${a.name.hashCode}',
            queueName: a.name,
            songs: a.songs,
            sourceKind: 'artist',
            sourceRef: a.name,
          ),
        );
      },
    );
  }

  Widget _buildGenres(BuildContext context) {
    final List<GenreGroup> genres = _library.genres;
    return ListView.builder(
      itemCount: genres.length,
      itemBuilder: (BuildContext context, int i) {
        final GenreGroup g = genres[i];
        return ListTile(
          leading: const Icon(Icons.category_rounded),
          title: Text(g.name),
          subtitle: Text('${g.songs.length} songs'),
          onTap: () => _player.playQueueFromSongs(
            queueId: 'genre_${g.name.hashCode}',
            queueName: g.name,
            songs: g.songs,
          ),
        );
      },
    );
  }

  Widget _buildFolders(BuildContext context, MusicStrings str) {
    return Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            children: <Widget>[
              SegmentedButton<bool>(
                segments: <ButtonSegment<bool>>[
                  ButtonSegment<bool>(
                    value: false,
                    label: Text(str.t('linearFolders')),
                  ),
                  ButtonSegment<bool>(
                    value: true,
                    label: Text(str.t('treeFolders')),
                  ),
                ],
                selected: <bool>{_folderTreeMode},
                onSelectionChanged: (Set<bool> sel) => setState(() {
                  _folderTreeMode = sel.first;
                  _currentTreePath = null;
                }),
              ),
            ],
          ),
        ),
        Expanded(
          child: _folderTreeMode
              ? _buildHierarchicalFolderView(context)
              : ListView.builder(
                  itemCount: _library.linearFolders.length,
                  itemBuilder: (BuildContext context, int i) {
                    final FolderNode f = _library.linearFolders[i];
                    return ListTile(
                      leading: const Icon(Icons.folder_rounded),
                      title: Text(f.name),
                      subtitle: Text('${f.path} · ${f.songs.length} songs'),
                      onTap: () => _player.playQueueFromSongs(
                        queueId: 'dir_${f.path.hashCode}',
                        queueName: f.name,
                        songs: f.songs,
                        sourceKind: 'folder',
                        sourceRef: f.path,
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildHierarchicalFolderView(BuildContext context) {
    FolderNode node = _library.folderTree;
    if (_currentTreePath != null && _currentTreePath != '/') {
      final List<String> parts = _currentTreePath!
          .split('/')
          .where((String p) => p.isNotEmpty)
          .toList();
      for (final String seg in parts) {
        final FolderNode? match = node.children
            .where((FolderNode c) => c.name == seg)
            .cast<FolderNode?>()
            .firstOrNull;
        if (match != null) {
          node = match;
        }
      }
    }

    return ListView(
      children: <Widget>[
        if (node.path != '/')
          ListTile(
            leading: const Icon(Icons.arrow_upward_rounded),
            title: const Text('Up one level'),
            onTap: () {
              final int idx = node.path.lastIndexOf('/');
              setState(() {
                _currentTreePath = idx > 0 ? node.path.substring(0, idx) : '/';
              });
            },
          ),
        ...node.children.map(
          (FolderNode child) => ListTile(
            leading: const Icon(Icons.folder_open_rounded),
            title: Text(child.name),
            subtitle: Text('${child.totalSongCount} songs'),
            onTap: () => setState(() => _currentTreePath = child.path),
          ),
        ),
        ...node.songs.asMap().entries.map((MapEntry<int, SongItem> entry) {
          final SongItem s = entry.value;
          return ListTile(
            leading: const Icon(Icons.audiotrack_rounded),
            title: Text(s.title),
            subtitle: Text(s.artist),
            onTap: () => _player.playQueueFromSongs(
              queueId: 'tree_${node.path.hashCode}',
              queueName: node.name,
              songs: node.songs,
              startIndex: entry.key,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildPlaylists(BuildContext context) {
    return ListView(
      children: <Widget>[
        ListTile(
          leading: const Icon(Icons.add_circle_outline_rounded),
          title: const Text('Create new playlist'),
          onTap: () {
            final TextEditingController ctrl = TextEditingController();
            unawaited(
              showDialog<void>(
                context: context,
                builder: (_) => AlertDialog(
                  title: const Text('New Playlist'),
                  content: TextField(controller: ctrl),
                  actions: <Widget>[
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    FilledButton(
                      onPressed: () async {
                        if (ctrl.text.trim().isNotEmpty) {
                          await _library.createPlaylist(ctrl.text.trim());
                        }
                        if (context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Create'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        ..._library.playlists.map(
          (MusicPlaylist p) => ListTile(
            leading: const Icon(Icons.playlist_play_rounded),
            title: Text(p.name),
            subtitle: Text('${p.mediaKeys.length} songs'),
            trailing: IconButton(
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _library.deletePlaylist(p.id),
            ),
            onTap: () {
              final List<SongItem> items = p.mediaKeys
                  .map((String k) => _library.songMap[k])
                  .whereType<SongItem>()
                  .toList();
              unawaited(
                _player.playQueueFromSongs(
                  queueId: 'pl_${p.id}',
                  queueName: p.name,
                  songs: items,
                  sourceKind: 'playlist',
                  sourceRef: p.id,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
