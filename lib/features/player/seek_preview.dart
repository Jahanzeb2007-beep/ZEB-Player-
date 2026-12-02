import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../engines/player_engine.dart' show ChapterInfo;

/// The seek bar with a small picture of the movie above your finger while you drag,
/// plus thin marks where the chapters start. Pictures come from the phone's own
/// 'thumb' call (no internet). They are made at most one every 120 ms and remembered.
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
  static const MethodChannel _channel = MethodChannel('zeb/media');
  static const double _bubbleW = 168;
  static const double _sidePad = 22; // the slider track starts a little inside the widget
  static final LinkedHashMap<String, Uint8List> _cache = LinkedHashMap<String, Uint8List>();

  bool _drag = false;
  double _dragValue = 0;
  Uint8List? _img;
  Timer? _debounce;
  int _request = 0;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _schedule(double v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 120), () => _fetch(v));
  }

  Future<void> _fetch(double v) async {
    final int bucket = v.round() ~/ 2000; // one picture per 2 seconds is plenty
    final String key = '${widget.uri}|$bucket';
    final Uint8List? hit = _cache.remove(key);
    if (hit != null) {
      _cache[key] = hit; // most recently used goes last
      if (mounted && _drag) setState(() => _img = hit);
      return;
    }
    final int id = ++_request;
    Uint8List? bytes;
    try {
      final int at = bucket * 2000;
      bytes = await _channel.invokeMethod<Uint8List>('thumb', <String, Object>{
        'uri': widget.uri, 'w': 240, 'h': 135, 'timeMs': at < 1 ? 1 : at,
      });
    } catch (_) {
      bytes = null;
    }
    if (bytes == null || bytes.isEmpty) return;
    _cache[key] = bytes;
    while (_cache.length > 60) {
      _cache.remove(_cache.keys.first);
    }
    if (mounted && _drag && id == _request) setState(() => _img = bytes);
  }

  static String _fmt(double ms) {
    final int s = (ms / 1000).floor();
    String two(int n) => n.toString().padLeft(2, '0');
    final int h = s ~/ 3600;
    return '${h > 0 ? '$h:' : ''}${two((s ~/ 60) % 60)}:${two(s % 60)}';
  }

  String _chapterAt(double ms) {
    String name = '';
    for (final ChapterInfo c in widget.chapters) {
      if (c.start.inMilliseconds <= ms) {
        name = c.title;
      } else {
        break;
      }
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final double max = widget.max > 0 ? widget.max : 1;
    final double shown = (_drag ? _dragValue : widget.value).clamp(0.0, max);
    return LayoutBuilder(builder: (BuildContext context, BoxConstraints box) {
      final double w = box.maxWidth;
      final double frac = shown / max;
      final double cx = _sidePad + frac * (w - 2 * _sidePad);
      final double left = (cx - _bubbleW / 2).clamp(0.0, (w - _bubbleW).clamp(0.0, double.infinity));
      final String chapter = _chapterAt(shown);
      return Stack(clipBehavior: Clip.none, alignment: Alignment.center, children: <Widget>[
        if (widget.chapters.isNotEmpty)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _ChapterMarks(
                  <double>[for (final ChapterInfo c in widget.chapters) if (c.start.inMilliseconds > 0) c.start.inMilliseconds / max],
                  _sidePad,
                  Colors.white70,
                ),
              ),
            ),
          ),
        Slider(
          max: max,
          value: shown,
          onChangeStart: widget.onChanged == null ? null : (double v) => setState(() { _drag = true; _dragValue = v; }),
          onChanged: widget.onChanged == null
              ? null
              : (double v) {
                  widget.onChanged!(v);
                  setState(() => _dragValue = v);
                  _schedule(v);
                },
          onChangeEnd: widget.onChanged == null
              ? null
              : (double v) {
                  _debounce?.cancel();
                  setState(() { _drag = false; _img = null; });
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
                decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(8)),
                child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: AspectRatio(
                      aspectRatio: 16 / 9,
                      child: _img != null
                          ? Image.memory(_img!, fit: BoxFit.cover, gaplessPlayback: true)
                          : const ColoredBox(color: Colors.black54, child: Center(child: Icon(Icons.movie_outlined, color: Colors.white38))),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(_fmt(shown), style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                  if (chapter.isNotEmpty)
                    Text(chapter, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white70, fontSize: 11)),
                ]),
              ),
            ),
          ),
      ]);
    });
  }
}

class _ChapterMarks extends CustomPainter {
  _ChapterMarks(this.fractions, this.pad, this.color);
  final List<double> fractions;
  final double pad;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = color..strokeWidth = 2;
    final double mid = size.height / 2;
    for (final double f in fractions) {
      if (f <= 0 || f >= 1) continue;
      final double x = pad + f * (size.width - 2 * pad);
      canvas.drawLine(Offset(x, mid - 7), Offset(x, mid + 7), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChapterMarks old) => old.fractions.length != fractions.length || old.pad != pad;
}
