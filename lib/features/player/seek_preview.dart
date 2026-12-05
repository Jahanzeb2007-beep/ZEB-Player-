import 'dart:async';
import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../engines/player_engine.dart' show ChapterInfo;
import 'chapter_tools.dart';

/// Pictures from inside a video, made by the phone's own 'thumb' call (no internet).
/// Shared by the seek bar bubble and the chapter list. Newest 80 pictures are kept.
class FrameCache {
  FrameCache._();
  static const MethodChannel _channel = MethodChannel('zeb/media');
  static final LinkedHashMap<String, Uint8List> _mem =
      LinkedHashMap<String, Uint8List>();

  static String key(String uri, int bucket) => '$uri|$bucket';

  static Uint8List? peek(String uri, int bucket) {
    final String k = key(uri, bucket);
    final Uint8List? v = _mem.remove(k);
    if (v != null) _mem[k] = v; // most recently used goes last
    return v;
  }

  /// The picture near [ms] (bucket = 2 s). Null when the phone cannot make one.
  static Future<Uint8List?> frame(
    String uri,
    int ms, {
    int w = 240,
    int h = 135,
  }) async {
    final int bucket = ms ~/ 2000;
    final Uint8List? hit = peek(uri, bucket);
    if (hit != null) return hit;
    try {
      final int at = bucket * 2000;
      final Uint8List? bytes = await _channel.invokeMethod<Uint8List>(
        'thumb',
        <String, Object>{'uri': uri, 'w': w, 'h': h, 'timeMs': at < 1 ? 1 : at},
      );
      if (bytes == null || bytes.isEmpty) return null;
      _mem[key(uri, bucket)] = bytes;
      while (_mem.length > 80) {
        _mem.remove(_mem.keys.first);
      }
      return bytes;
    } on Object catch (_) {
      return null;
    }
  }

  /// The closest picture already made for this video, or null.
  static Uint8List? nearest(String uri, int ms) {
    final int want = ms ~/ 2000;
    final String prefix = '$uri|';
    int best = -1;
    int bestGap = 1 << 30;
    for (final String k in _mem.keys) {
      if (!k.startsWith(prefix)) continue;
      final int? b = int.tryParse(k.substring(prefix.length));
      if (b == null) continue;
      final int gap = (b - want).abs();
      if (gap < bestGap) {
        bestGap = gap;
        best = b;
      }
    }
    return best < 0 ? null : _mem[key(uri, best)];
  }
}

/// The seek bar with a small picture of the movie above your finger while you drag.
/// Beyond a plain preview it also shows how far you are jumping (+1:20 / -0:45), the
/// name of the chapter you are over, thin marks where chapters start, and a light tick
/// when you cross a chapter. About 24 pictures are made quietly in the background a few
/// seconds after the movie starts, so the bubble is rarely empty.
class SeekPreviewSlider extends StatefulWidget {
  const SeekPreviewSlider({
    super.key,
    required this.uri,
    required this.max,
    required this.value,
    required this.onChanged,
    this.chapters = const <ChapterInfo>[],
  });

  final String uri;
  final double max; // milliseconds
  final double value; // milliseconds
  final ValueChanged<double>? onChanged;
  final List<ChapterInfo> chapters;

  @override
  State<SeekPreviewSlider> createState() => _SeekPreviewSliderState();
}

class _SeekPreviewSliderState extends State<SeekPreviewSlider> {
  static const double _bubbleW = 176;
  static const double _sidePad =
      22; // the slider track starts a little inside the widget
  static final Set<String> _prefetched = <String>{};

