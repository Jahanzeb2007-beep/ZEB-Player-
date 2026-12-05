import 'package:flutter/material.dart';

import '../../data/app_databases.dart';
import '../player/player_text.dart';

/// Watching statistics. All numbers come from the local User Data database.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});
  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _Stats {
  const _Stats(
    this.days,
    this.played,
    this.finished,
    this.bookmarks,
    this.favorites,
  );
  final List<({String day, int ms})> days;
  final int played, finished, bookmarks, favorites;
}

class _StatsScreenState extends State<StatsScreen> {
  late final Future<_Stats> _data = _load();

  Future<_Stats> _load() async {
    final db = AppDatabases.instance.user;
    final rows = await db.lastDays(30);
    final resume = await db.select(db.resumePositions).get();
    final marks = await db.allBookmarks();
    final favs = await db.select(db.favorites).get();
    return _Stats(
      [for (final r in rows) (day: r.day, ms: r.totalWatchMs)],
      resume.where((r) => r.playCount > 0).length,
      resume.where((r) => r.isFinished).length,
      marks.length,
      favs.where((f) => !f.isFolder).length,
    );
  }

  String _fmt(BuildContext context, int ms) {
    final totalMin = (ms / 60000).round();
    final h = totalMin ~/ 60, m = totalMin % 60;
    final hs = PlayerText.of(context, 'h'), ms2 = PlayerText.of(context, 'm');
    return h > 0 ? '$h $hs $m $ms2' : '$m $ms2';
  }

  @override
  Widget build(BuildContext context) {
    String t(String k) => PlayerText.of(context, k);
    return Scaffold(
      appBar: AppBar(title: Text(t('stats'))),
      body: FutureBuilder<_Stats>(
        future: _data,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('${snap.error}'));
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator());
          final s = snap.data!;
          final sorted = [...s.days]..sort((a, b) => b.day.compareTo(a.day));
          final todayMs = sorted.isNotEmpty ? sorted.first.ms : 0;
          int sum(int n) => sorted.take(n).fold<int>(0, (a, b) => a + b.ms);
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: Text(t('watchTime')),
                      subtitle: Text(sorted.isEmpty ? t('noStats') : ''),
                    ),
                    ListTile(
                      dense: true,
                      title: Text('${t('last7')}: ${_fmt(context, sum(7))}'),
                    ),
                    ListTile(
                      dense: true,
                      title: Text('${t('last30')}: ${_fmt(context, sum(30))}'),
                    ),
                    if (sorted.isNotEmpty)
                      ListTile(
                        dense: true,
                        title: Text(
                          '${sorted.first.day}: ${_fmt(context, todayMs)}',
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      title: Text(t('videosPlayed')),
                      trailing: Text('${s.played}'),
                    ),
                    ListTile(
                      title: Text(t('videosFinished')),
                      trailing: Text('${s.finished}'),
                    ),
                    ListTile(
                      title: Text(t('bookmarksCount')),
                      trailing: Text('${s.bookmarks}'),
                    ),
                    ListTile(
                      title: Text(t('favoritesCount')),
                      trailing: Text('${s.favorites}'),
                    ),
                  ],
                ),
              ),
              if (sorted.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 4),
                  child: Text(
                    t('perDay'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                for (final d in sorted.take(14))
                  ListTile(
                    dense: true,
                    title: Text(d.day),
                    trailing: Text(_fmt(context, d.ms)),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
