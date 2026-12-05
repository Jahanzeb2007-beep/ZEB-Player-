import 'package:flutter/material.dart';

import '../streaming/streaming_strings.dart';
import 'live_channel.dart';
import 'live_geo.dart';

/// 1200 -> "1.2K", 2500000 -> "2.5M".
String compactCount(int n) {
  String fmt(double v, String unit) {
    final s = v >= 10 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
    return '${s.endsWith('.0') ? s.substring(0, s.length - 2) : s}$unit';
  }

  if (n >= 1000000000) return fmt(n / 1000000000, 'B');
  if (n >= 1000000) return fmt(n / 1000000, 'M');
  if (n >= 1000) return fmt(n / 1000, 'K');
  return '$n';
}

/// The red "LIVE" tag.
class LivePill extends StatelessWidget {
  const LivePill({super.key, required this.label, this.big = false});
  final String label;
  final bool big;

  @override
  Widget build(BuildContext context) {
    final double size = big ? 13 : 10.5;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: big ? 10 : 7,
        vertical: big ? 5 : 3,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: big ? 7 : 6,
            height: big ? 7 : 6,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: big ? 6 : 5),
          Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: size,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// A round "logo" of a category: its icon on its own colour.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.category, this.size = 24});
  final CategoryInfo category;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: category.color, shape: BoxShape.circle),
      child: Icon(category.icon, size: size * 0.58, color: Colors.white),
    );
  }
}

/// The channel's own logo if the JSON has one, otherwise its first letter on the category colour.
class ChannelAvatar extends StatelessWidget {
  const ChannelAvatar({super.key, required this.channel, this.size = 30});
  final LiveChannel channel;
  final double size;

  @override
  Widget build(BuildContext context) {
    final cat = channel.category;
    final letter = channel.name.trim().isEmpty
        ? '?'
        : String.fromCharCode(channel.name.trim().runes.first).toUpperCase();
    final fallback = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: cat.color, shape: BoxShape.circle),
      child: Text(
        letter,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.46,
        ),
      ),
    );
    if (channel.logo.isEmpty) return fallback;
    return ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          channel.logo,
          fit: BoxFit.cover,
          cacheWidth: (size * 3).round(),
          errorBuilder: (context, error, stack) => fallback,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : fallback,
        ),
      ),
    );
  }
}

/// YouTube's live preview picture of the stream. Falls back to the normal thumbnail, and
/// then to a colour with the category icon, so a card never looks broken.
class ChannelThumb extends StatefulWidget {
  const ChannelThumb({super.key, required this.channel, this.cacheWidth = 520});
  final LiveChannel channel;
  final int cacheWidth;

  @override
  State<ChannelThumb> createState() => _ChannelThumbState();
}

class _ChannelThumbState extends State<ChannelThumb> {
  int _stage = 0; // 0 = live preview, 1 = normal thumbnail, 2 = colour only

  @override
  Widget build(BuildContext context) {
    final c = widget.channel;
    final cat = c.category;
    final background = DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            cat.color.withValues(alpha: 0.9),
            cat.color.withValues(alpha: 0.35),
          ],
        ),
      ),
      child: Center(
        child: Icon(
          cat.icon,
          size: 38,
          color: Colors.white.withValues(alpha: 0.75),
        ),
      ),
    );
    if (_stage > 1) return background;
    final url = _stage == 0 ? c.thumbnail : c.thumbnailFallback;
    final stage = _stage;
    return Stack(
      fit: StackFit.expand,
      children: [
        background,
        Image.network(
          url,
          key: ValueKey<String>(url),
          fit: BoxFit.cover,
          cacheWidth: widget.cacheWidth,
          gaplessPlayback: true,
          filterQuality: FilterQuality.low,
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded) return child;
            return AnimatedOpacity(
              opacity: frame == null ? 0 : 1,
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOut,
              child: child,
            );
          },
          errorBuilder: (context, error, stack) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && _stage == stage)
                setState(() => _stage = stage + 1);
            });
            return const SizedBox.shrink();
          },
        ),
      ],
    );
  }
}

/// One live channel: preview picture, LIVE tag, flag, category logo, favourite heart, name.
class LiveChannelCard extends StatelessWidget {
  const LiveChannelCard({
    super.key,
    required this.channel,
    required this.strings,
    required this.isFavorite,
    required this.onTap,
    required this.onFavorite,
  });

  final LiveChannel channel;
  final StreamingStrings strings;
  final bool isFavorite;
  final VoidCallback onTap;
  final VoidCallback onFavorite;

  /// Height of the name + details area under the picture.
  static const double textHeight = 64;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final c = channel;
    final details = c.subscribers > 0
        ? '${c.countryName} · ${compactCount(c.subscribers)}'
        : c.countryName;
    return Semantics(
      button: true,
      label: '${c.name}, ${c.countryName}, ${c.category.name}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ChannelThumb(channel: c),
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0x99000000)],
                              stops: [0.5, 1],
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        top: 8,
                        child: LivePill(label: strings.t('liveBadge')),
                      ),
                      Positioned(
                        right: 4,
                        top: 4,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onFavorite,
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Tooltip(
                              message: strings.t(
                                isFavorite ? 'removeFav' : 'addFav',
                              ),
                              child: Container(
                                width: 30,
                                height: 30,
                                decoration: const BoxDecoration(
                                  color: Color(0x66000000),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isFavorite
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 18,
                                  color: isFavorite
                                      ? const Color(0xFFFF5A7A)
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 8,
                        bottom: 8,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x66000000),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                c.flag,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                            const SizedBox(width: 6),
                            CategoryBadge(category: c.category, size: 24),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: textHeight,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(2, 10, 2, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ChannelAvatar(channel: c, size: 32),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    c.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                if (c.verified) ...[
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.verified,
                                    size: 14,
                                    color: cs.primary,
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              details,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A rounded filter button (country or category).
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.selected,
    required this.onTap,
    required this.label,
    this.leading,
    this.count,
  });
  final bool selected;
  final VoidCallback onTap;
  final String label;
  final Widget? leading;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fg = selected ? cs.onPrimary : cs.onSurface;
    return Material(
      color: selected ? cs.primary : cs.surfaceContainerHighest,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.fromLTRB(leading == null ? 14 : 8, 7, 12, 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 7)],
              Text(
                label,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: TextStyle(
                    color: fg.withValues(alpha: 0.7),
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// A grey pulsing placeholder card shown while the list is loading.
class SkeletonCard extends StatefulWidget {
  const SkeletonCard({super.key});

  @override
  State<SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final box = cs.onSurface.withValues(alpha: 0.09);
    return FadeTransition(
      opacity: Tween<double>(
        begin: 0.45,
        end: 1,
      ).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: box,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: box, shape: BoxShape.circle),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 11,
                      width: 110,
                      decoration: BoxDecoration(
                        color: box,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Container(
                      height: 9,
                      width: 70,
                      decoration: BoxDecoration(
                        color: box,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Title row above a horizontal row of cards.
class RailHeader extends StatelessWidget {
  const RailHeader({
    super.key,
    required this.title,
    this.leading,
    this.count,
    this.onMore,
    this.moreLabel = '',
  });
  final String title;
  final Widget? leading;
  final int? count;
  final VoidCallback? onMore;
  final String moreLabel;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 8, 8),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: cs.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: cs.primary,
                ),
              ),
            ),
          ],
          const Spacer(),
          if (onMore != null)
            TextButton(onPressed: onMore, child: Text(moreLabel)),
        ],
      ),
    );
  }
}