  bool _drag = false;
  double _dragValue = 0;
  double _startValue = 0;
  int _lastChapter = -1;
  Uint8List? _img;
  Timer? _debounce;
  Timer? _prefetchTimer;
  int _request = 0;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    _prefetchTimer = Timer(const Duration(seconds: 4), _prefetch);
  }

  @override
  void dispose() {
    _gone = true;
    _debounce?.cancel();
    _prefetchTimer?.cancel();
    super.dispose();
  }

  /// Quietly makes ~24 evenly spaced pictures, one at a time, once per movie.
  Future<void> _prefetch() async {
    final double total = widget.max;
    if (_gone || total < 60000) return;
    final String id = '${widget.uri}|${total.round()}';
    if (!_prefetched.add(id)) return;
    bool finished = true;
    for (int i = 1; i < 24; i++) {
      if (_gone) {
        finished = false;
        break;
      }
      if (_drag) {
        await Future<void>.delayed(const Duration(seconds: 1));
        i--;
        continue;
      }
      await FrameCache.frame(widget.uri, (total * i / 24).round());
      await Future<void>.delayed(const Duration(milliseconds: 120));
    }
    if (!finished) _prefetched.remove(id); // can start again next time
  }

  void _schedule(double v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), () => _fetch(v));
  }

  Future<void> _fetch(double v) async {
    final int id = ++_request;
    final Uint8List? bytes = await FrameCache.frame(widget.uri, v.round());
    if (bytes == null) return;
    if (mounted && _drag && id == _request) setState(() => _img = bytes);
  }

  static String _fmt(double ms) {
    final int s = (ms.abs() / 1000).floor();
    String two(int n) => n.toString().padLeft(2, '0');
    final int h = s ~/ 3600;
    return '${h > 0 ? '$h:' : ''}${two((s ~/ 60) % 60)}:${two(s % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final double max = widget.max > 0 ? widget.max : 1;
    final double shown = (_drag ? _dragValue : widget.value).clamp(0.0, max);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints box) {
        final double w = box.maxWidth;
        final double frac = shown / max;
        final double cx = _sidePad + frac * (w - 2 * _sidePad);
        final double left = (cx - _bubbleW / 2).clamp(
          0.0,
          (w - _bubbleW).clamp(0.0, double.infinity),
        );
        final int ci = chapterIndexAt(
          widget.chapters,
          Duration(milliseconds: shown.round()),
        );
        final String chapter = ci >= 0 ? widget.chapters[ci].title : '';
        final double delta = shown - _startValue;
        final Uint8List? pic =
            _img ??
            (_drag ? FrameCache.nearest(widget.uri, shown.round()) : null);
        return Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: <Widget>[
            if (widget.chapters.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _ChapterMarks(
                      <double>[
                        for (final ChapterInfo c in widget.chapters)
                          if (c.start.inMilliseconds > 0)
                            c.start.inMilliseconds / max,
                      ],
                      _sidePad,
                      Colors.white70,
                    ),
                  ),
                ),
              ),
            Slider(
              max: max,
              value: shown,
              onChangeStart: widget.onChanged == null
                  ? null
                  : (double v) => setState(() {
                      _drag = true;
                      _dragValue = v;
                      _startValue = widget.value;
                      _lastChapter = chapterIndexAt(
                        widget.chapters,
                        Duration(milliseconds: v.round()),
                      );
                    }),
              onChanged: widget.onChanged == null
                  ? null
                  : (double v) {
                      widget.onChanged!(v);
                      final int now = chapterIndexAt(
                        widget.chapters,
                        Duration(milliseconds: v.round()),
                      );
                      if (now != _lastChapter) {
                        _lastChapter = now;
                        unawaited(
                          HapticFeedback.selectionClick(),
                        ); // a light tick when you cross a chapter
                      }
                      setState(() {
                        _dragValue = v;
                        _img = null;
                      });
                      _schedule(v);
                    },
              onChangeEnd: widget.onChanged == null
                  ? null
                  : (double v) {
                      _debounce?.cancel();
                      setState(() {
                        _drag = false;
                        _img = null;
                      });
                    },
            ),
            if (_drag)
              Positioned(
                left: left,
                bottom: 40,
                width: _bubbleW,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: AspectRatio(
                            aspectRatio: 16 / 9,
                            child: pic != null
                                ? Image.memory(
                                    pic,
                                    fit: BoxFit.cover,
                                    gaplessPlayback: true,
                                  )
                                : const ColoredBox(
                                    color: Colors.black54,
                                    child: Center(
                                      child: Icon(
                                        Icons.movie_outlined,
                                        color: Colors.white38,
                                      ),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_fmt(shown)}   ${delta >= 0 ? '+' : '-'}${_fmt(delta)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (chapter.isNotEmpty)
                          Text(
                            chapter,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 11,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A small picture of the movie at [ms], for the chapter list.
class ChapterThumb extends StatelessWidget {
  const ChapterThumb({super.key, required this.uri, required this.ms});
  final String uri;
  final int ms;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 80,
      height: 45,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: FutureBuilder<Uint8List?>(
          future: FrameCache.frame(uri, ms < 1000 ? 1000 : ms, w: 160, h: 90),
          builder: (BuildContext context, AsyncSnapshot<Uint8List?> snap) {
            final Uint8List? b = snap.data;
            return b != null
                ? Image.memory(b, fit: BoxFit.cover, gaplessPlayback: true)
                : const ColoredBox(
                    color: Colors.black26,
                    child: Icon(
                      Icons.movie_outlined,
                      size: 18,
                      color: Colors.white38,
                    ),
                  );
          },
        ),
      ),
    );
  }
}

class _ChapterMarks extends CustomPainter {
  _ChapterMarks(this.fractions, this.pad, this.color);
  final List<double> fractions;
  final double pad;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = 2;
    final double mid = size.height / 2;
    for (final double f in fractions) {
      if (f <= 0 || f >= 1) continue;
      final double x = pad + f * (size.width - 2 * pad);
      canvas.drawLine(Offset(x, mid - 7), Offset(x, mid + 7), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChapterMarks old) =>
      old.fractions.length != fractions.length || old.pad != pad;
}
