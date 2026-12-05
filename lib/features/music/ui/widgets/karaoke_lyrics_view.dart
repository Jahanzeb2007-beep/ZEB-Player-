// =============================================================================
// ZEB Music Module — Karaoke-style live lyrics
// * Active line is centred automatically and "sung" with a left-to-right
//   (right-to-left for Urdu/Arabic) colour sweep.
// * Uses Enhanced-LRC word timings when present, otherwise sweeps across the
//   line's own duration.
// * Tap a line to seek. Manual scrolling pauses auto-follow for a few seconds.
// =============================================================================

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import '../../controller/music_player_controller.dart';
import '../../domain/services/lrc_parser.dart';

class KaraokeLyricsView extends StatefulWidget {
  final MusicPlayerController player;
  final String rawLyrics;

  const KaraokeLyricsView({
    super.key,
    required this.player,
    required this.rawLyrics,
  });

  @override
  State<KaraokeLyricsView> createState() => _KaraokeLyricsViewState();
}

class _KaraokeLyricsViewState extends State<KaraokeLyricsView> {
  late LyricsDocument _doc;
  List<GlobalKey> _keys = <GlobalKey>[];
  final ScrollController _scroll = ScrollController();

  bool _karaoke = true;
  double _fontScale = 1.0;
  int _lastActive = -2;
  DateTime _manualUntil = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _rebuildDoc();
  }

  @override
  void didUpdateWidget(covariant KaraokeLyricsView old) {
    super.didUpdateWidget(old);
    if (old.rawLyrics != widget.rawLyrics) {
      _lastActive = -2;
      _rebuildDoc();
      if (_scroll.hasClients) _scroll.jumpTo(0);
    }
  }

  void _rebuildDoc() {
    _doc = LrcParser.parse(widget.rawLyrics);
    _keys = List<GlobalKey>.generate(_doc.lines.length, (_) => GlobalKey());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _followActive(int active, {bool retry = true}) {
    if (active < 0 || active >= _keys.length) return;
    if (DateTime.now().isBefore(_manualUntil)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final BuildContext? ctx = _keys[active].currentContext;
      if (ctx == null) {
        // Target line is not built yet (long lyrics / big seek): jump close to
        // it first, then centre it precisely on the next frame.
        if (retry && _scroll.hasClients && _keys.isNotEmpty) {
          final double max = _scroll.position.maxScrollExtent;
          _scroll.jumpTo((active / _keys.length * max).clamp(0.0, max));
          _followActive(active, retry: false);
        }
        return;
      }
      unawaited(
        Scrollable.ensureVisible(
          ctx,
          alignment: 0.38,
          duration: const Duration(milliseconds: 380),
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final bool synced = _doc.isSynced;

    return Column(
      children: <Widget>[
        if (synced)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: <Widget>[
                FilterChip(
                  avatar: const Icon(Icons.mic_external_on_rounded, size: 18),
                  label: const Text('Karaoke'),
                  selected: _karaoke,
                  onSelected: (bool v) => setState(() => _karaoke = v),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Smaller text',
                  icon: const Icon(Icons.text_decrease_rounded),
                  onPressed: _fontScale <= 0.8
                      ? null
                      : () => setState(() => _fontScale -= 0.1),
                ),
                IconButton(
                  tooltip: 'Larger text',
                  icon: const Icon(Icons.text_increase_rounded),
                  onPressed: _fontScale >= 1.5
                      ? null
                      : () => setState(() => _fontScale += 0.1),
                ),
              ],
            ),
          ),
        Expanded(
          child: NotificationListener<UserScrollNotification>(
            onNotification: (UserScrollNotification n) {
              if (n.direction != ScrollDirection.idle) {
                _manualUntil = DateTime.now().add(const Duration(seconds: 4));
              }
              return false;
            },
            child: ListenableBuilder(
              listenable: widget.player,
              builder: (BuildContext context, _) {
                final int posMs = widget.player.position.inMilliseconds;
                final int activeIdx = _doc.activeLineIndex(
                  widget.player.position,
                );
                if (activeIdx != _lastActive) {
                  _lastActive = activeIdx;
                  _followActive(activeIdx);
                }
                return ListView.builder(
                  controller: _scroll,
                  padding: EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: MediaQuery.sizeOf(context).height * 0.18,
                  ),
                  itemCount: _doc.lines.length,
                  itemBuilder: (BuildContext context, int i) => KeyedSubtree(
                    key: _keys[i],
                    child: _buildLine(context, cs, i, activeIdx, posMs),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  int? _nextStartMs(int i) {
    for (int j = i + 1; j < _doc.lines.length; j++) {
      final Duration? t = _doc.lines[j].timestamp;
      if (t != null) return t.inMilliseconds;
    }
    return null;
  }

  Widget _buildLine(
    BuildContext context,
    ColorScheme cs,
    int i,
    int activeIdx,
    int posMs,
  ) {
    final LyricLine line = _doc.lines[i];
    final bool isActive = i == activeIdx;
    final bool isPast = activeIdx >= 0 && i < activeIdx;
    final TextStyle base = Theme.of(context).textTheme.titleMedium!;
    final double size = (isActive ? 24.0 : 18.0) * _fontScale;
    final String shown = line.text.isEmpty ? '♪' : line.text;

    final Color dim = cs.onSurface.withValues(alpha: isPast ? 0.38 : 0.55);

    Widget text;
    if (isActive && _karaoke && line.timestamp != null) {
      // Line timestamps are stored without the [offset:] tag, so shift the
      // playback position instead (same rule activeLineIndex uses).
      final double target = line.karaokeProgress(
        posMs - _doc.offsetMs,
        _nextStartMs(i),
      );
      text = TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: target, end: target),
        duration: const Duration(milliseconds: 260),
        curve: Curves.linear,
        builder: (BuildContext context, double p, Widget? _) {
          final bool rtl = line.isRtl;
          return ShaderMask(
            blendMode: BlendMode.srcIn,
            shaderCallback: (Rect r) => LinearGradient(
              begin: rtl ? Alignment.centerRight : Alignment.centerLeft,
              end: rtl ? Alignment.centerLeft : Alignment.centerRight,
              colors: <Color>[cs.primary, cs.primary, dim, dim],
              stops: <double>[0.0, p, p + 0.0001 > 1 ? 1.0 : p + 0.0001, 1.0],
            ).createShader(r),
            child: Text(
              shown,
              textAlign: TextAlign.center,
              style: base.copyWith(
                fontSize: size,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          );
        },
      );
    } else {
      text = AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 220),
        style: base.copyWith(
          fontSize: size,
          fontWeight: isActive ? FontWeight.w800 : FontWeight.w400,
          color: isActive ? cs.primary : dim,
        ),
        textAlign: TextAlign.center,
        child: Text(shown, textAlign: TextAlign.center),
      );
    }

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: line.timestamp != null
          ? () => widget.player.seek(
              line.timestamp! + Duration(milliseconds: _doc.offsetMs),
            )
          : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Directionality(
          textDirection: line.isRtl ? TextDirection.rtl : TextDirection.ltr,
          child: Center(child: text),
        ),
      ),
    );
  }
}
