import 'package:flutter/material.dart';

import '../../data/app_databases.dart';
import '../../data/db/user_database.dart';
import '../../data/services/video_library_service.dart';
import '../../engines/player_engine.dart';
import '../player/player_screen.dart';
import 'video_thumb.dart';
import '../player/player_text.dart';

class VideoLibraryHubScreen extends StatefulWidget {
  const VideoLibraryHubScreen({super.key});
  @override
  State<VideoLibraryHubScreen> createState() => _VideoLibraryHubScreenState();
}

class _VideoLibraryHubScreenState extends State<VideoLibraryHubScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 6, vsync: this);
  late Future<_HubData> _data = _load();

  Future<_HubData> _load() async {
    final db = AppDatabases.instance.user;
    final keyed = await VideoLibraryService.keyedVideos();
    final favorites = await db.select(db.favorites).get();
    final history = await db.recentHistory(limit: 300);
    final bookmarks = await db.allBookmarks();
    final watched = await db.finishedVideos();
    final continuing = await db.continueWatching();
    final playlists = (await db.select(db.playlists).get())
        .where((p) => p.type != 'audio')
        .toList();
    Video? resolve(String key) => keyed[key];
    return _HubData(
      favorites: [
        for (final f in favorites)
          if (!f.isFolder && resolve(f.subject) != null) resolve(f.subject)!
      ],
      history: [
        for (final h in history)
          if (resolve(h.mediaKey) != null) resolve(h.mediaKey)!
      ],
      bookmarks: [
        for (final b in bookmarks)
          if (resolve(b.mediaKey) != null)
            (
              video: resolve(b.mediaKey)!,
              position: b.positionMs,
              id: b.id,
              label: b.label ?? ''
            )
      ],
      watched: [
        for (final w in watched)
          if (resolve(w.mediaKey) != null) resolve(w.mediaKey)!
      ],
      continuing: [
        for (final w in continuing)
          if (resolve(w.mediaKey) != null) resolve(w.mediaKey)!
      ],
      playlists: playlists,
      keyed: keyed,
    );
  }

  Future<void> _refresh() async {
    setState(() => _data = _load());
    await _data;
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(PlayerText.of(context, 'collections')),
          bottom: TabBar(
            controller: _tabs,
            isScrollable: true,
            tabs: [
              Tab(
                  icon: const Icon(Icons.queue_play_next),
                  text: PlayerText.of(context, 'playlists')),
              Tab(
                  icon: const Icon(Icons.bookmark),
                  text: PlayerText.of(context, 'bookmarks')),
              Tab(
                  icon: const Icon(Icons.favorite),
                  text: PlayerText.of(context, 'favorites')),
              Tab(
                  icon: const Icon(Icons.play_circle_outline),
                  text: PlayerText.of(context, 'continue')),
              Tab(
                  icon: const Icon(Icons.check_circle),
                  text: PlayerText.of(context, 'watched')),
              Tab(
                  icon: const Icon(Icons.history),
                  text: PlayerText.of(context, 'history')),
            ],
          ),
          actions: [
            IconButton(
                tooltip: PlayerText.of(context, 'refresh'),
                onPressed: _refresh,
                icon: const Icon(Icons.refresh)),
          ],
        ),
        body: FutureBuilder<_HubData>(
          future: _data,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              if (snapshot.hasError)
                return Center(
                    child:
                        Text('Could not load collections: ${snapshot.error}'));
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.data!;
            return TabBarView(
              controller: _tabs,
              children: [
                _PlaylistTab(data: data, onChanged: _refresh),
                _VideoRows(
                  videos: [for (final b in data.bookmarks) b.video],
                  trailing: [
                    for (final b in data.bookmarks)
                      '${_duration(b.position)}  ${b.label}'
                  ],
                  onTap: (i) => _open(
                      context, data.bookmarks.map((b) => b.video).toList(), i,
                      startAt: data.bookmarks[i].position),
                  onDelete: (i) async {
                    await AppDatabases.instance.user
                        .deleteBookmark(data.bookmarks[i].id);
                    await _refresh();
                  },
                  empty:
                      'No bookmarks yet. Add a bookmark while watching a video.',
                ),
                _VideoRows(
                    videos: data.favorites,
                    onTap: (i) => _open(context, data.favorites, i),
                    empty: 'No favorite videos yet.'),
                _VideoRows(
                    videos: data.continuing,
                    onTap: (i) => _open(context, data.continuing, i),
                    empty: 'Videos you have not finished will appear here.'),
                _VideoRows(
                    videos: data.watched,
                    onTap: (i) => _open(context, data.watched, i),
                    empty: 'Completed videos will appear here.'),
                _VideoRows(
                    videos: data.history,
                    onTap: (i) => _open(context, data.history, i),
                    empty: 'Your playback history is empty.'),
              ],
            );
          },
        ),
      );

  void _open(BuildContext context, List<Video> list, int index,
      {int? startAt}) {
    if (list.isEmpty) return;
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlayerScreen(
              video: list[index],
              playQueue: list,
              queueIndex: index,
              startAtMs: startAt),
        )).then((_) => _refresh());
  }
}

