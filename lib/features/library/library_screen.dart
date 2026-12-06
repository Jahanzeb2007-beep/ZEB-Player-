import '../../core/stability/isolate_work.dart';
import '../onboarding/storage_choices.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/l10n/ui_strings.dart';
import '../../data/app_databases.dart';
import '../../data/db/library_database.dart' show ScannedFile;
import '../../data/services/library_scanner.dart';
import '../../data/services/vault_media_service.dart';
import '../../engines/player_engine.dart';
import '../security/vault_access.dart';
import '../player/player_screen.dart';
import 'folder_card.dart';
import '../../core/theme/zeb_motion.dart';
import 'video_thumb.dart';
import 'share_video.dart';
import 'video_library_hub.dart';
import 'stats_screen.dart';
import '../player/player_text.dart';
import '../../core/stability/ignored_error.dart';
import '../share/share_screen.dart';
import '../share/share_text.dart';

/// Library: folders first (like a file-manager style player), then the videos of a folder
/// with a wide picture, the name, the length and the size. Typing in the search box
/// searches every folder at once.
///
/// Storage access is asked by Android only when it has not been granted yet. Once granted
/// it stays granted; the list is kept alive while the user switches tabs, so nothing is
/// asked or reloaded again.
class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});
  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  List<Video>? videos;
  bool failed = false;
  String query = '';
  String _shown = '';
  bool _loading = false, _again = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_start());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // A newly downloaded movie appears when the user comes back to the app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<File> _cacheFile() async => File(
    '${(await getApplicationSupportDirectory()).path}/zeb_library_cache.json',
  );

  /// Last saved list first (instant), then Android's own index in the background.
  Future<void> _start() async {
    try {
      final saved =
          await decodeJsonOffThread(await (await _cacheFile()).readAsString())
              as List;
      await _show([for (final r in saved) Map<String, Object?>.from(r as Map)]);
    } on Object catch (caught) {
      ignoredError('library_screen._start', caught);
    }
    await _refresh();
  }

  Future<void> _show(List<Map<String, Object?>> rows) async {
    // Videos on an SD card the user said NO to are left out of the library.
    final excluded = await ExternalStorageChoices.excludedRoots();
    final list = [
      for (final row in rows)
        if (excluded.isEmpty ||
            !isInExcludedRoot('${row['path'] ?? ''}', excluded))
          Video(row),
    ];
    if (mounted)
      setState(() {
        videos = list;
        failed = false;
      });
  }

  /// Keeps the library index (the LibraryDatabase) up to date from the same MediaStore list.
  /// Only new or changed files are processed. Runs in the background and never blocks or
  /// breaks the folder list, so any error here is ignored.
  Future<void> _indexLibrary(List<Map<String, Object?>> rows) async {
    try {
      final files = <ScannedFile>[];
      for (final row in rows) {
        final v = Video(row);
        final path = v.path.isNotEmpty ? v.path : v.uri;
        final cut = path.lastIndexOf('/');
        files.add(
          ScannedFile(
            uri: v.uri,
            fileName: v.name.isNotEmpty
                ? v.name
                : (cut >= 0 ? path.substring(cut + 1) : path),
            folderPath: v.path.isNotEmpty && cut > 0
                ? path.substring(0, cut)
                : v.bucket,
            size: v.size,
            modifiedAt: v.modifiedAt,
            durationMs: v.durationMs,
          ),
        );
      }
      await LibraryScanner(AppDatabases.instance.library).scan(files);
    } on Object catch (caught) {
      ignoredError('library_screen._indexLibrary', caught);
    }
  }

  Future<void> _refresh() async {
    if (_loading) {
      _again = true;
      return;
    }
    _loading = true;
    try {
      final result = await const MethodChannel(
        'zeb/media',
      ).invokeListMethod<Map<dynamic, dynamic>>('videos');
      final rows = [
        for (final r in result ?? <Map<dynamic, dynamic>>[])
          Map<String, Object?>.from(r),
      ];
      final text = jsonEncode(rows);
      final changed = text != _shown;
      _shown = text;
      await _show(rows);
      if (changed) {
        try {
          await (await _cacheFile()).writeAsString(text);
        } on Object catch (caught) {
          ignoredError('library_screen._refresh', caught);
        }
        unawaited(_indexLibrary(rows));
      }
    } on Object catch (_) {
      _shown = '';
      if (mounted)
        setState(() {
          videos = null;
          failed = true;
        });
    } finally {
      _loading = false;
    }
    if (_again && mounted) {
      _again = false;
      await _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = UiStrings.of(context);
    if (failed)
      return Center(
        child: FilledButton(onPressed: _refresh, child: Text(t.allowAccess)),
      );
    final all = videos;
    if (all == null) return const Center(child: CircularProgressIndicator());
    final q = query.trim().toLowerCase();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.search),
                    hintText: t.search,
                    isDense: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
              IconButton(
                tooltip: PlayerText.of(context, 'collections'),
                icon: const Icon(Icons.video_collection_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const VideoLibraryHubScreen(),
                  ),
                ),
              ),
              IconButton(
                tooltip: PlayerText.of(context, 'statsTip'),
                icon: const Icon(Icons.bar_chart_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StatsScreen()),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _refresh,
            child: all.isEmpty
                ? ListView(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(48),
                        child: Center(child: Text(t.noVideos)),
                      ),
                    ],
                  )
                : q.isEmpty
                ? _FolderList(videos: all, onChanged: _refresh)
                : VideoList(
                    videos: [
                      for (final v in all)
                        if (v.name.toLowerCase().contains(q)) v,
                    ],
                    onChanged: _refresh,
                  ),
          ),
        ),
      ],
    );
  }
}

