import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../live/live_channels_view.dart';
import '../network/dlna_browser.dart';
import 'link_repair.dart';
import 'm3u_parser.dart';
import 'playlist_screen.dart';
import 'stream_history.dart';
import 'stream_models.dart';
import 'stream_opener.dart';
import 'streaming_strings.dart';

/// The Network tab: "Stream" (paste any link) and "Channels" (what is live right now).
/// No Scaffold of its own: HomeScreen already has one.
class StreamNetworkScreen extends StatefulWidget {
  const StreamNetworkScreen({super.key});

  @override
  State<StreamNetworkScreen> createState() => _StreamNetworkScreenState();
}

class _StreamNetworkScreenState extends State<StreamNetworkScreen> {
  int _tab = 0;
  bool _channelsOpened = false;
  bool _dlnaOpened = false;

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment<int>(
                  value: 0,
                  icon: const Icon(Icons.link_rounded),
                  label: Text(s.t('tabStream')),
                ),
                ButtonSegment<int>(
                  value: 1,
                  icon: const Icon(Icons.live_tv_rounded),
                  label: Text(s.t('tabChannels')),
                ),
                const ButtonSegment<int>(
                  value: 2,
                  icon: Icon(Icons.dns_outlined),
                  label: Text('DLNA'),
                ),
              ],
              selected: <int>{_tab},
              onSelectionChanged: (v) => setState(() {
                _tab = v.first;
                if (_tab == 1) _channelsOpened = true;
                if (_tab == 2) _dlnaOpened = true;
              }),
            ),
          ),
        ),
        Expanded(
          child: IndexedStack(
            index: _tab,
            children: [
              const StreamLinkView(),
              if (_channelsOpened)
                const LiveChannelsView()
              else
                const SizedBox.shrink(),
              if (_dlnaOpened)
                const DlnaBrowserView()
              else
                const SizedBox.shrink(),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- link helpers
String _kindLabel(StreamingStrings s, StreamKind k) => switch (k) {
  StreamKind.hls => s.t('kindHls'),
  StreamKind.dash => s.t('kindDash'),
  StreamKind.http => s.t('kindHttp'),
  StreamKind.rtsp => s.t('kindRtsp'),
  StreamKind.rtmp => s.t('kindRtmp'),
  StreamKind.udp => s.t('kindUdp'),
  StreamKind.playlist => s.t('kindPlaylist'),
  StreamKind.youtube => s.t('kindYoutube'),
  StreamKind.unknown => s.t('kindUnknown'),
};

IconData _kindIcon(StreamKind k) => switch (k) {
  StreamKind.hls => Icons.sensors_rounded,
  StreamKind.dash => Icons.slow_motion_video_rounded,
  StreamKind.http => Icons.movie_outlined,
  StreamKind.rtsp => Icons.videocam_outlined,
  StreamKind.rtmp => Icons.settings_input_antenna_rounded,
  StreamKind.udp => Icons.router_outlined,
  StreamKind.playlist => Icons.format_list_bulleted_rounded,
  StreamKind.youtube => Icons.smart_display_rounded,
  StreamKind.unknown => Icons.link_rounded,
};

Color _kindColor(StreamKind k) => switch (k) {
  StreamKind.hls => const Color(0xFFEF4444),
  StreamKind.dash => const Color(0xFF8B5CF6),
  StreamKind.http => const Color(0xFF3B82F6),
  StreamKind.rtsp => const Color(0xFF14B8A6),
  StreamKind.rtmp => const Color(0xFFF97316),
  StreamKind.udp => const Color(0xFF64748B),
  StreamKind.playlist => const Color(0xFFEC4899),
  StreamKind.youtube => const Color(0xFFFF0033),
  StreamKind.unknown => const Color(0xFF64748B),
};

class _Detected {
  const _Detected(this.kind, this.host, this.count, {this.m3uText = false});
  final StreamKind kind;
  final String host;
  final int count;

  /// The pasted text is itself an M3U list (not a link to one).
  final bool m3uText;
}

// ------------------------------------------------------------------ link view
/// Paste a link (or a whole message with links), see what it is, play it.
class StreamLinkView extends StatefulWidget {
  const StreamLinkView({super.key});

  @override
  State<StreamLinkView> createState() => _StreamLinkViewState();
}

class _StreamLinkViewState extends State<StreamLinkView> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;
  String? _status;
  String? _error;
  _Detected? _detected;
  List<StreamEntry> _recent = const <StreamEntry>[];

  @override
  void initState() {
    super.initState();
    unawaited(_loadRecent());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadRecent() async {
    final list = await StreamHistory.entries();
    if (mounted) setState(() => _recent = list);
  }

  _Detected? _detect(String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    if (_looksLikeM3uText(t)) {
      final n = M3uParser.parse(t).length;
      return n == 0
          ? null
          : _Detected(StreamKind.playlist, 'M3U', n, m3uText: true);
    }
    final links = LinkRepair.extractLinks(t);
    final r = LinkRepair.repair(t.length > 2000 ? t.substring(0, 2000) : t);
    if (!r.ok) return null;
    return _Detected(r.source!.kind, r.source!.host, links.length);
  }

  /// A whole channel list pasted as text ("#EXTM3U ... #EXTINF ...").
  static bool _looksLikeM3uText(String t) => t.contains('#EXTINF');

  void _onChanged(String v) => setState(() {
    _error = null;
    _detected = _detect(v);
  });

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty || !mounted) return;
    _controller.text = text;
    _onChanged(text);
  }

  void _clear() {
    _controller.clear();
    _onChanged('');
  }

  /// [raw] is set when one specific link is chosen (a recent one, or one picked from several).
  Future<void> _play(
    [String? raw,
    Map<String, String> headers = const <String, String>{},
    String? title]
  ) async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final s = StreamingStrings.of(context);
    final text = (raw ?? _controller.text).trim();
    if (text.isEmpty) {
      setState(() => _error = s.t('errEmpty'));
      return;
    }
    if (raw == null && _looksLikeM3uText(text)) {
      final entries = M3uParser.parse(text);
      if (entries.isEmpty) {
        setState(() => _error = s.t('errNoLink'));
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              PlaylistScreen(title: s.t('channelList'), entries: entries),
        ),
      );
      return;
    }
    if (raw == null) {
      final links = LinkRepair.extractLinks(text);
      if (links.length > 1) {
        await _chooseLink(links);
        return;
      }
    }
    setState(() {
      _busy = true;
      _error = null;
      _status = null;
    });
    String? message;
    try {
      message = await StreamOpener.openRaw(
        context,
        text,
        extraHeaders: headers,
        title: title,
        onStatus: (st) {
          if (mounted) setState(() => _status = st);
        },
      );
    } on Object catch (_) {
      message = s.t('errOffline');
    }
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = null;
      _error = message;
    });
    unawaited(_loadRecent());
    // A channel picture from the web arrives a moment later.
    unawaited(
      Future<void>.delayed(const Duration(seconds: 4), () {
        if (mounted) unawaited(_loadRecent());
      }),
    );
  }

  Future<void> _chooseLink(List<String> links) async {
    final s = StreamingStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheet).size.height * 0.75,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                child: Text(
                  s.f('linksFound', {'n': '${links.length}'}),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: Text(
                  s.t('chooseLink'),
                  style: TextStyle(color: cs.onSurfaceVariant),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    Navigator.of(sheet).pop();
                    _openAsList(links);
                  },
                  icon: const Icon(Icons.format_list_bulleted_rounded),
                  label: Text(s.t('openAsList')),
                ),
              ),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: links.length,
                  itemBuilder: (context, i) {
                    final r = LinkRepair.repair(links[i]);
                    final kind = r.ok ? r.source!.kind : StreamKind.unknown;
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: _kindColor(
                          kind,
                        ).withValues(alpha: 0.15),
                        child: Icon(
                          _kindIcon(kind),
                          color: _kindColor(kind),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        r.ok
                            ? (r.source!.title.isEmpty
                                  ? r.source!.host
                                  : r.source!.title)
                            : links[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        links[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        Navigator.of(sheet).pop();
                        unawaited(_play(links[i]));
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openAsList(List<String> links) {
    if (!mounted) return;
    final s = StreamingStrings.of(context);
    final entries = <M3uEntry>[
      for (final l in links)
        () {
          final r = LinkRepair.repair(l);
          if (!r.ok) return M3uEntry(name: l, url: l);
          final src = r.source!;
          return M3uEntry(
            name: src.title.isEmpty ? src.host : src.title,
            url: l,
            group: _kindLabel(s, src.kind),
            headers: src.headers,
          );
        }(),
    ];
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            PlaylistScreen(title: s.t('channelList'), entries: entries),
      ),
    );
  }

  Future<void> _forget(String url) async {
    await StreamHistory.remove(url);
    if (mounted)
      setState(() => _recent = _recent.where((e) => e.url != url).toList());
  }

  Future<void> _clearAll() async {
    await StreamHistory.clear();
    if (mounted) setState(() => _recent = const <StreamEntry>[]);
  }

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    final cs = Theme.of(context).colorScheme;
    final det = _detected;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        // ---- hero
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [cs.primary, cs.secondary],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.cell_tower_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.t('title'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      s.t('netSub'),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: 13.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // ---- input
        TextField(
          controller: _controller,
          minLines: 1,
          maxLines: 3,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.go,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: _onChanged,
          onSubmitted: (_) => unawaited(_play()),
          decoration: InputDecoration(
            hintText: s.t('hint'),
            filled: true,
            fillColor: cs.surfaceContainerHighest,
            prefixIcon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                det == null ? Icons.link_rounded : _kindIcon(det.kind),
                key: ValueKey<StreamKind?>(det?.kind),
                color: det == null ? null : _kindColor(det.kind),
              ),
            ),
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: _clear,
                  ),
            contentPadding: const EdgeInsets.symmetric(
              vertical: 16,
              horizontal: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: det == null
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 10, left: 4),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _kindColor(det.kind).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _kindIcon(det.kind),
                              size: 16,
                              color: _kindColor(det.kind),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _kindLabel(s, det.kind),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                                color: _kindColor(det.kind),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          det.m3uText
                              ? s.f('channelsCount', {'n': '${det.count}'})
                              : (det.count > 1
                                    ? s.f('linksFound', {'n': '${det.count}'})
                                    : det.host),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: cs.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: 12),
        // ---- buttons
        Row(
          children: [
            FilledButton.tonalIcon(
              onPressed: _busy ? null : () => unawaited(_paste()),
              icon: const Icon(Icons.content_paste_rounded),
              label: Text(s.t('paste')),
              style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FilledButton.icon(
                onPressed: _busy ? null : () => unawaited(_play()),
                icon: _busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.4,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.play_arrow_rounded, size: 26),
                label: Text(
                  s.t('play'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
              ),
            ),
          ],
        ),
        if (_busy && _status != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    _status!,
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.errorContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: cs.onErrorContainer,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _error!,
                      style: TextStyle(color: cs.onErrorContainer, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 22),
        // ---- what can I paste
        Text(
          s.t('canPaste'),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        Text(
          s.t('pasteTip'),
          style: TextStyle(color: cs.onSurfaceVariant, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _TypeChip(
              icon: Icons.smart_display_rounded,
              color: _kindColor(StreamKind.youtube),
              label: s.t('chipYoutube'),
            ),
            _TypeChip(
              icon: Icons.sensors_rounded,
              color: _kindColor(StreamKind.hls),
              label: s.t('chipHls'),
            ),
            _TypeChip(
              icon: Icons.slow_motion_video_rounded,
              color: _kindColor(StreamKind.dash),
              label: s.t('chipDash'),
            ),
            _TypeChip(
              icon: Icons.movie_outlined,
              color: _kindColor(StreamKind.http),
              label: s.t('chipFiles'),
            ),
            _TypeChip(
              icon: Icons.format_list_bulleted_rounded,
              color: _kindColor(StreamKind.playlist),
              label: s.t('chipLists'),
            ),
            _TypeChip(
              icon: Icons.videocam_outlined,
              color: _kindColor(StreamKind.rtsp),
              label: s.t('chipRtsp'),
            ),
            _TypeChip(
              icon: Icons.settings_input_antenna_rounded,
              color: _kindColor(StreamKind.rtmp),
              label: s.t('chipRtmp'),
            ),
            _TypeChip(
              icon: Icons.router_outlined,
              color: _kindColor(StreamKind.udp),
              label: s.t('chipUdp'),
            ),
            _TypeChip(
              icon: Icons.cloud_outlined,
              color: const Color(0xFF0EA5E9),
              label: s.t('chipCloud'),
            ),
          ],
        ),
        const SizedBox(height: 26),
        // ---- recent
        Row(
          children: [
            Expanded(
              child: Text(
                s.t('recentTitle'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (_recent.isNotEmpty)
              TextButton(
                onPressed: () => unawaited(_clearAll()),
                child: Text(s.t('clear')),
              ),
          ],
        ),
        const SizedBox(height: 6),
        if (_recent.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(Icons.history_rounded, color: cs.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.t('recentEmpty'),
                    style: TextStyle(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          )
        else
          for (final e in _recent) _recentTile(e, s, cs),
      ],
    );
  }

  Future<void> _rename(StreamEntry e, StreamingStrings s) async {
    final ctl = TextEditingController(text: e.name);
    final String? v = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(s.t('renameTitle')),
        content: TextField(
          controller: ctl,
          autofocus: true,
          maxLength: 60,
          textInputAction: TextInputAction.done,
          onSubmitted: (String x) => Navigator.of(ctx).pop(x),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.t('cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctl.text),
            child: Text(s.t('save')),
          ),
        ],
      ),
    );
    ctl.dispose();
    if (v == null || v.trim().isEmpty) return;
    await StreamHistory.rename(e.url, v);
    await _loadRecent();
  }

  Widget _recentTile(StreamEntry e, StreamingStrings s, ColorScheme cs) {
    final String url = e.url;
    final r = LinkRepair.repair(url);
    final kind = r.ok ? r.source!.kind : StreamKind.unknown;
    final host = r.ok ? r.source!.host : url;
    final Widget thumb = ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 72,
        height: 48,
        child: e.thumbPath != null
            ? Image.file(
                File(e.thumbPath!),
                fit: BoxFit.cover,
                gaplessPlayback: true,
                errorBuilder: (_, __, ___) => _thumbPlaceholder(kind),
              )
            : _thumbPlaceholder(kind),
      ),
    );
    return Dismissible(
      key: ValueKey<String>(url),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 8),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: cs.errorContainer,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Icon(Icons.delete_outline_rounded, color: cs.onErrorContainer),
      ),
      onDismissed: (_) => unawaited(_forget(url)),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            leading: thumb,
            title: Text(
              e.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              '${_kindLabel(s, kind)} · $host',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: Icon(Icons.play_circle_fill_rounded, color: cs.primary),
            onTap: _busy
                ? null
                : () => unawaited(_play(url, e.headers, e.name)),
            onLongPress: () => unawaited(_rename(e, s)),
          ),
        ),
      ),
    );
  }

  Widget _thumbPlaceholder(StreamKind kind) => ColoredBox(
    color: _kindColor(kind).withValues(alpha: 0.15),
    child: Icon(_kindIcon(kind), color: _kindColor(kind), size: 22),
  );
}

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.icon,
    required this.color,
    required this.label,
  });
  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 7, 12, 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