class _HubData {
  const _HubData(
      {required this.favorites,
      required this.history,
      required this.bookmarks,
      required this.watched,
      required this.continuing,
      required this.playlists,
      required this.keyed});
  final List<Video> favorites, history, watched, continuing;
  final List<({Video video, int position, int id, String label})> bookmarks;
  final List<PlaylistRow> playlists;
  final Map<String, Video> keyed;
}

class _PlaylistTab extends StatelessWidget {
  const _PlaylistTab({required this.data, required this.onChanged});
  final _HubData data;
  final Future<void> Function() onChanged;

  Future<void> _create(BuildContext context) async {
    final controller = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create playlist'),
        content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 60,
            decoration: const InputDecoration(hintText: 'Playlist name')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Create')),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.isEmpty) return;
    await AppDatabases.instance.user.createPlaylist(name, type: 'video');
    await onChanged();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: FilledButton.icon(
                  onPressed: () => _create(context),
                  icon: const Icon(Icons.add),
                  label: Text(PlayerText.of(context, 'newPlaylist'))),
            )),
        Expanded(
            child: data.playlists.isEmpty
                ? const Center(
                    child: Text('Create a playlist to organize your movies.'))
                : ListView.builder(
                    itemCount: data.playlists.length,
                    itemBuilder: (context, i) {
                      final p = data.playlists[i];
                      return ListTile(
                        leading: const Icon(Icons.playlist_play, size: 34),
                        title: Text(p.name),
                        subtitle: const Text('Video playlist'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => _PlaylistDetail(
                                  playlist: p,
                                  videos: data.keyed.values.toList()),
                            )).then((_) => onChanged()),
                      );
                    },
                  )),
      ]);
}

class _PlaylistDetail extends StatefulWidget {
  const _PlaylistDetail({required this.playlist, required this.videos});
  final PlaylistRow playlist;
  final List<Video> videos;
  @override
  State<_PlaylistDetail> createState() => _PlaylistDetailState();
}

class _PlaylistDetailState extends State<_PlaylistDetail> {
  late final Future<List<Video>> _future = _load();
  Future<List<Video>> _load() async {
    final items =
        await AppDatabases.instance.user.playlistItemsOf(widget.playlist.id);
    final byKey = <String, Video>{};
    for (final video in widget.videos) {
      byKey[await VideoLibraryService.keyFor(video)] = video;
    }
    return [
      for (final item in items)
        if (byKey[item.mediaKey] != null) byKey[item.mediaKey]!
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.playlist.name),
          actions: [
            IconButton(
              tooltip: 'Shuffle play',
              icon: const Icon(Icons.shuffle),
              onPressed: () async {
                final videos = await _future;
                if (!context.mounted || videos.isEmpty) return;
                final shuffled = List<Video>.from(videos)..shuffle();
                Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlayerScreen(
                          video: shuffled.first,
                          playQueue: shuffled,
                          queueIndex: 0),
                    ));
              },
            ),
          ],
        ),
        body: FutureBuilder<List<Video>>(
          future: _future,
          builder: (context, s) {
            if (!s.hasData)
              return const Center(child: CircularProgressIndicator());
            final videos = s.data!;
            if (videos.isEmpty)
              return const Center(
                  child: Text(
                      'This playlist is empty or some files are unavailable.'));
            return _VideoRows(
                videos: videos,
                onTap: (i) => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PlayerScreen(
                          video: videos[i], playQueue: videos, queueIndex: i),
                    )),
                empty: 'Empty');
          },
        ),
      );
}

class _VideoRows extends StatelessWidget {
  const _VideoRows(
      {required this.videos,
      required this.onTap,
      this.trailing = const [],
      this.onDelete,
      required this.empty});
  final List<Video> videos;
  final List<String> trailing;
  final ValueChanged<int> onTap;
  final ValueChanged<int>? onDelete;
  final String empty;
  @override
  Widget build(BuildContext context) {
    if (videos.isEmpty)
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(empty, textAlign: TextAlign.center)));
    return ListView.builder(
      itemCount: videos.length,
      itemBuilder: (context, i) => ListTile(
        leading: VideoThumb(video: videos[i]),
        title:
            Text(videos[i].title, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: trailing.isNotEmpty ? Text(trailing[i]) : null,
        trailing: onDelete == null
            ? null
            : IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => onDelete!(i)),
        onTap: () => onTap(i),
      ),
    );
  }
}

String _duration(int ms) {
  final d = Duration(milliseconds: ms);
  final h = d.inHours;
  return '${h > 0 ? '$h:' : ''}${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
