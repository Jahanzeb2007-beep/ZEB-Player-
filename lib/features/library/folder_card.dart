import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../engines/player_engine.dart';
import 'video_thumb.dart';

/// A friendly "real folder" card: a coloured folder with a tab, the picture of a video from
/// inside it peeking out, the folder name and how many videos it holds. The colour comes from
/// the folder name, so every folder keeps its own colour. Works in light and dark mode.
/// Only ONE picture per folder is made (through the same slow, limited queue as the video list),
/// so a library with hundreds of folders still scrolls smoothly.
class FolderCard extends StatefulWidget {
  const FolderCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.cover,
    required this.count,
    required this.onTap,
  });

  final String name, subtitle;
  final Video cover;
  final int count;
  final VoidCallback onTap;

  /// One of eight pleasant hues, always the same for the same name.
  static double hueFor(String name) {
    var h = 0;
    for (final c in name.codeUnits) {
      h = (h * 31 + c) & 0x7fffffff;
    }
    const hues = <double>[28, 8, 330, 275, 225, 190, 150, 45];
    return hues[h % hues.length];
  }

  @override
  State<FolderCard> createState() => _FolderCardState();
}

class _FolderCardState extends State<FolderCard> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = ThumbLoader.cached(widget.cover.uri);
    if (_bytes == null) unawaited(_fetch());
  }

  @override
  void didUpdateWidget(FolderCard old) {
    super.didUpdateWidget(old);
    if (old.cover.uri != widget.cover.uri) {
      _bytes = ThumbLoader.cached(widget.cover.uri);
      if (_bytes == null) unawaited(_fetch());
    }
  }

  Future<void> _fetch() async {
    final uri = widget.cover.uri;
    final b = await ThumbLoader.load(uri);
    if (!mounted || widget.cover.uri != uri || b == null) return;
    setState(() => _bytes = b);
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final hue = FolderCard.hueFor(widget.name);
    final top = HSLColor.fromAHSL(1, hue, 0.62, dark ? 0.46 : 0.58).toColor();
    final bottom = HSLColor.fromAHSL(
      1,
      hue,
      0.66,
      dark ? 0.32 : 0.44,
    ).toColor();
    final tab = HSLColor.fromAHSL(1, hue, 0.6, dark ? 0.38 : 0.5).toColor();

    return Semantics(
      button: true,
      label: '${widget.name}, ${widget.subtitle}',
      child: Stack(
        children: [
          // Folder tab (the little ear at the top left).
          Positioned(
            left: 0,
            top: 0,
            width: 74,
            height: 26,
            child: Container(
              decoration: BoxDecoration(
                color: tab,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(16),
                ),
              ),
            ),
          ),
          // Folder body.
          Positioned.fill(
            top: 14,
            child: Material(
              color: Colors.transparent,
              elevation: 3,
              shadowColor: bottom.withValues(alpha: 0.5),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(6),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
              child: Ink(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [top, bottom],
                  ),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(6),
                    topRight: Radius.circular(20),
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: widget.onTap,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The picture "inside" the folder.
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        Colors.black.withValues(alpha: 0.18),
                                        Colors.black.withValues(alpha: 0.38),
                                      ],
                                    ),
                                  ),
                                  child: const Center(
                                    child: Icon(
                                      Icons.play_circle_outline_rounded,
                                      color: Colors.white54,
                                      size: 34,
                                    ),
                                  ),
                                ),
                                if (_bytes != null)
                                  Image.memory(
                                    _bytes!,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                    cacheWidth: 360,
                                  ),
                                // Soft shade at the bottom so the badge is always readable.
                                Positioned(
                                  left: 0,
                                  right: 0,
                                  bottom: 0,
                                  height: 34,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          Colors.black.withValues(alpha: 0.45),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  right: 6,
                                  bottom: 5,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: 0.62,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.video_library_rounded,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '${widget.count}',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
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
                        const SizedBox(height: 8),
                        Text(
                          widget.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          widget.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
