// =============================================================================
// ZEB Music Module — Library Controller
// Handles virtualized browsing, sorting, album merge strategy, folder linear/tree,
// multi-value Artist/Genre splitting, FTS-style search, playlists, Vault, Health.
// =============================================================================

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:zeb_player/core/music_host.dart';
import 'package:zeb_player/data/services/music_channel.dart';
import 'package:zeb_player/data/services/music_library_scanner.dart';
import 'package:zeb_player/data/services/music_persistence_store.dart';
import 'package:zeb_player/data/services/music_tag_service.dart';
import '../domain/models/music_models.dart';
import '../domain/services/cue_parser.dart';
import '../domain/services/multi_value_splitter.dart';
import '../domain/services/smart_playlist_evaluator.dart';
import '../../../core/stability/ignored_error.dart';

class MusicLibraryController extends ChangeNotifier {
  final MusicLibraryScanner _scanner = MusicLibraryScanner();

  List<SongItem> _songs = <SongItem>[];
  final Map<String, SongItem> _byKey = <String, SongItem>{};
  List<MusicPlaylist> _playlists = <MusicPlaylist>[];
  List<SmartRuleSet> _smartRules = <SmartRuleSet>[];
  List<SongBookmark> _bookmarks = <SongBookmark>[];
  List<TagHistoryEntry> _tagHistory = <TagHistoryEntry>[];
  List<CueSheetData> _cues = <CueSheetData>[];
  List<PlayLogEntry> _playLogs = <PlayLogEntry>[];

  AlbumMergeStrategy _albumMerge = AlbumMergeStrategy.albumAndArtist;
  MusicSortField _sortField = MusicSortField.title;
  bool _sortAscending = true;
  bool _showHidden = false;
  MultiValueSplitter _splitter = const MultiValueSplitter();

  bool _scanning = false;
  ScanProgress? _scanProgress;
  String _searchQuery = '';

  List<String> quickAccessIds = <String>[
    'songs',
    'albums',
    'artists',
    'folders',
    'playlists',
    'queues',
  ];

  bool get isScanning => _scanning;
  ScanProgress? get scanProgress => _scanProgress;
  AlbumMergeStrategy get albumMergeStrategy => _albumMerge;
  MusicSortField get sortField => _sortField;
  bool get sortAscending => _sortAscending;
  bool get showHidden => _showHidden;
  MultiValueSplitter get splitter => _splitter;
  String get searchQuery => _searchQuery;

  List<SongItem> get allSongs => _songs;
  Map<String, SongItem> get songMap => _byKey;
  List<MusicPlaylist> get playlists =>
      List<MusicPlaylist>.unmodifiable(_playlists);
  List<SmartRuleSet> get smartRules =>
      List<SmartRuleSet>.unmodifiable(_smartRules);
  List<SongBookmark> get bookmarks =>
      List<SongBookmark>.unmodifiable(_bookmarks);
  List<TagHistoryEntry> get tagHistory =>
      List<TagHistoryEntry>.unmodifiable(_tagHistory);
  List<CueSheetData> get cueSheets => List<CueSheetData>.unmodifiable(_cues);
  List<PlayLogEntry> get playLogs => List<PlayLogEntry>.unmodifiable(_playLogs);

  List<SongItem> get visibleSongs {
    Iterable<SongItem> base = _songs.where(
      (SongItem s) => (_showHidden || (!s.isHidden && !s.isInVault)),
    );
    if (_searchQuery.trim().isNotEmpty) {
      final String q = _searchQuery.trim().toLowerCase();
      base = base.where(
        (SongItem s) =>
            s.title.toLowerCase().contains(q) ||
            s.artist.toLowerCase().contains(q) ||
            s.album.toLowerCase().contains(q) ||
            s.genre.toLowerCase().contains(q) ||
            s.folderName.toLowerCase().contains(q) ||
            s.fileName.toLowerCase().contains(q) ||
            s.embeddedLyrics.toLowerCase().contains(q),
      );
    }
    final List<SongItem> list = base.toList();
    _sortSongsInPlace(list);
    return list;
  }

