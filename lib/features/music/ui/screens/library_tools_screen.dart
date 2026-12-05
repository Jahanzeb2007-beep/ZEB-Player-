// =============================================================================
// ZEB Music Module — Library Tools Screen
// Library Health Report, Duplicate Finder, Batch Auto-Organize Preview,
// Smart Playlist Rule Builder, Listening Stats (week/month/year/all-time +
// streaks + erase), and Full Backup & Restore (with SHA-256 preview).
// =============================================================================

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../../controller/music_library_controller.dart';
import '../../controller/music_player_controller.dart';
import 'package:zeb_player/data/services/music_backup_service.dart';
import 'package:zeb_player/data/services/music_channel.dart';
import 'package:zeb_player/data/services/music_persistence_store.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/cue_parser.dart';
import '../../domain/services/music_strings.dart';
import '../../domain/services/playlist_import.dart';
import '../../domain/services/smart_playlist_evaluator.dart';
import '../widgets/music_scope.dart';

class LibraryToolsScreen extends StatefulWidget {
  const LibraryToolsScreen({super.key});

  @override
  State<LibraryToolsScreen> createState() => _LibraryToolsScreenState();
}

class _LibraryToolsScreenState extends State<LibraryToolsScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  StatsPeriod _statsPeriod = StatsPeriod.pastWeek;
  String? _lastBackupPath;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MusicScope scope = MusicScope.of(context);
    final MusicLibraryController library = scope.library;
    final MusicPlayerController player = scope.player;
    final MusicStrings str = MusicStrings.of(context);

    return ListenableBuilder(
      listenable: Listenable.merge(<Listenable>[library, player]),
      builder: (BuildContext context, _) {
        final LibraryHealthReport health = library.computeHealthReport();
        return Scaffold(
          appBar: AppBar(
            title: Text(str.t('tools')),
            bottom: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: <Tab>[
                Tab(text: str.t('libraryHealth')),
                const Tab(text: 'Organize & Rules'),
                const Tab(text: 'Listening Stats'),
                Tab(text: str.t('backupRestore')),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabs,
            children: <Widget>[
              _buildHealthTab(context, library, health),
              _buildOrganizeTab(context, library),
              _buildStatsTab(context, library),
              _buildBackupTab(context, library, player),
            ],
          ),
        );
      },
    );
  }

  void _snack(BuildContext context, String msg) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _importPlaylistFile(
    BuildContext context,
    MusicLibraryController library,
  ) async {
    final ({String name, String text})? picked =
        await MusicChannel.pickTextFile();
    if (picked == null) return;
    if (!context.mounted) return;
    if (!PlaylistImporter.isPlaylistFileName(picked.name) &&
        !picked.text.trimLeft().toUpperCase().startsWith('#EXTM3U') &&
        !picked.text.trimLeft().toLowerCase().startsWith('[playlist]')) {
      _snack(context, 'That does not look like a PLS / M3U / M3U8 playlist.');
      return;
    }
    final PlaylistImportResult res = PlaylistImporter.parse(
      fileName: picked.name,
      text: picked.text,
      library: library.allSongs,
    );
    if (res.totalEntries == 0) {
      _snack(context, 'The playlist file is empty.');
      return;
    }
    if (res.matchedCount == 0) {
      _snack(
        context,
        'None of the ${res.totalEntries} entries were found in your library. Scan music first.',
      );
      return;
    }
    final TextEditingController nameCtrl = TextEditingController(
      text: res.name,
    );
    if (!context.mounted) {
      nameCtrl.dispose();
      return;
    }
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext dctx) => AlertDialog(
        title: const Text('Import playlist'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Playlist name'),
              ),
              const SizedBox(height: 12),
              Text(
                'Matched ${res.matchedCount} of ${res.totalEntries} entries in your library.',
              ),
              if (res.unmatched.isNotEmpty) ...<Widget>[
                const SizedBox(height: 8),
                Text(
                  'Not found (${res.unmatched.length}):',
                  style: Theme.of(dctx).textTheme.labelLarge,
                ),
                ...res.unmatched
                    .take(8)
                    .map(
                      (String u) => Text(
                        '• $u',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                if (res.unmatched.length > 8)
                  Text('…and ${res.unmatched.length - 8} more'),
              ],
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(dctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dctx, true),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    final String finalName = nameCtrl.text.trim().isEmpty
        ? res.name
        : nameCtrl.text.trim();
    nameCtrl.dispose();
    if (ok != true) return;
    await library.createPlaylist(finalName, initialKeys: res.mediaKeys);
    if (!context.mounted) return;
    _snack(context, 'Imported "$finalName" (${res.matchedCount} songs).');
  }

  Future<void> _exportPlaylistFile(
    BuildContext context,
    MusicLibraryController library,
    MusicPlaylist p,
    String format,
  ) async {
    final List<SongItem> items = p.mediaKeys
        .map((String k) => library.songMap[k])
        .whereType<SongItem>()
        .toList();
    if (items.isEmpty) {
      _snack(context, 'This playlist has no playable songs to export.');
      return;
    }
    if (format == 'preview') {
      final String m3u8 = PlaylistFileCodec.exportM3u8(p.name, items);
      await showDialog<void>(
        context: context,
        builder: (BuildContext dctx) => AlertDialog(
          title: Text('${p.name}.m3u8'),
          content: SingleChildScrollView(child: SelectableText(m3u8)),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(dctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
      return;
    }
    final bool isPls = format == 'pls';
    final String text = isPls
        ? PlaylistFileCodec.exportPls(items)
        : PlaylistFileCodec.exportM3u8(p.name, items);
    final String? saved = await MusicChannel.saveTextFile(
      fileName: PlaylistImporter.safeFileName(p.name, isPls ? 'pls' : 'm3u8'),
      text: text,
      mimeType: isPls ? 'audio/x-scpls' : 'audio/x-mpegurl',
    );
    if (!context.mounted) return;
    _snack(
      context,
      saved == null ? 'Save cancelled or failed.' : 'Saved $saved',
    );
  }

  Widget _buildHealthTab(
    BuildContext context,
    MusicLibraryController library,
    LibraryHealthReport health,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Card(
          child: Column(
            children: <Widget>[
              ListTile(
                title: const Text('Total Indexed Audio Files'),
                trailing: Text('${health.totalSongs}'),
              ),
              ListTile(
                title: const Text('Unplayable / 0-byte / Unsupported'),
                trailing: Text('${health.unplayableCount}'),
              ),
              ListTile(
                title: const Text('Missing Album Art'),
                trailing: Text('${health.missingArtCount}'),
              ),
              ListTile(
                title: const Text('Missing Artist / Album / Year'),
                trailing: Text('${health.missingTagsCount}'),
              ),
              ListTile(
                title: const Text('Possible Mojibake (Encoding Issues)'),
                trailing: Text('${health.mojibakeCount}'),
              ),
              ListTile(
                title: const Text('Duplicate Candidate Groups'),
                trailing: Text('${health.duplicates.length}'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Duplicate Finder (Never Auto-Deletes)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (health.duplicates.isEmpty)
          const Text('No duplicate audio candidates found.')
        else
          ...health.duplicates.map(
            (DuplicateGroup g) => Card(
              child: ExpansionTile(
                title: Text('${g.songs.length} matches · ${g.reason}'),
                children: g.songs
                    .map(
                      (SongItem s) => ListTile(
                        dense: true,
                        title: Text(s.title),
                        subtitle: Text(s.path.isNotEmpty ? s.path : s.uri),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: () =>
                              _confirmNamedDelete(context, library, s),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOrganizeTab(
    BuildContext context,
    MusicLibraryController library,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        Text(
          'Auto-Organize Dry-Run Preview (Artist / Album / Track)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.preview_rounded),
          label: const Text('Preview Folder Organization'),
          onPressed: () => _showAutoOrganizePreview(context, library),
        ),
        const Divider(height: 28),
        Text(
          'Smart Playlist Rule Builder',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.auto_awesome_rounded),
          label: const Text('New Smart Rule Playlist'),
          onPressed: () => _showSmartRuleBuilder(context, library),
        ),
        const SizedBox(height: 12),
        ...library.smartRules.map((SmartRuleSet rule) {
          final List<SongItem> matched = library.evaluateSmartRule(rule);
          return ListTile(
            title: Text(rule.name),
            subtitle: Text(
              '${rule.presetType} · ${matched.length} matching tracks',
            ),
          );
        }),
        const Divider(height: 28),
        Text(
          'Playlist Files (PLS / M3U / M3U8)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        FilledButton.tonalIcon(
          icon: const Icon(Icons.file_open_rounded),
          label: const Text('Import playlist (.pls / .m3u / .m3u8)'),
          onPressed: () => _importPlaylistFile(context, library),
        ),
        const SizedBox(height: 8),
        if (library.playlists.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No playlists to export yet.'),
          ),
        ...library.playlists.map(
          (MusicPlaylist p) => ListTile(
            title: Text(p.name),
            subtitle: Text('${p.mediaKeys.length} songs'),
            trailing: PopupMenuButton<String>(
              tooltip: 'Export',
              icon: const Icon(Icons.save_alt_rounded),
              onSelected: (String v) =>
                  _exportPlaylistFile(context, library, p, v),
              itemBuilder: (_) => const <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'm3u8',
                  child: Text('Save as M3U8 file'),
                ),
                PopupMenuItem<String>(
                  value: 'pls',
                  child: Text('Save as PLS file'),
                ),
                PopupMenuItem<String>(
                  value: 'preview',
                  child: Text('Preview M3U8 text'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsTab(BuildContext context, MusicLibraryController library) {
    final List<MapEntry<String, int>> topPlayed =
        SmartPlaylistEvaluator.rankMediaKeysByPeriod(
          logs: library.playLogs,
          period: _statsPeriod,
        );
    final List<MapEntry<String, int>> topSkipped =
        SmartPlaylistEvaluator.rankMediaKeysByPeriod(
          logs: library.playLogs,
          period: _statsPeriod,
          bySkips: true,
        );
    final int streakDays = SmartPlaylistEvaluator.calculateListeningStreakDays(
      library.playLogs,
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        SegmentedButton<StatsPeriod>(
          segments: const <ButtonSegment<StatsPeriod>>[
            ButtonSegment<StatsPeriod>(
              value: StatsPeriod.pastWeek,
              label: Text('7d'),
            ),
            ButtonSegment<StatsPeriod>(
              value: StatsPeriod.pastMonth,
              label: Text('30d'),
            ),
            ButtonSegment<StatsPeriod>(
              value: StatsPeriod.pastYear,
              label: Text('1y'),
            ),
            ButtonSegment<StatsPeriod>(
              value: StatsPeriod.allTime,
              label: Text('All'),
            ),
          ],
          selected: <StatsPeriod>{_statsPeriod},
          onSelectionChanged: (Set<StatsPeriod> s) =>
              setState(() => _statsPeriod = s.first),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const Icon(Icons.local_fire_department_rounded),
            title: const Text('Current Listening Streak'),
            subtitle: const Text(
              'Stored locally on this phone only (timestamps only)',
            ),
            trailing: Text(
              '$streakDays day(s)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text('Most Played', style: Theme.of(context).textTheme.titleMedium),
        if (topPlayed.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No plays recorded in this period.'),
          )
        else
          ...topPlayed.take(20).map((MapEntry<String, int> e) {
            final SongItem? s = library.songMap[e.key];
            return ListTile(
              dense: true,
              title: Text(s?.title ?? e.key),
              subtitle: Text(s?.artist ?? ''),
              trailing: Text('${e.value} plays'),
            );
          }),
        const SizedBox(height: 12),
        Text('Most Skipped', style: Theme.of(context).textTheme.titleMedium),
        ...topSkipped.take(10).map((MapEntry<String, int> e) {
          final SongItem? s = library.songMap[e.key];
          return ListTile(
            dense: true,
            title: Text(s?.title ?? e.key),
            trailing: Text('${e.value} skips'),
          );
        }),
        const Divider(height: 28),
        OutlinedButton.icon(
          icon: Icon(
            Icons.delete_forever_rounded,
            color: Theme.of(context).colorScheme.error,
          ),
          label: const Text('Erase all my listening data'),
          onPressed: () async {
            final bool? ok = await showDialog<bool>(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text('Erase all listening data?'),
                content: const Text(
                  'Clears play counts, skip counts, streaks, and play logs from this device. Audio files are untouched.',
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Erase'),
                  ),
                ],
              ),
            );
            if (ok == true) {
              await library.eraseListeningStats();
            }
          },
        ),
      ],
    );
  }

  Widget _buildBackupTab(
    BuildContext context,
    MusicLibraryController library,
    MusicPlayerController player,
  ) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: <Widget>[
        const Text(
          'Creates a verified ZIP backup of all 20 queues, playlists, smart rules, bookmarks, EQ profiles, tag history, and stats with SHA-256 checksum.',
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          icon: const Icon(Icons.backup_rounded),
          label: const Text('Create Backup ZIP Now'),
          onPressed: () async {
            final Map<String, DeviceEqProfile> eq =
                await MusicPersistenceStore.loadEqProfiles();
            final Map<String, dynamic> settings =
                await MusicPersistenceStore.loadSettings();
            final MusicBackupPayload payload =
                await MusicPersistenceStore.buildFullBackup(
                  queueManager: player.queueManager,
                  playlists: library.playlists,
                  bookmarks: library.bookmarks,
                  eqProfiles: eq,
                  playLogs: library.playLogs,
                  tagHistory: library.tagHistory,
                  settings: settings,
                  songs: library.allSongs,
                );
            final File file = await MusicBackupService.writeBackupToAppDir(
              payload,
            );
            if (mounted && context.mounted) {
              setState(() => _lastBackupPath = file.path);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Backup saved: ${file.path}')),
              );
            }
          },
        ),
        if (_lastBackupPath != null) ...<Widget>[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.verified_rounded),
            label: const Text('Verify & Preview Last Backup'),
            onPressed: () async {
              final Uint8List bytes = await File(
                _lastBackupPath!,
              ).readAsBytes();
              final ({
                BackupPreviewSummary preview,
                MusicBackupPayload? payload,
              })
              res = MusicBackupService.inspectBackupZipBytes(bytes);
              if (!context.mounted) return;
              unawaited(
                showDialog<void>(
                  context: context,
                  builder: (_) => AlertDialog(
                    title: const Text('Backup Preview & Checksum'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('Checksum valid: ${res.preview.checksumValid}'),
                        Text('Queues: ${res.preview.queueCount}'),
                        Text('Playlists: ${res.preview.playlistCount}'),
                        Text('Bookmarks: ${res.preview.bookmarkCount}'),
                        Text('EQ Profiles: ${res.preview.eqProfileCount}'),
                        Text('Play Logs: ${res.preview.playLogCount}'),
                        Text(
                          'SHA-256: ${res.preview.sha256Hex.substring(0, 16)}...',
                        ),
                      ],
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
            },
          ),
        ],
      ],
    );
  }

  Future<void> _confirmNamedDelete(
    BuildContext context,
    MusicLibraryController library,
    SongItem s,
  ) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete audio file?'),
        content: Text('Permanently delete "${s.fileName}" from storage?'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await library.deleteSongsWithSystemPrompt(<SongItem>[s]);
    }
  }

  void _showAutoOrganizePreview(
    BuildContext context,
    MusicLibraryController library,
  ) {
    final List<({SongItem song, String proposed})> moves = library.visibleSongs
        .where((SongItem s) => s.folderPath.isNotEmpty)
        .take(50)
        .map((SongItem s) {
          final String parent = s.folderPath.split('/').length > 1
              ? s.folderPath.substring(0, s.folderPath.lastIndexOf('/'))
              : s.folderPath;
          final String cleanArtist = s.artist.replaceAll(
            RegExp(r'[\\/:*?"<>|]'),
            '_',
          );
          final String cleanAlbum = s.album.replaceAll(
            RegExp(r'[\\/:*?"<>|]'),
            '_',
          );
          final String trackPrefix = s.trackNo > 0
              ? '${s.trackNo.toString().padLeft(2, '0')} - '
              : '';
          final String cleanTitle = s.title.replaceAll(
            RegExp(r'[\\/:*?"<>|]'),
            '_',
          );
          final String dest =
              '$parent/$cleanArtist/$cleanAlbum/$trackPrefix$cleanTitle.${s.extension}';
          return (song: s, proposed: dest);
        })
        .toList();

    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Auto-Organize Dry Run (Preview Only)'),
          content: SizedBox(
            width: double.maxFinite,
            height: 320,
            child: ListView.builder(
              itemCount: moves.length,
              itemBuilder: (_, int i) => ListTile(
                dense: true,
                title: Text(moves[i].song.fileName),
                subtitle: Text('→ ${moves[i].proposed}'),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(context);
                for (final ({SongItem song, String proposed}) m in moves) {
                  await MusicChannel.moveOrRenameFile(
                    sourcePath: m.song.path,
                    sourceUri: m.song.uri,
                    destPath: m.proposed,
                  );
                }
                await library.scanLibrary();
              },
              child: const Text('Execute Moves'),
            ),
          ],
        ),
      ),
    );
  }

  void _showSmartRuleBuilder(
    BuildContext context,
    MusicLibraryController library,
  ) {
    final TextEditingController nameCtrl = TextEditingController(
      text: 'High Rated Lossless',
    );
    SmartField field = SmartField.isLossless;
    SmartOp op = SmartOp.isTrue;
    final TextEditingController valCtrl = TextEditingController(text: '4');

    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => StatefulBuilder(
          builder: (BuildContext context, StateSetter setLocal) => AlertDialog(
            title: const Text('Smart Playlist Rule Builder'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Playlist Name'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<SmartField>(
                  value: field,
                  items: SmartField.values
                      .map(
                        (SmartField f) => DropdownMenuItem<SmartField>(
                          value: f,
                          child: Text(f.name),
                        ),
                      )
                      .toList(),
                  onChanged: (SmartField? f) {
                    if (f != null) setLocal(() => field = f);
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<SmartOp>(
                  value: op,
                  items: SmartOp.values
                      .map(
                        (SmartOp o) => DropdownMenuItem<SmartOp>(
                          value: o,
                          child: Text(o.name),
                        ),
                      )
                      .toList(),
                  onChanged: (SmartOp? o) {
                    if (o != null) setLocal(() => op = o);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: valCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Value (if needed)',
                  ),
                ),
              ],
            ),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () async {
                  final SmartRuleSet rule = SmartRuleSet(
                    id: 'smart_${DateTime.now().millisecondsSinceEpoch}',
                    name: nameCtrl.text.trim(),
                    conditions: <SmartRuleCondition>[
                      SmartRuleCondition(
                        field: field,
                        op: op,
                        value: valCtrl.text.trim(),
                      ),
                    ],
                  );
                  await library.saveSmartRule(rule);
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
