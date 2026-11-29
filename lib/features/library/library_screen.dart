import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/ui_strings.dart';
import '../../engines/player_engine.dart';
import '../player/player_screen.dart';
import 'video_thumb.dart';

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
    return [for (final row in normalized) Video(row)];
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
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: t.search,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24)),
              ),
              onChanged: (v) => setState(() => query = v),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: all.isEmpty
                  ? ListView(children: [Padding(padding: const EdgeInsets.all(48), child: Center(child: Text(t.noVideos)))])
                  : q.isEmpty
                      ? _FolderList(videos: all)
                      : VideoList(videos: [for (final v in all) if (v.name.toLowerCase().contains(q)) v]),
            ),
          ),
        ]);
      },
    );
  }
}

class _FolderList extends StatelessWidget {
  const _FolderList({required this.videos});
  final List<Video> videos;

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
            MaterialPageRoute(builder: (_) => FolderScreen(title: name.isEmpty ? t.storage : name, videos: list)),
          ),
        );
      },
    );
  }
}

/// The videos of one folder.
class FolderScreen extends StatelessWidget {
  const FolderScreen({super.key, required this.title, required this.videos});
  final String title;
  final List<Video> videos;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis)),
        body: SafeArea(child: VideoList(videos: videos)),
      );
}

/// Rows of picture + name + length/size.
class VideoList extends StatelessWidget {
  const VideoList({super.key, required this.videos});
  final List<Video> videos;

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
        return InkWell(
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerScreen(video: v))),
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
                    if (size.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(size, style: Theme.of(context).textTheme.bodySmall),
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
