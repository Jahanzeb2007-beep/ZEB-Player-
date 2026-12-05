import 'dart:async';

import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

import '../../core/theme/zeb_theme.dart';
import '../streaming/streaming_strings.dart';
import 'live_channel.dart';
import 'live_service.dart';
import 'live_widgets.dart';
import 'player_error_panel.dart';

/// Plays a live channel in YouTube's own official player, wrapped in ZEB's own look:
/// dark screen, LIVE tag, flag, category logo, favourite heart and more channels below.
/// ZEB never extracts or downloads the stream, which keeps this within YouTube's terms.
class LivePlayerPage extends StatefulWidget {
  const LivePlayerPage({
    super.key,
    required this.channel,
    this.related = const <LiveChannel>[],
    this.hub,
  });

  final LiveChannel channel;

  /// Other live channels shown under the player (same category first).
  final List<LiveChannel> related;

  /// Gives the favourite heart. Optional.
  final LiveController? hub;

  @override
  State<LivePlayerPage> createState() => _LivePlayerPageState();
}

class _LivePlayerPageState extends State<LivePlayerPage> {
  static final ValueNotifier<int> _idle = ValueNotifier<int>(0);
  late final YoutubePlayerController _controller;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController.fromVideoId(
      videoId: widget.channel.videoId,
      // The video is only loaded here. ZebPlayerFrame starts it once the player is really
      // visible (and never for kids content: the person taps play).
      autoPlay: false,
      params: const YoutubePlayerParams(
        showFullscreenButton: true,
        strictRelatedVideos: true,
        showControls: true,
      ),
    );
  }

  @override
  void dispose() {
    unawaited(_controller.close());
    super.dispose();
  }

  /// The channel the "Next live channel" button plays (null when there is no other one).
  LiveChannel? get _next {
    final c = widget.channel;
    for (final e in widget.related) {
      if (e.id != c.id) return e;
    }
    return null;
  }

  void _switchTo(LiveChannel other) {
    final hub = widget.hub;
    if (hub != null) unawaited(hub.markWatched(other));
    final rest = <LiveChannel>[
      widget.channel,
      ...widget.related.where((e) => e.id != other.id),
    ];
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => LivePlayerPage(channel: other, related: rest, hub: hub),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = StreamingStrings.of(context);
    final c = widget.channel;
    final hub = widget.hub;
    return Theme(
      data: ZebTheme.dark(),
      child: Builder(
        builder: (context) {
          final cs = Theme.of(context).colorScheme;
          return YoutubePlayerScaffold(
            controller: _controller,
            builder: (context, player) => Scaffold(
              backgroundColor: cs.surface,
              appBar: AppBar(
                titleSpacing: 0,
                title: Row(
                  children: [
                    Flexible(
                      child: Text(
                        c.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    LivePill(label: s.t('liveBadge')),
                  ],
                ),
              ),
              body: ListenableBuilder(
                listenable: hub ?? _idle,
                builder: (context, _) {
                  final isFav = hub?.isFavorite(c) ?? false;
                  final sameCategory = widget.related
                      .where((e) => e.categoryKey == c.categoryKey)
                      .toList();
                  final sameCountry = widget.related
                      .where(
                        (e) =>
                            e.countryKey == c.countryKey &&
                            e.categoryKey != c.categoryKey,
                      )
                      .toList();
                  return ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      PlayerErrorGuard(
                        controller: _controller,
                        player: player,
                        videoId: c.videoId,
                        autoStart: !c.treatAsKids,
                        onNext: _next == null ? null : () => _switchTo(_next!),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 8, 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ChannelAvatar(channel: c, size: 46),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          c.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 19,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                      if (c.verified) ...[
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.verified,
                                          size: 18,
                                          color: cs.primary,
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  if (c.subscribers > 0)
                                    Text(
                                      s.f('subs', {
                                        'n': compactCount(c.subscribers),
                                      }),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (hub != null)
                              IconButton(
                                tooltip: s.t(isFav ? 'removeFav' : 'addFav'),
                                onPressed: () =>
                                    unawaited(hub.toggleFavorite(c)),
                                icon: Icon(
                                  isFav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: isFav
                                      ? const Color(0xFFFF5A7A)
                                      : cs.onSurface,
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 16, 18),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InfoChip(
                              leading: Text(
                                c.flag,
                                style: const TextStyle(fontSize: 16),
                              ),
                              label: c.countryName,
                            ),
                            _InfoChip(
                              leading: CategoryBadge(
                                category: c.category,
                                size: 20,
                              ),
                              label: c.category.name,
                            ),
                            if (c.language.isNotEmpty)
                              _InfoChip(
                                leading: const Icon(Icons.translate, size: 16),
                                label: c.language,
                              ),
                          ],
                        ),
                      ),
                      if (sameCategory.isNotEmpty)
                        _Rail(
                          title: s.f('moreIn', {'x': c.category.name}),
                          items: sameCategory,
                          strings: s,
                          hub: hub,
                          onOpen: _switchTo,
                        ),
                      if (sameCountry.isNotEmpty)
                        _Rail(
                          title: s.f('moreFrom', {'x': c.countryName}),
                          items: sameCountry,
                          strings: s,
                          hub: hub,
                          onOpen: _switchTo,
                        ),
                      const SizedBox(height: 24),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.leading, required this.label});
  final Widget leading;
  final String label;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 6, 12, 6),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          leading,
          const SizedBox(width: 7),
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _Rail extends StatelessWidget {
  const _Rail({
    required this.title,
    required this.items,
    required this.strings,
    required this.hub,
    required this.onOpen,
  });
  final String title;
  final List<LiveChannel> items;
  final StreamingStrings strings;
  final LiveController? hub;
  final void Function(LiveChannel) onOpen;

  static const double cardWidth = 210;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RailHeader(title: title, count: items.length),
          SizedBox(
            height: cardWidth * 9 / 16 + LiveChannelCard.textHeight + 4,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: items.length,
              separatorBuilder: (context, i) => const SizedBox(width: 12),
              itemBuilder: (context, i) {
                final c = items[i];
                return SizedBox(
                  width: cardWidth,
                  child: LiveChannelCard(
                    channel: c,
                    strings: strings,
                    isFavorite: hub?.isFavorite(c) ?? false,
                    onTap: () => onOpen(c),
                    onFavorite: () {
                      final h = hub;
                      if (h != null) unawaited(h.toggleFavorite(c));
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