  Future<void> init() async {
    _songs = await MusicPersistenceStore.loadSongsCache();
    _rebuildIndex();
    _playlists = await MusicPersistenceStore.loadPlaylists();
    _smartRules = await MusicPersistenceStore.loadSmartRules();
    _bookmarks = await MusicPersistenceStore.loadBookmarks();
    _tagHistory = await MusicPersistenceStore.loadTagHistory();
    _playLogs = await MusicPersistenceStore.loadPlayLogs();

    final Map<String, dynamic> settings =
        await MusicPersistenceStore.loadSettings();
    final String? mergeName = settings['albumMerge'] as String?;
    if (mergeName != null) {
      _albumMerge = AlbumMergeStrategy.values.firstWhere(
        (AlbumMergeStrategy m) => m.name == mergeName,
        orElse: () => AlbumMergeStrategy.albumAndArtist,
      );
    }
    final List<dynamic>? seps = settings['separators'] as List<dynamic>?;
    final List<dynamic>? excs = settings['exceptions'] as List<dynamic>?;
    if (seps != null || excs != null) {
      _splitter = MultiValueSplitter(
        separators:
            seps?.map((dynamic e) => e.toString()).toList() ??
            MultiValueSplitter.defaultSeparators,
        exceptions:
            excs?.map((dynamic e) => e.toString()).toList() ??
            MultiValueSplitter.defaultExceptions,
      );
    }
    notifyListeners();
  }

  void _rebuildIndex() {
    _byKey.clear();
    for (final SongItem s in _songs) {
      _byKey[s.mediaKey] = s;
    }
  }

  Future<void> scanLibrary() async {
    if (_scanning) return;
    _scanning = true;
    _scanProgress = const ScanProgress(scanned: 0, total: 0);
    notifyListeners();

    try {
      final ({List<SongItem> songs, List<CueSheetData> cues}) res =
          await _scanner.scanDeviceLibrary(
            onProgress: (ScanProgress p) {
              _scanProgress = p;
              notifyListeners();
            },
          );

      // Merge preserved stats/ratings/favorites from prior cache
      final List<SongItem> merged = res.songs.map((SongItem fresh) {
        final SongItem? prev = _byKey[fresh.mediaKey];
        if (prev == null) return fresh;
        return fresh.copyWith(
          playCount: prev.playCount,
          skipCount: prev.skipCount,
          lastPlayedAtMs: prev.lastPlayedAtMs,
          rating: prev.rating,
          isFavorite: prev.isFavorite,
          isHidden: prev.isHidden,
          isInVault: prev.isInVault,
          replayGainTrackDb: prev.replayGainTrackDb,
          replayGainAlbumDb: prev.replayGainAlbumDb,
          replayGainPeak: prev.replayGainPeak,
          lastPositionMs: prev.lastPositionMs,
        );
      }).toList();

      _songs = merged;
      _cues = res.cues;
      _rebuildIndex();
      await MusicPersistenceStore.saveSongsCache(_songs);
      await _syncAutoSnapshot();
    } finally {
      _scanning = false;
      notifyListeners();
    }
  }

  void cancelScan() {
    _scanner.cancel();
  }

  void setSearchQuery(String q) {
    _searchQuery = q;
    notifyListeners();
  }

  void setSort(MusicSortField field, {bool? ascending}) {
    if (_sortField == field && ascending == null) {
      _sortAscending = !_sortAscending;
    } else {
      _sortField = field;
      _sortAscending = ascending ?? true;
    }
    notifyListeners();
  }

  Future<void> setAlbumMergeStrategy(AlbumMergeStrategy strategy) async {
    _albumMerge = strategy;
    final Map<String, dynamic> s = await MusicPersistenceStore.loadSettings();
    s['albumMerge'] = strategy.name;
    await MusicPersistenceStore.saveSettings(s);
    notifyListeners();
  }

