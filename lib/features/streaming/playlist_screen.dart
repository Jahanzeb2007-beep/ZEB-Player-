import 'dart:async';

import 'package:flutter/material.dart';

import 'm3u_parser.dart';
import 'stream_opener.dart';
import 'streaming_strings.dart';

/// A list of channels or links (from an M3U file, or several links pasted together).
/// Tap a row to play it. Search and group filters keep long lists easy to use.
class PlaylistScreen extends StatefulWidget {
  const PlaylistScreen({super.key, required this.title, required this.entries});
  final String title;
  final List<M3uEntry> entries;

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  String _query = '';
  String? _group;
  String? _busyUrl;

  List<String> get _groups {
    final set = <String>{};
    for (final e in widget.entries) {
      final g = e.group.trim();
      if (g.isNotEmpty) set.add(g);
    }
    final list = set.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return list.length > 60 ? const <String>[] : list;
  }

  Future<void> _open(M3uEntry e) async {
    if (_busyUrl != null) return;
    setState(() => _busyUrl = e.url);
    final offline = StreamingStrings.of(context).t('errOffline');
    String? msg;
    try {
      msg = await StreamOpener.openRaw(
        context,
        e.url,
        extraHeaders: e.headers,
        title: e.name,
        imageUrl: e.logo,
      );
    } on Object catch (_) {
      msg = offline;
    }
    if (!mounted) return;
    setState(() => _busyUrl = null);
    if (msg != null)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final q = _query.trim().toLowerCase();
    final groups = _groups;
    final list = widget.entries.where((e) {
      if (_group != null && e.group.trim() != _group) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.group.toLowerCase().contains(q);
    }).toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.title.isEmpty ? s.t('channelList') : widget.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 16),
            child: Center(
              child: Text(
                s.f('channelsCount', {'n': '${widget.entries.length}'}),
                style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: s.t('search'),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: cs.surfaceContainerHighest,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          if (groups.length > 1)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                itemCount: groups.length + 1,
                separatorBuilder: (context, i) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final selected = i == 0
                      ? _group == null
                      : _group == groups[i - 1];
                  return ChoiceChip(
                    label: Text(i == 0 ? s.t('all') : groups[i - 1]),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _group = i == 0 ? null : groups[i - 1]),
                  );
                },
              ),
            ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.only(bottom: 24),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final e = list[i];
                final busy = _busyUrl == e.url;
                return ListTile(
                  leading: _Logo(entry: e),
                  title: Text(
                    e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: e.group.isEmpty
                      ? null
                      : Text(
                          e.group,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  trailing: busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.4),
                        )
                      : Icon(Icons.play_circle_fill_rounded, color: cs.primary),
                  onTap: () => unawaited(_open(e)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo({required this.entry});
  final M3uEntry entry;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fallback = Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(Icons.live_tv_rounded, color: cs.primary, size: 22),
    );
    if (!entry.logo.startsWith('http')) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 44,
        height: 44,
        child: Image.network(
          entry.logo,
          fit: BoxFit.contain,
          cacheWidth: 132,
          errorBuilder: (context, error, stack) => fallback,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : fallback,
        ),
      ),
    );
  }
}