class _FolderList extends StatefulWidget {
  const _FolderList({required this.videos, this.onChanged});
  final List<Video> videos;
  final Future<void> Function()? onChanged;

  @override
  State<_FolderList> createState() => _FolderListState();
}

class _FolderListState extends State<_FolderList> {
  static const String _orderKey = 'lib_folder_order';
  List<String> _saved = <String>[];
  bool _arranging = false;
  List<String> _draft = <String>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadOrder());
  }

  Future<void> _loadOrder() async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      final List<String> v = p.getStringList(_orderKey) ?? <String>[];
      if (mounted) setState(() => _saved = v);
    } on Object catch (caught) {
      ignoredError('library_screen._loadOrder', caught);
    }
  }

  Future<void> _saveOrder(List<String> v) async {
    try {
      final SharedPreferences p = await SharedPreferences.getInstance();
      if (v.isEmpty) {
        await p.remove(_orderKey);
      } else {
        await p.setStringList(_orderKey, v);
      }
    } on Object catch (caught) {
      ignoredError('library_screen._saveOrder', caught);
    }
  }

  static String _tr(BuildContext c, String en, String ur, String hi) {
    final String code = Localizations.localeOf(c).languageCode;
    return code == 'ur' ? ur : (code == 'hi' ? hi : en);
  }

  /// Folders in the order the person chose; new folders come after, newest first.
  List<String> _orderedKeys(Map<String, List<Video>> folders) {
    final List<String> keys = folders.keys.toList();
    if (_saved.isEmpty) return keys;
    return <String>[
      for (final String k in _saved)
        if (folders.containsKey(k)) k,
      for (final String k in keys)
        if (!_saved.contains(k)) k,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final t = UiStrings.of(context);
    // By default folders keep the order of their newest video (the list arrives newest first).
    final folders = <String, List<Video>>{};
    for (final v in widget.videos) {
      folders.putIfAbsent(v.folderKey, () => <Video>[]).add(v);
    }
    final keys = _orderedKeys(folders);
    String nameOf(String k) {
      final raw = folders[k]!.first.folderName;
      return raw.isEmpty ? t.storage : raw;
    }

    final Widget bar = Padding(
      padding: const EdgeInsets.fromLTRB(14, 2, 8, 0),
      child: Row(
        children: [
          if (_arranging)
            Expanded(
              child: Text(
                _tr(
                  context,
                  'Hold and drag a folder to move it',
                  'فولڈر کو دبا کر کھینچیں اور جگہ بدلیں',
                  'फ़ोल्डर को दबाकर खींचें और जगह बदलें',
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            )
          else
            const Spacer(),
          if (_arranging)
            TextButton(
              onPressed: () {
                setState(() {
                  _saved = <String>[];
                  _draft = folders.keys.toList();
                });
              },
              child: Text(_tr(context, 'Reset', 'ری سیٹ', 'रीसेट')),
            ),
          TextButton.icon(
            icon: Icon(_arranging ? Icons.check : Icons.swap_vert, size: 18),
            label: Text(
              _arranging
                  ? _tr(context, 'Done', 'مکمل', 'पूरा')
                  : _tr(context, 'Arrange folders', 'فولڈر ترتیب دیں', 'फ़ोल्डर सजाएँ'),
            ),
            onPressed: () {
              if (_arranging) {
                unawaited(_saveOrder(_saved));
                setState(() => _arranging = false);
              } else {
                setState(() {
                  _draft = List<String>.of(keys);
                  _arranging = true;
                });
              }
            },
          ),
        ],
      ),
    );

    if (_arranging) {
      // Keep the draft in step with the folders that exist now.
      final List<String> draft = <String>[
        for (final String k in _draft)
          if (folders.containsKey(k)) k,
        for (final String k in keys)
          if (!_draft.contains(k)) k,
      ];
      return Column(
        children: [
          bar,
          Expanded(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
              itemCount: draft.length,
              onReorder: (int from, int to) {
                setState(() {
                  final List<String> l = List<String>.of(draft);
                  if (to > from) to -= 1;
                  final String moved = l.removeAt(from);
                  l.insert(to, moved);
                  _draft = l;
                  _saved = l;
                });
              },
              itemBuilder: (context, i) {
                final String k = draft[i];
                return ListTile(
                  key: ValueKey<String>(k),
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(nameOf(k), maxLines: 1, overflow: TextOverflow.ellipsis),
                  subtitle: Text(t.videosCount(folders[k]!.length)),
                  trailing: ReorderableDragStartListener(
                    index: i,
                    child: const Icon(Icons.drag_handle),
                  ),
                );
              },
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        bar,
        Expanded(
          child: GridView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 210,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 0.9,
            ),
            itemCount: keys.length,
            itemBuilder: (context, i) {
              final list = folders[keys[i]]!;
              final name = nameOf(keys[i]);
              return ZebReveal(
                index: i,
                child: ZebPressable(
                  child: FolderCard(
                    name: name,
                    subtitle: t.videosCount(list.length),
                    cover: list.first,
                    count: list.length,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FolderScreen(
                          title: name,
                          videos: list,
                          onChanged: widget.onChanged,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The videos of one folder.
class FolderScreen extends StatefulWidget {
  const FolderScreen({
    super.key,
    required this.title,
    required this.videos,
    this.onChanged,
  });
  final String title;
  final List<Video> videos;
  final Future<void> Function()? onChanged;

  @override
  State<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends State<FolderScreen> {
  late List<Video> _videos = List<Video>.from(widget.videos);
  String _sort = 'date';
  bool _descending = true;

  void _applySort() {
    _videos.sort((a, b) {
      final int result = switch (_sort) {
        'name' => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        'size' => a.size.compareTo(b.size),
        'duration' => a.durationMs.compareTo(b.durationMs),
        _ => a.modifiedAt.compareTo(b.modifiedAt),
      };
      return _descending ? -result : result;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      actions: [
        PopupMenuButton<String>(
          tooltip: 'Sort videos',
          icon: const Icon(Icons.sort),
          initialValue: _sort,
          onSelected: (v) => setState(() {
            _sort = v;
            _descending = v != 'name';
            _applySort();
          }),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'name', child: Text('Name')),
            PopupMenuItem(value: 'date', child: Text('Date modified')),
            PopupMenuItem(value: 'size', child: Text('File size')),
            PopupMenuItem(value: 'duration', child: Text('Video length')),
          ],
        ),
        IconButton(
          tooltip: _descending ? 'Descending order' : 'Ascending order',
          icon: Icon(_descending ? Icons.south : Icons.north),
          onPressed: () => setState(() {
            _descending = !_descending;
            _applySort();
          }),
        ),
      ],
    ),
    body: SafeArea(
      child: VideoList(
        videos: _videos,
        onChanged: widget.onChanged,
        onHidden: (v) => setState(
          () => _videos = [
            for (final x in _videos)
              if (x.uri != v.uri) x,
          ],
        ),
      ),
    ),
  );
}

/// Rows of picture + name + length/size.
class VideoList extends StatelessWidget {
  const VideoList({
    super.key,
    required this.videos,
    this.onChanged,
    this.onHidden,
  });
  final List<Video> videos;
  final Future<void> Function()? onChanged;
  final void Function(Video)? onHidden;

  /// Long-press menu: hide the video in the Private Vault (asks for the Vault PIN first).
  Future<void> _hideMenu(BuildContext context, Video v) async {
    final t = UiStrings.of(context);
    final go = await showModalBottomSheet<String>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (ShareVideo.canShare(v))
              ListTile(
                leading: const Icon(Icons.share_outlined),
                title: Text(ShareVideo.menuLabel(context)),
                onTap: () => Navigator.pop(sheet, 'share'),
              ),
            if (ShareVideo.canShare(v))
              ListTile(
                leading: const Icon(Icons.bolt),
                title: Text(ShareText.of(context, 'menu')),
                onTap: () => Navigator.pop(sheet, 'zebshare'),
              ),
            ListTile(
              leading: const Icon(Icons.lock_outline),
              title: Text(t.hideVault),
              onTap: () => Navigator.pop(sheet, 'hide'),
            ),
          ],
        ),
      ),
    );
    if (go == 'share' && context.mounted) {
      await ShareVideo.send(context, v);
      return;
    }
    if (go == 'zebshare' && context.mounted) {
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ShareScreen(initial: <({String uri, String name})>[(uri: v.uri, name: v.name)]),
      ));
      return;
    }
    if (go != 'hide' || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final db = await VaultAccess.unlock(context);
      if (db == null) return;
      await VaultMediaService().hide(db, uri: v.uri, name: v.name);
      messenger.showSnackBar(SnackBar(content: Text(t.hiddenOk)));
      onHidden?.call(v);
      await onChanged?.call();
    } on Object catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.hideFailed)));
    }
  }

  static String sizeText(int bytes) {
    if (bytes <= 0) return '';
    const mb = 1024 * 1024;
    if (bytes >= 1024 * mb)
      return '${(bytes / (1024 * mb)).toStringAsFixed(2)} GB';
    return '${(bytes / mb).toStringAsFixed(bytes >= 100 * mb ? 0 : 1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: videos.length,
      itemExtent: 108,
      itemBuilder: (context, i) {
        final v = videos[i];
        final size = sizeText(v.size);
        final duration = v.durationMs > 0
            ? _formatVideoDuration(v.durationMs)
            : '';
        final details = [
          if (duration.isNotEmpty) duration,
          if (size.isNotEmpty) size,
        ].join('  •  ');
        return ZebReveal(
          index: i,
          dy: 10,
          child: InkWell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    PlayerScreen(video: v, playQueue: videos, queueIndex: i),
              ),
            ),
            onLongPress: () => _hideMenu(context, v),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  VideoThumb(video: v, width: 148),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          v.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        if (details.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              details,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ),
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
}

String _formatVideoDuration(int ms) {
  final d = Duration(milliseconds: ms);
  final h = d.inHours;
  return '${h > 0 ? '$h:' : ''}${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