  Future<void> updateSplitter(List<String> seps, List<String> excs) async {
    _splitter = MultiValueSplitter(separators: seps, exceptions: excs);
    final Map<String, dynamic> s = await MusicPersistenceStore.loadSettings();
    s['separators'] = seps;
    s['exceptions'] = excs;
    await MusicPersistenceStore.saveSettings(s);
    notifyListeners();
  }

  void setShowHidden(bool show) {
    _showHidden = show;
    notifyListeners();
  }

  List<AlbumGroup> get albums {
    final Map<String, List<SongItem>> buckets = <String, List<SongItem>>{};
    for (final SongItem s in visibleSongs) {
      final String key = switch (_albumMerge) {
        AlbumMergeStrategy.albumAndArtist =>
          '${s.album.toLowerCase()}||${(s.albumArtist.isNotEmpty ? s.albumArtist : s.artist).toLowerCase()}',
        AlbumMergeStrategy.albumTitleOnly => s.album.toLowerCase(),
        AlbumMergeStrategy.folder =>
          '${s.album.toLowerCase()}||${s.folderPath}',
      };
      buckets.putIfAbsent(key, () => <SongItem>[]).add(s);
    }

    final List<AlbumGroup> groups = buckets.entries.map((
      MapEntry<String, List<SongItem>> e,
    ) {
      final List<SongItem> tracks = List<SongItem>.from(e.value)
        ..sort((SongItem a, SongItem b) {
          final int d = a.discNo.compareTo(b.discNo);
          if (d != 0) return d;
          final int t = a.trackNo.compareTo(b.trackNo);
          return t != 0 ? t : a.title.compareTo(b.title);
        });
      final SongItem first = tracks.first;
      return AlbumGroup(
        key: e.key,
        title: first.album,
        artist: first.albumArtist.isNotEmpty ? first.albumArtist : first.artist,
        year: first.year,
        artworkPath: first.artworkPath,
        songs: tracks,
      );
    }).toList();

    groups.sort(
      (AlbumGroup a, AlbumGroup b) =>
          a.title.toLowerCase().compareTo(b.title.toLowerCase()),
    );
    return groups;
  }

