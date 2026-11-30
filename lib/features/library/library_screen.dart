import '../onboarding/storage_choices.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/ui_strings.dart';
import '../../data/services/vault_media_service.dart';
import '../../engines/player_engine.dart';
import '../security/vault_access.dart';
import '../player/player_screen.dart';
import 'video_thumb.dart';
import 'video_library_hub.dart';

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

class _LibraryScreenState extends State<LibraryScreen> with AutomaticKeepAliveClientMixin {
  late Future<List<Video>> videos = load();
  String query = '';

  @override
  bool get wantKeepAlive => true;

  Future<List<Video>> load() async {
    final rows = await const MethodChannel('zeb/media').invokeListMethod<Map>('videos');
    final raw = (rows ?? <Map>[]).map((row) => Map<String, Object?>.from(row)).toList();
    final normalized = await compute(_normalizeVideoRows, raw);
    // Videos on an SD card the user said NO to are left out of the library.
    final excluded = await ExternalStorageChoices.excludedRoots();
    return [
      for (final row in normalized)
        if (excluded.isEmpty || !isInExcludedRoot('${row['path'] ?? ''}', excluded)) Video(row)
    ];
  }

  Future<void> _refresh() async {
    final next = load();
    setState(() => videos = next);
    try { await next; } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final t = UiStrings.of(context);
    return FutureBuilder<List<Video>>(
      future: videos,
      builder: (context, s) {
        if (s.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
        if (s.hasError) {
          return Center(child: FilledButton(onPressed: _refresh, child: Text(t.allowAccess)));
        }
        final all = s.data!;
        final q = query.trim().toLowerCase();
        return Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
            child: Row(children: [
              Expanded(child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: t.search,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onChanged: (v) => setState(() => query = v),
            )),
              IconButton(
                tooltip: 'Playlists, bookmarks and history',
                icon: const Icon(Icons.video_collection_outlined),
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const VideoLibraryHubScreen())),
              ),
            ]),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: all.isEmpty
                  ? ListView(children: [Padding(padding: const EdgeInsets.all(48), child: Center(child: Text(t.noVideos)))])
                  : q.isEmpty
                      ? _FolderList(videos: all, onChanged: _refresh)
                      : VideoList(videos: [for (final v in all) if (v.name.toLowerCase().contains(q)) v], onChanged: _refresh),
            ),
          ),
        ]);
      },
    );
  }
}

class _FolderList extends StatelessWidget {
  const _FolderList({required this.videos, this.onChanged});
  final List<Video> videos;
  final Future<void> Function()? onChanged;

  @override
  Widget build(BuildContext context) {
    final t = UiStrings.of(context);
    // Folders keep the order of their newest video (the list arrives newest first).
    final folders = <String, List<Video>>{};
    for (final v in videos) {
      folders.putIfAbsent(v.folderKey, () => <Video>[]).add(v);
    }
    final keys = folders.keys.toList();
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: keys.length,
      itemBuilder: (context, i) {
        final list = folders[keys[i]]!;
        final name = list.first.folderName;
        return ListTile(
          leading: Icon(Icons.folder, size: 40, color: Colors.amber.shade600),
          title: Text(name.isEmpty ? t.storage : name, maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(t.videosCount(list.length)),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => FolderScreen(title: name.isEmpty ? t.storage : name, videos: list, onChanged: onChanged)),
          ),
        );
      },
    );
  }
}

/// The videos of one folder.
class FolderScreen extends StatefulWidget {
  const FolderScreen({super.key, required this.title, required this.videos, this.onChanged});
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
              onSelected: (v) => setState(() { _sort = v; _descending = v != 'name'; _applySort(); }),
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
              onPressed: () => setState(() { _descending = !_descending; _applySort(); }),
            ),
          ],
        ),
        body: SafeArea(
          child: VideoList(
            videos: _videos,
            onChanged: widget.onChanged,
            onHidden: (v) => setState(() => _videos = [for (final x in _videos) if (x.uri != v.uri) x]),
          ),
        ),
      );
}

/// Rows of picture + name + length/size.
class VideoList extends StatelessWidget {
  const VideoList({super.key, required this.videos, this.onChanged, this.onHidden});
  final List<Video> videos;
  final Future<void> Function()? onChanged;
  final void Function(Video)? onHidden;

  /// Long-press menu: hide the video in the Private Vault (asks for the Vault PIN first).
  Future<void> _hideMenu(BuildContext context, Video v) async {
    final t = UiStrings.of(context);
    final go = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheet) => SafeArea(
        child: ListTile(
          leading: const Icon(Icons.lock_outline),
          title: Text(t.hideVault),
          onTap: () => Navigator.pop(sheet, true),
        ),
      ),
    );
    if (go != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final db = await VaultAccess.unlock(context);
      if (db == null) return;
      await VaultMediaService().hide(db, uri: v.uri, name: v.name);
      messenger.showSnackBar(SnackBar(content: Text(t.hiddenOk)));
      onHidden?.call(v);
      await onChanged?.call();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(t.hideFailed)));
    }
  }

  static String sizeText(int bytes) {
    if (bytes <= 0) return '';
    const mb = 1024 * 1024;
    if (bytes >= 1024 * mb) return '${(bytes / (1024 * mb)).toStringAsFixed(2)} GB';
    return '${(bytes / mb).toStringAsFixed(bytes >= 100 * mb ? 0 : 1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: videos.length,
      itemExtent: 92,
      itemBuilder: (context, i) {
        final v = videos[i];
        final size = sizeText(v.size);
        final duration = v.durationMs > 0 ? _formatVideoDuration(v.durationMs) : '';
        final details = [if (duration.isNotEmpty) duration, if (size.isNotEmpty) size].join('  •  ');
        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) =>
            PlayerScreen(video: v, playQueue: videos, queueIndex: i))),
          onLongPress: () => _hideMenu(context, v),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(children: [
              VideoThumb(video: v),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(v.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodyMedium),
                    if (details.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(details, style: Theme.of(context).textTheme.bodySmall),
                      ),
                  ],
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}

List<Map<String, Object?>> _normalizeVideoRows(List<Map<String, Object?>> rows) =>
    rows.map((row) => Map<String, Object?>.from(row)).toList(growable: false);

String _formatVideoDuration(int ms) {
  final d = Duration(milliseconds: ms);
  final h = d.inHours;
  return '${h > 0 ? '$h:' : ''}${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
