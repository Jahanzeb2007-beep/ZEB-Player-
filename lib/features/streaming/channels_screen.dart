import 'dart:async';

import 'package:flutter/material.dart';

import 'channel_catalog.dart';
import 'channel_watcher.dart';
import 'm3u_parser.dart';
import 'stream_opener.dart';
import 'streaming_about.dart';
import 'streaming_strings.dart';

/// Channels by country. Shows only licensed channels that answer right now.
class ChannelsScreen extends StatefulWidget {
  const ChannelsScreen({super.key});

  @override
  State<ChannelsScreen> createState() => _ChannelsScreenState();
}

class _ChannelsScreenState extends State<ChannelsScreen>
    with WidgetsBindingObserver {
  final List<Channel> _alive = [];
  List<Channel> _all = [];
  ChannelWatcher? _watcher;
  Timer? _listTimer;

  /// The channel the person is watching right now. It is never hidden or removed while they watch:
  /// the re-checks pause until they come back, then everything is checked again.
  String? _watchingId;
  DateTime _lastListRefresh = DateTime.fromMillisecondsSinceEpoch(0);
  bool _checking = true;
  String _country = 'ALL';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _watcher?.stop();
    _listTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      if (!_checking && _watchingId == null) _startWatching();
      if (DateTime.now().difference(_lastListRefresh) >=
          RemoteChannelList.refreshEvery)
        unawaited(_refreshList());
    } else if (state == AppLifecycleState.paused) {
      _watcher?.stop(); // no network checks while the app is in the background
    }
  }

  Future<void> _load() async {
    final all = await ChannelCatalog.loadLicensed();
    _all = all;
    await ChannelHealth.alive(
      all,
      onAlive: (c) {
        if (mounted) setState(() => _alive.add(c));
      },
    );
    if (mounted) setState(() => _checking = false);
    _startWatching();
    // New or removed channels arrive by themselves (no new APK): now, then every 30 minutes while this screen is open.
    unawaited(_refreshList());
    _listTimer = Timer.periodic(
      RemoteChannelList.refreshEvery,
      (_) => _refreshList(),
    );
  }

  Future<void> _refreshList() async {
    if (_watchingId != null)
      return; // never change the list under someone who is watching
    _lastListRefresh = DateTime.now();
    if (!await RemoteChannelList.refresh()) return;
    final all = await ChannelCatalog.loadLicensed();
    if (!mounted || _watchingId != null) return;
    final alive = await ChannelHealth.alive(all);
    if (!mounted || _watchingId != null) return;
    setState(() {
      _all = all;
      _alive
        ..clear()
        ..addAll(alive);
    });
    _startWatching();
  }

  /// Every 30 seconds the channels are checked again: a channel whose link breaks disappears
  /// from the list (and is never opened), and it comes back by itself when the link works again.
  void _startWatching() {
    if (!mounted || _all.isEmpty || _watchingId != null) return;
    _watcher?.stop();
    final byId = <String, Channel>{for (final c in _all) c.id: c};
    _watcher = ChannelWatcher(
      check: (id) {
        final c = byId[id];
        return c == null
            ? Future<bool>.value(false)
            : ChannelHealth.checkNow(c);
      },
      onChange: (alive) {
        if (!mounted) return;
        setState(() {
          _alive
            ..clear()
            ..addAll(_all.where((c) => alive.contains(c.id)));
        });
      },
    )..start(_all.map((c) => c.id), alive: _alive.map((c) => c.id));
  }

  Future<void> _open(Channel c) async {
    _watchingId = c.id;
    _watcher
        ?.stop(); // while someone watches, nothing may hide this channel or touch the list
    final msg = await StreamOpener.openRaw(context, c.url, fromCatalog: true);
    if (!mounted) return;
    _watchingId = null;
    if (msg != null)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    // The person is back: now check every channel again (a channel that broke meanwhile disappears now).
    _startWatching();
    unawaited(_refreshList());
  }

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    final text = Theme.of(context).textTheme;
    final countries = <String, String>{
      for (final c in _alive) c.country: c.countryName,
    };
    final shown =
        (_country == 'ALL'
              ? [..._alive]
              : _alive.where((c) => c.country == _country).toList())
          ..sort((a, b) => a.name.compareTo(b.name));

    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('channels')),
        actions: [
          IconButton(
            tooltip: s.t('aboutTitle'),
            icon: const Icon(Icons.info_outline),
            onPressed: () => showChannelLicenseNote(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (countries.isNotEmpty)
            SizedBox(
              height: 52,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(s.t('all')),
                      selected: _country == 'ALL',
                      onSelected: (_) => setState(() => _country = 'ALL'),
                    ),
                  ),
                  for (final e
                      in (countries.entries.toList()
                        ..sort((a, b) => a.value.compareTo(b.value))))
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(e.value),
                        selected: _country == e.key,
                        onSelected: (_) => setState(() => _country = e.key),
                      ),
                    ),
                ],
              ),
            ),
          if (_checking) const LinearProgressIndicator(minHeight: 2),
          if (_checking)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Text(s.t('checkingChannels'), style: text.bodySmall),
              ),
            ),
          Expanded(
            child: shown.isEmpty
                ? (_checking
                      ? const SizedBox.shrink()
                      : Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.live_tv_outlined, size: 48),
                                const SizedBox(height: 12),
                                Text(
                                  s.t('noChannels'),
                                  style: text.titleMedium,
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  s.t('noChannelsHelp'),
                                  style: text.bodyMedium,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (context, i) {
                      final c = shown[i];
                      return ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.tv)),
                        title: Text(c.name),
                        subtitle: Text(
                          [
                            c.countryName,
                            if (c.category.isNotEmpty) c.category,
                          ].join(' • '),
                        ),
                        onTap: () => _open(c),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

/// A list of channels from an M3U file the person opened (their own playlist).
class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key, required this.title, required this.entries});
  final String title;
  final List<M3uEntry> entries;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  String _query = '';

  Future<void> _open(M3uEntry e) async {
    final msg = await StreamOpener.openRaw(
      context,
      e.url,
      extraHeaders: e.headers,
    );
    if (msg != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    final q = _query.trim().toLowerCase();
    final list = q.isEmpty
        ? widget.entries
        : widget.entries
              .where(
                (e) =>
                    e.name.toLowerCase().contains(q) ||
                    e.group.toLowerCase().contains(q),
              )
              .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title.isEmpty ? s.t('channelList') : widget.title),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: s.t('search'),
                border: const OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: list.length,
              itemBuilder: (context, i) {
                final e = list[i];
                return ListTile(
                  leading: const Icon(Icons.play_circle_outline),
                  title: Text(
                    e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: e.group.isEmpty
                      ? null
                      : Text(
                          e.group,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  onTap: () => _open(e),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