  List<ArtistGroup> get artists {
    final Map<String, List<SongItem>> map = <String, List<SongItem>>{};
    for (final SongItem s in visibleSongs) {
      final List<String> splitNames = _splitter.split(s.artist);
      for (final String name
          in (splitNames.isEmpty ? <String>[s.artist] : splitNames)) {
        map.putIfAbsent(name, () => <SongItem>[]).add(s);
      }
    }
    final List<ArtistGroup> list =
        map.entries
            .map(
              (MapEntry<String, List<SongItem>> e) =>
                  ArtistGroup(name: e.key, songs: e.value),
            )
            .toList()
          ..sort(
            (ArtistGroup a, ArtistGroup b) =>
                a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    return list;
  }

  List<GenreGroup> get genres {
    final Map<String, List<SongItem>> map = <String, List<SongItem>>{};
    for (final SongItem s in visibleSongs) {
      final List<String> splitGenres = _splitter.split(s.genre);
      for (final String g
          in (splitGenres.isEmpty ? <String>[s.genre] : splitGenres)) {
        map.putIfAbsent(g, () => <SongItem>[]).add(s);
      }
    }
    final List<GenreGroup> list =
        map.entries
            .map(
              (MapEntry<String, List<SongItem>> e) =>
                  GenreGroup(name: e.key, songs: e.value),
            )
            .toList()
          ..sort(
            (GenreGroup a, GenreGroup b) =>
                a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
    return list;
  }

  Map<int, List<SongItem>> get byYear {
    final Map<int, List<SongItem>> map = <int, List<SongItem>>{};
    for (final SongItem s in visibleSongs) {
      map.putIfAbsent(s.year, () => <SongItem>[]).add(s);
    }
    return map;
  }

  /// Linear folders list (flat).
  List<FolderNode> get linearFolders {
    final Map<String, List<SongItem>> map = <String, List<SongItem>>{};
    for (final SongItem s in visibleSongs) {
      final String fp = s.folderPath.isEmpty ? '/' : s.folderPath;
      map.putIfAbsent(fp, () => <SongItem>[]).add(s);
    }
    return map.entries.map((MapEntry<String, List<SongItem>> e) {
      final String name = e.key.split('/').last.isEmpty
          ? 'Root'
          : e.key.split('/').last;
      return FolderNode(path: e.key, name: name, songs: e.value);
    }).toList()..sort((FolderNode a, FolderNode b) => a.path.compareTo(b.path));
  }

  /// Hierarchical folder tree.
  FolderNode get folderTree {
    final Map<String, _MutableFolderNode> nodes =
        <String, _MutableFolderNode>{};
    _MutableFolderNode ensure(String path) {
      return nodes.putIfAbsent(path, () {
        final String name = path == '/' || path.isEmpty
            ? 'Storage'
            : path.split('/').last;
        return _MutableFolderNode(path: path, name: name);
      });
    }

    final _MutableFolderNode root = ensure('/');
    for (final SongItem s in visibleSongs) {
      final String fp = s.folderPath.isEmpty ? '/' : s.folderPath;
      final List<String> segs = fp
          .split('/')
          .where((String p) => p.isNotEmpty)
          .toList();
      _MutableFolderNode curr = root;
      String acc = '';
      for (final String seg in segs) {
        acc = '$acc/$seg';
        final _MutableFolderNode next = ensure(acc);
        if (!curr.children.contains(next)) {
          curr.children.add(next);
        }
        curr = next;
      }
      curr.songs.add(s);
    }

    FolderNode freeze(_MutableFolderNode m) {
      final List<FolderNode> kids = m.children.map(freeze).toList()
        ..sort((FolderNode a, FolderNode b) => a.name.compareTo(b.name));
      return FolderNode(
        path: m.path,
        name: m.name,
        children: kids,
        songs: m.songs,
      );
    }

    return freeze(root);
  }

  // --- Playlists & Smart Playlists ---
  Future<MusicPlaylist> createPlaylist(
    String name, {
    List<String> initialKeys = const <String>[],
  }) async {
    final MusicPlaylist pl = MusicPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      mediaKeys: List<String>.from(initialKeys),
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    );
    _playlists.add(pl);
    await MusicPersistenceStore.savePlaylists(_playlists);
    notifyListeners();
    return pl;
  }

  Future<void> renamePlaylist(String id, String newName) async {
    final int idx = _playlists.indexWhere((MusicPlaylist p) => p.id == id);
    if (idx < 0 || newName.trim().isEmpty) return;
    final MusicPlaylist old = _playlists[idx];
    _playlists[idx] = MusicPlaylist(
      id: old.id,
      name: newName.trim(),
      mediaKeys: old.mediaKeys,
      createdAtMs: old.createdAtMs,
    );
    await MusicPersistenceStore.savePlaylists(_playlists);
    notifyListeners();
  }

  Future<void> deletePlaylist(String id) async {
    _playlists.removeWhere((MusicPlaylist p) => p.id == id);
    await MusicPersistenceStore.savePlaylists(_playlists);
    notifyListeners();
  }

  /// Set membership of [mediaKey] across multiple playlists in one call.
  Future<void> setSongPlaylists(
    String mediaKey,
    Set<String> selectedPlaylistIds,
  ) async {
    for (int i = 0; i < _playlists.length; i++) {
      final MusicPlaylist p = _playlists[i];
      final bool shouldContain = selectedPlaylistIds.contains(p.id);
      final List<String> keys = List<String>.from(p.mediaKeys);
      final bool currentlyContains = keys.contains(mediaKey);
      if (shouldContain && !currentlyContains) {
        keys.add(mediaKey);
      } else if (!shouldContain && currentlyContains) {
        keys.removeWhere((String k) => k == mediaKey);
      }
      _playlists[i] = MusicPlaylist(
        id: p.id,
        name: p.name,
        mediaKeys: keys,
        createdAtMs: p.createdAtMs,
      );
    }
    await MusicPersistenceStore.savePlaylists(_playlists);
    notifyListeners();
  }

  Future<void> saveSmartRule(SmartRuleSet rule) async {
    final int idx = _smartRules.indexWhere((SmartRuleSet r) => r.id == rule.id);
    if (idx >= 0) {
      _smartRules[idx] = rule;
    } else {
      _smartRules.add(rule);
    }
    await MusicPersistenceStore.saveSmartRules(_smartRules);
    notifyListeners();
  }

  List<SongItem> evaluateSmartRule(SmartRuleSet rule) =>
      SmartPlaylistEvaluator.evaluate(rule, _songs);

  // --- Stats, Ratings, Favorites, Bookmarks ---
  Future<void> toggleFavorite(String mediaKey) async {
    final SongItem? s = _byKey[mediaKey];
    if (s == null) return;
    _replaceSong(s.copyWith(isFavorite: !s.isFavorite));
    await MusicPersistenceStore.saveSongsCache(_songs);
    notifyListeners();
  }

  Future<void> setRating(String mediaKey, double rating) async {
    final SongItem? s = _byKey[mediaKey];
    if (s == null) return;
    _replaceSong(s.copyWith(rating: rating.clamp(0.0, 5.0)));
    await MusicPersistenceStore.saveSongsCache(_songs);
    notifyListeners();
  }

  Future<void> recordPlayEvent({
    required String mediaKey,
    required int listenedMs,
    required bool completed,
    required bool skipped,
    required int lastPositionMs,
  }) async {
    final SongItem? s = _byKey[mediaKey];
    if (s != null) {
      _replaceSong(
        s.copyWith(
          playCount: skipped ? s.playCount : s.playCount + 1,
          skipCount: skipped ? s.skipCount + 1 : s.skipCount,
          lastPlayedAtMs: DateTime.now().millisecondsSinceEpoch,
          lastPositionMs: lastPositionMs,
        ),
      );
      _scheduleHistorySave();
    }
    _playLogs.add(
      PlayLogEntry(
        mediaKey: mediaKey,
        playedAtMs: DateTime.now().millisecondsSinceEpoch,
        listenedMs: listenedMs,
        completed: completed,
        skipped: skipped,
      ),
    );
    _scheduleHistorySave();
    notifyListeners();
  }

  // The whole song list and the whole play history were written to disk (and turned into text)
  // every time a song changed, right before the next song started. Now the write waits until
  // the changes stop for a moment, and happens once.
  Timer? _historySaveTimer;

  void _scheduleHistorySave() {
    _historySaveTimer?.cancel();
    _historySaveTimer = Timer(const Duration(seconds: 3), _flushHistorySave);
  }

  void _flushHistorySave() {
    _historySaveTimer = null;
    unawaited(MusicPersistenceStore.saveSongsCache(_songs));
    unawaited(MusicPersistenceStore.savePlayLogs(_playLogs));
  }

  @override
  void dispose() {
    if (_historySaveTimer?.isActive ?? false) {
      _historySaveTimer!.cancel();
      _flushHistorySave();
    }
    super.dispose();
  }

  Future<void> addBookmark(
    String mediaKey,
    int positionMs,
    String label,
  ) async {
    _bookmarks.insert(
      0,
      SongBookmark(
        id: 'bm_${DateTime.now().millisecondsSinceEpoch}',
        mediaKey: mediaKey,
        positionMs: positionMs,
        label: label.trim().isEmpty ? 'Bookmark' : label.trim(),
        createdAtMs: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    await MusicPersistenceStore.saveBookmarks(_bookmarks);
    notifyListeners();
  }

  Future<void> deleteBookmark(String id) async {
    _bookmarks.removeWhere((SongBookmark b) => b.id == id);
    await MusicPersistenceStore.saveBookmarks(_bookmarks);
    notifyListeners();
  }

  // --- Tag Editing, Undo, Move/Rename/Delete, Vault ---
  Future<({bool ok, String message})> applyTagEdit(
    SongItem song,
    TagSnapshot next,
  ) async {
    final ({bool ok, String message, TagHistoryEntry? historyEntry}) res =
        await MusicTagService.writeTagsSafely(song: song, nextTags: next);
    if (res.ok) {
      _replaceSong(
        song.copyWith(
          title: next.title,
          artist: next.artist,
          album: next.album,
          albumArtist: next.albumArtist,
          genre: next.genre,
          composer: next.composer,
          comment: next.comment,
          trackNo: next.trackNo,
          discNo: next.discNo,
          year: next.year,
          embeddedLyrics: next.lyrics,
          mojibakeHint: '',
        ),
      );
      await MusicPersistenceStore.saveSongsCache(_songs);
      if (res.historyEntry != null) {
        _tagHistory.insert(0, res.historyEntry!);
        await MusicPersistenceStore.saveTagHistory(_tagHistory);
      }
      notifyListeners();
    }
    return (ok: res.ok, message: res.message);
  }

  Future<({bool ok, String message})> undoTagEdit(TagHistoryEntry entry) async {
    final SongItem? s = _byKey[entry.mediaKey];
    if (s == null) {
      return (ok: false, message: 'Song no longer in library.');
    }
    final ({bool ok, String message, TagHistoryEntry? historyEntry}) res =
        await MusicTagService.writeTagsSafely(song: s, nextTags: entry.before);
    if (res.ok) {
      _replaceSong(
        s.copyWith(
          title: entry.before.title,
          artist: entry.before.artist,
          album: entry.before.album,
          albumArtist: entry.before.albumArtist,
          genre: entry.before.genre,
          composer: entry.before.composer,
          comment: entry.before.comment,
          trackNo: entry.before.trackNo,
          discNo: entry.before.discNo,
          year: entry.before.year,
          embeddedLyrics: entry.before.lyrics,
        ),
      );
      final int idx = _tagHistory.indexWhere(
        (TagHistoryEntry h) => h.id == entry.id,
      );
      if (idx >= 0) {
        _tagHistory[idx] = TagHistoryEntry(
          id: entry.id,
          mediaKey: entry.mediaKey,
          filePath: entry.filePath,
          before: entry.before,
          after: entry.after,
          editedAtMs: entry.editedAtMs,
          reverted: true,
        );
      }
      await MusicPersistenceStore.saveSongsCache(_songs);
      await MusicPersistenceStore.saveTagHistory(_tagHistory);
      notifyListeners();
    }
    return (ok: res.ok, message: res.message);
  }

  Future<bool> deleteSongsWithSystemPrompt(List<SongItem> targets) async {
    final List<String> uris = targets
        .map((SongItem s) => s.uri)
        .where((String u) => u.isNotEmpty)
        .toList();
    final bool ok = await MusicChannel.requestDeletePermission(uris);
    if (!ok) return false;

    for (final SongItem s in targets) {
      if (s.path.isNotEmpty) {
        final File f = File(s.path);
        if (await f.exists()) {
          try {
            await f.delete();
          } on Object catch (caught) {
            ignoredError(
              'music_library_controller.deleteSongsWithSystemPrompt',
              caught,
            );
          }
        }
      }
      _songs.removeWhere((SongItem item) => item.mediaKey == s.mediaKey);
    }
    _rebuildIndex();
    await MusicPersistenceStore.saveSongsCache(_songs);
    notifyListeners();
    return true;
  }

  Future<void> toggleHidden(String mediaKey) async {
    final SongItem? s = _byKey[mediaKey];
    if (s == null) return;
    _replaceSong(s.copyWith(isHidden: !s.isHidden));
    await MusicPersistenceStore.saveSongsCache(_songs);
    notifyListeners();
  }

  Future<bool> moveToVault(SongItem song) async {
    final bool ok = await MusicHost.moveToVault(
      uri: song.uri.isNotEmpty ? song.uri : song.path,
      name: song.fileName,
    );
    if (ok) {
      _replaceSong(song.copyWith(isInVault: true, isHidden: true));
      await MusicPersistenceStore.saveSongsCache(_songs);
      notifyListeners();
    }
    return ok;
  }

  Future<void> applyReplayGainResults(
    Map<String, ({double gainDb, double peak})> results,
  ) async {
    results.forEach((String key, ({double gainDb, double peak}) val) {
      final SongItem? s = _byKey[key];
      if (s != null) {
        _replaceSong(
          s.copyWith(replayGainTrackDb: val.gainDb, replayGainPeak: val.peak),
        );
      }
    });
    await MusicPersistenceStore.saveSongsCache(_songs);
    notifyListeners();
  }

  Future<void> eraseListeningStats() async {
    _playLogs.clear();
    _songs = _songs
        .map(
          (SongItem s) =>
              s.copyWith(playCount: 0, skipCount: 0, lastPlayedAtMs: 0),
        )
        .toList();
    _rebuildIndex();
    await MusicPersistenceStore.eraseAllListeningData();
    await MusicPersistenceStore.saveSongsCache(_songs);
    notifyListeners();
  }

  LibraryHealthReport computeHealthReport() =>
      MusicLibraryScanner.analyzeHealth(_songs);

  void _replaceSong(SongItem updated) {
    final int idx = _songs.indexWhere(
      (SongItem s) => s.mediaKey == updated.mediaKey,
    );
    if (idx >= 0) {
      _songs[idx] = updated;
      _byKey[updated.mediaKey] = updated;
    }
  }

  void _sortSongsInPlace(List<SongItem> list) {
    list.sort((SongItem a, SongItem b) {
      int cmp;
      switch (_sortField) {
        case MusicSortField.title:
          cmp = a.title.toLowerCase().compareTo(b.title.toLowerCase());
          break;
        case MusicSortField.artist:
          cmp = a.artist.toLowerCase().compareTo(b.artist.toLowerCase());
          break;
        case MusicSortField.album:
          cmp = a.album.toLowerCase().compareTo(b.album.toLowerCase());
          break;
        case MusicSortField.year:
          cmp = a.year.compareTo(b.year);
          break;
        case MusicSortField.dateAdded:
          cmp = a.addedAtMs.compareTo(b.addedAtMs);
          break;
        case MusicSortField.duration:
          cmp = a.durationMs.compareTo(b.durationMs);
          break;
        case MusicSortField.playCount:
          cmp = a.playCount.compareTo(b.playCount);
          break;
        case MusicSortField.trackNumber:
          cmp = a.discNo.compareTo(b.discNo);
          if (cmp == 0) cmp = a.trackNo.compareTo(b.trackNo);
          break;
      }
      return _sortAscending ? cmp : -cmp;
    });
  }

  Future<void> _syncAutoSnapshot() async {
    final Map<String, dynamic> snapshot = <String, dynamic>{
      'songs': _songs
          .take(500)
          .map(
            (SongItem s) => <String, dynamic>{
              'mediaKey': s.mediaKey,
              'title': s.title,
              'artist': s.artist,
              'album': s.album,
              'uri': s.uri,
              'path': s.path,
              'durationMs': s.durationMs,
            },
          )
          .toList(),
      'playlists': _playlists
          .map(
            (MusicPlaylist p) => <String, dynamic>{
              'id': p.id,
              'name': p.name,
              'mediaKeys': p.mediaKeys,
            },
          )
          .toList(),
    };
    await MusicChannel.syncAutoLibrarySnapshot(jsonEncode(snapshot));
  }
}

class _MutableFolderNode {
  final String path;
  final String name;
  final List<_MutableFolderNode> children = <_MutableFolderNode>[];
  final List<SongItem> songs = <SongItem>[];

  _MutableFolderNode({required this.path, required this.name});
}
