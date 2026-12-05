import 'dart:async';

import 'package:flutter/material.dart';

import '../streaming/streaming_strings.dart';
import 'live_channel.dart';
import 'live_player_page.dart';
import 'live_service.dart';
import 'live_widgets.dart';

/// The Channels screen: every channel that is live right now (from `live_now.json`),
/// grouped by country, with search, country and category filters, favourites and recents.
/// No Scaffold of its own: it sits inside the Network tab.
class LiveChannelsView extends StatefulWidget {
  const LiveChannelsView({super.key});

  @override
  State<LiveChannelsView> createState() => _LiveChannelsViewState();
}

class _Facet {
  _Facet(this.key, this.name, this.leading);
  final String key;
  final String name;
  final Widget Function() leading;
  int count = 0;
}

class _LiveChannelsViewState extends State<LiveChannelsView>
    with AutomaticKeepAliveClientMixin {
  final LiveController _hub = LiveController();
  final TextEditingController _search = TextEditingController();
  String? _country;
  String? _category;
  String _query = '';

  static const double _railCardWidth = 224;
  static double get _railHeight =>
      _railCardWidth * 9 / 16 + LiveChannelCard.textHeight + 6;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    unawaited(_hub.start());
  }

  @override
  void dispose() {
    _search.dispose();
    _hub.dispose();
    super.dispose();
  }

  bool _matchesQuery(LiveChannel c, String q) {
    if (q.isEmpty) return true;
    return c.name.toLowerCase().contains(q) ||
        c.countryName.toLowerCase().contains(q) ||
        c.category.name.toLowerCase().contains(q) ||
        c.language.toLowerCase().contains(q);
  }

  Future<void> _open(LiveChannel c, List<LiveChannel> all) async {
    unawaited(_hub.markWatched(c));
    final related = <LiveChannel>[
      ...all.where((e) => e.id != c.id && e.categoryKey == c.categoryKey),
      ...all.where(
        (e) =>
            e.id != c.id &&
            e.categoryKey != c.categoryKey &&
            e.countryKey == c.countryKey,
      ),
    ].take(14).toList();
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LivePlayerPage(channel: c, related: related, hub: _hub),
      ),
    );
  }

  String _ago(StreamingStrings s, DateTime? t) {
    if (t == null) return '';
    final m = DateTime.now().toUtc().difference(t.toUtc()).inMinutes;
    if (m < 1) return s.t('justNow');
    if (m < 60) return s.f('minAgo', {'n': '$m'});
    return s.f('hrAgo', {'n': '${m ~/ 60}'});
  }

  void _resetFilters() {
    _search.clear();
    setState(() {
      _country = null;
      _category = null;
      _query = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return ListenableBuilder(
      listenable: _hub,
      builder: (context, _) => _body(context),
    );
  }

  Widget _body(BuildContext context) {
    final s = StreamingStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final all = _hub.channels;
    final q = _query.trim().toLowerCase();
    final byQuery = all.where((c) => _matchesQuery(c, q)).toList();

    // Filters show how many channels each choice would give with the other filters applied.
    final countryFacets = <String, _Facet>{};
    for (final c in byQuery) {
      if (_category != null && c.categoryKey != _category) continue;
      final f = countryFacets.putIfAbsent(
        c.countryKey,
        () => _Facet(
          c.countryKey,
          c.countryName,
          () => Text(c.flag, style: const TextStyle(fontSize: 18)),
        ),
      );
      f.count++;
    }
    final categoryFacets = <String, _Facet>{};
    for (final c in byQuery) {
      if (_country != null && c.countryKey != _country) continue;
      final cat = c.category;
      final f = categoryFacets.putIfAbsent(
        c.categoryKey,
        () => _Facet(
          c.categoryKey,
          cat.name,
          () => CategoryBadge(category: cat, size: 22),
        ),
      );
      f.count++;
    }
    List<_Facet> sorted(Map<String, _Facet> m) {
      final l = m.values.toList()
        ..sort((a, b) {
          final d = b.count.compareTo(a.count);
          return d != 0 ? d : a.name.compareTo(b.name);
        });
      return l;
    }

    final countries = sorted(countryFacets);
    final categories = sorted(categoryFacets);
    final results = byQuery
        .where(
          (c) =>
              (_country == null || c.countryKey == _country) &&
              (_category == null || c.categoryKey == _category),
        )
        .toList();
    final filtering = _country != null || _category != null || q.isNotEmpty;

    final slivers = <Widget>[
      SliverToBoxAdapter(child: _header(context, s, all.length)),
      if (_hub.offline && all.isNotEmpty)
        SliverToBoxAdapter(child: _offlineBanner(context, s)),
      if (all.isNotEmpty) ...[
        SliverToBoxAdapter(
          child: _chipRow(
            children: [
              FilterPill(
                selected: _country == null,
                onTap: () => setState(() => _country = null),
                label: s.t('all'),
                leading: const Icon(Icons.public, size: 18),
                count: null,
              ),
              for (final f in countries)
                FilterPill(
                  selected: _country == f.key,
                  onTap: () => setState(
                    () => _country = _country == f.key ? null : f.key,
                  ),
                  label: f.name,
                  leading: f.leading(),
                  count: f.count,
                ),
            ],
          ),
        ),
        SliverToBoxAdapter(
          child: _chipRow(
            children: [
              FilterPill(
                selected: _category == null,
                onTap: () => setState(() => _category = null),
                label: s.t('all'),
                leading: const Icon(Icons.apps_rounded, size: 18),
                count: null,
              ),
              for (final f in categories)
                FilterPill(
                  selected: _category == f.key,
                  onTap: () => setState(
                    () => _category = _category == f.key ? null : f.key,
                  ),
                  label: f.name,
                  leading: f.leading(),
                  count: f.count,
                ),
            ],
          ),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 14)),
      ],
    ];

    if (_hub.loading && all.isEmpty) {
      slivers.add(_skeletonGrid());
    } else if (all.isEmpty) {
      slivers.add(
        SliverFillRemaining(
          hasScrollBody: false,
          child: _emptyState(
            context,
            s,
            // Offline with nothing saved is a different problem from "nothing is live".
            _hub.offline ? 'loadFailTitle' : 'emptyTitle',
            _hub.offline ? 'loadFailBody' : 'emptyBody',
            showRefresh: true,
          ),
        ),
      );
    } else if (results.isEmpty) {
      slivers.add(
        SliverFillRemaining(
          hasScrollBody: false,
          child: _emptyState(context, s, 'noMatch', null, showReset: true),
        ),
      );
    } else if (filtering) {
      slivers.add(_grid(results, s, all));
    } else {
      final favs = _hub.favoriteChannels;
      final recent = _hub.recentChannels;
      if (favs.isNotEmpty) {
        slivers.add(
          SliverToBoxAdapter(
            child: _rail(
              s,
              all,
              title: s.t('favorites'),
              leading: const Icon(
                Icons.favorite_rounded,
                color: Color(0xFFFF5A7A),
              ),
              items: favs,
            ),
          ),
        );
      }
      if (recent.isNotEmpty) {
        slivers.add(
          SliverToBoxAdapter(
            child: _rail(
              s,
              all,
              title: s.t('watched'),
              leading: Icon(Icons.history_rounded, color: cs.primary),
              items: recent,
            ),
          ),
        );
      }
      final groups = <String, List<LiveChannel>>{};
      for (final c in all) {
        groups.putIfAbsent(c.countryKey, () => <LiveChannel>[]).add(c);
      }
      final order = groups.values.toList()
        ..sort((a, b) {
          final d = b.length.compareTo(a.length);
          return d != 0
              ? d
              : a.first.countryName.compareTo(b.first.countryName);
        });
      slivers.add(
        SliverList(
          delegate: SliverChildBuilderDelegate((context, i) {
            final list = order[i];
            final first = list.first;
            return _rail(
              s,
              all,
              title: first.countryName,
              leading: Text(first.flag, style: const TextStyle(fontSize: 24)),
              items: list,
              onMore: () => setState(() => _country = first.countryKey),
            );
          }, childCount: order.length),
        ),
      );
    }
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 28)));

    return RefreshIndicator(
      onRefresh: _hub.refresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: slivers,
      ),
    );
  }

  // ----------------------------------------------------------------- pieces
  Widget _header(BuildContext context, StreamingStrings s, int total) {
    final cs = Theme.of(context).colorScheme;
    final updated = _ago(s, _hub.fetchedAt ?? _hub.snapshot.generatedAt);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _search,
            textInputAction: TextInputAction.search,
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: s.t('searchChannels'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
              filled: true,
              fillColor: cs.surfaceContainerHighest,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(28),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (total > 0) ...[
                Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE53935),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  s.f('liveNow', {'n': '$total'}),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ] else
                Text(
                  s.t('liveTitle'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              const Spacer(),
              if (updated.isNotEmpty)
                Text(
                  s.f('updated', {'t': updated}),
                  style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant),
                ),
              const SizedBox(width: 4),
              SizedBox(
                width: 36,
                height: 36,
                child: _hub.refreshing
                    ? const Padding(
                        padding: EdgeInsets.all(9),
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      )
                    : IconButton(
                        padding: EdgeInsets.zero,
                        tooltip: s.t('refresh'),
                        icon: const Icon(Icons.refresh_rounded, size: 22),
                        onPressed: () => unawaited(_hub.refresh()),
                      ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _offlineBanner(BuildContext context, StreamingStrings s) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: cs.errorContainer.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(Icons.wifi_off_rounded, size: 18, color: cs.onErrorContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                s.t('offlineBanner'),
                style: TextStyle(fontSize: 13, color: cs.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chipRow({required List<Widget> children}) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        itemCount: children.length,
        separatorBuilder: (context, i) => const SizedBox(width: 8),
        itemBuilder: (context, i) => Center(child: children[i]),
      ),
    );
  }

  Widget _rail(
    StreamingStrings s,
    List<LiveChannel> all, {
    required String title,
    required Widget leading,
    required List<LiveChannel> items,
    VoidCallback? onMore,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RailHeader(
            title: title,
            leading: leading,
            count: items.length,
            onMore: onMore,
            moreLabel: s.t('all'),
          ),
          SizedBox(
            height: _railHeight,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              addAutomaticKeepAlives: false,
              separatorBuilder: (context, i) => const SizedBox(width: 12),
              itemBuilder: (context, i) => SizedBox(
                width: _railCardWidth,
                child: _card(items[i], s, all),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(LiveChannel c, StreamingStrings s, List<LiveChannel> all) {
    return LiveChannelCard(
      channel: c,
      strings: s,
      isFavorite: _hub.isFavorite(c),
      onTap: () => unawaited(_open(c, all)),
      onFavorite: () => unawaited(_hub.toggleFavorite(c)),
    );
  }

  /// Rows and columns depend on the screen width; every cell has an exact height.
  static ({int columns, double cardWidth, double cellHeight}) _gridSize(
    double width,
  ) {
    final usable = width - 32;
    final columns = usable >= 760 ? 4 : (usable >= 500 ? 3 : 2);
    final cardWidth = (usable - (columns - 1) * 12) / columns;
    return (
      columns: columns,
      cardWidth: cardWidth,
      cellHeight: cardWidth * 9 / 16 + LiveChannelCard.textHeight + 6,
    );
  }

  Widget _grid(
    List<LiveChannel> items,
    StreamingStrings s,
    List<LiveChannel> all,
  ) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final g = _gridSize(constraints.crossAxisExtent);
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: g.columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: g.cellHeight,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) => _card(items[i], s, all),
              childCount: items.length,
              addAutomaticKeepAlives: false,
            ),
          ),
        );
      },
    );
  }

  Widget _skeletonGrid() {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final g = _gridSize(constraints.crossAxisExtent);
        return SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: g.columns,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              mainAxisExtent: g.cellHeight,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, i) => const SkeletonCard(),
              childCount: g.columns * 3,
            ),
          ),
        );
      },
    );
  }

  Widget _emptyState(
    BuildContext context,
    StreamingStrings s,
    String titleKey,
    String? bodyKey, {
    bool showRefresh = false,
    bool showReset = false,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              showReset ? Icons.search_off_rounded : Icons.live_tv_rounded,
              size: 40,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            s.t(titleKey),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          if (bodyKey != null) ...[
            const SizedBox(height: 8),
            Text(
              s.t(bodyKey),
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurfaceVariant, height: 1.4),
            ),
          ],
          const SizedBox(height: 20),
          if (showRefresh)
            FilledButton.tonalIcon(
              onPressed: () => unawaited(_hub.refresh()),
              icon: const Icon(Icons.refresh_rounded),
              label: Text(s.t('refresh')),
            ),
          if (showReset)
            FilledButton.tonal(
              onPressed: _resetFilters,
              child: Text(s.t('resetFilters')),
            ),
        ],
      ),
    );
  }
}
