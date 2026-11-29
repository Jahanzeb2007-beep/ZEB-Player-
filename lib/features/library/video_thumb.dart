import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/stability/stability_runtime.dart';
import '../../engines/player_engine.dart';

/// Makes list pictures one at a time (at most three at once) so scrolling a long
/// library never freezes the phone. Finished pictures are kept in the bounded
/// thumbnail cache, which is cleared automatically when memory is low.
class ThumbLoader {
  ThumbLoader._();
  static const _channel = MethodChannel('zeb/media');
  static const _maxRunning = 3;
  static int _running = 0;
  static final Queue<_Job> _queue = Queue<_Job>();
  static final Map<String, Future<Uint8List?>> _inFlight = <String, Future<Uint8List?>>{};

  static Uint8List? cached(String uri) {
    final v = StabilityCaches.thumbnails.get(uri);
    return v is Uint8List ? v : null;
  }

  static Future<Uint8List?> load(String uri) {
    final hit = cached(uri);
    if (hit != null) return Future<Uint8List?>.value(hit);
    return _inFlight.putIfAbsent(uri, () {
      final job = _Job(uri);
      _queue.add(job);
      _pump();
      return job.completer.future.whenComplete(() => _inFlight.remove(uri));
    });
  }

  static void _pump() {
    while (_running < _maxRunning && _queue.isNotEmpty) {
      final job = _queue.removeFirst();
      _running++;
      _run(job);
    }
  }

  static Future<void> _run(_Job job) async {
    Uint8List? bytes;
    try {
      final r = await _channel.invokeMethod<Uint8List>('thumb', {'uri': job.uri, 'w': 360, 'h': 202});
      if (r != null && r.isNotEmpty) {
        bytes = r;
        StabilityCaches.thumbnails.put(job.uri, r);
      }
    } catch (_) {
      bytes = null;
    }
    _running--;
    job.completer.complete(bytes);
    _pump();
  }
}

class _Job {
  _Job(this.uri);
  final String uri;
  final Completer<Uint8List?> completer = Completer<Uint8List?>();
}

/// Wide (16:9) picture of a video with its length in the corner, like a gallery card.
/// While the picture is being made, or when none can be made, a quiet film icon shows.
class VideoThumb extends StatefulWidget {
  const VideoThumb({super.key, required this.video, this.width = 132});
  final Video video;
  final double width;

  @override
  State<VideoThumb> createState() => _VideoThumbState();
}

class _VideoThumbState extends State<VideoThumb> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = ThumbLoader.cached(widget.video.uri);
    if (_bytes == null) _fetch();
  }

  @override
  void didUpdateWidget(VideoThumb old) {
    super.didUpdateWidget(old);
    if (old.video.uri != widget.video.uri) {
      _bytes = ThumbLoader.cached(widget.video.uri);
      if (_bytes == null) _fetch();
    }
  }

  Future<void> _fetch() async {
    final uri = widget.video.uri;
    final b = await ThumbLoader.load(uri);
    if (!mounted || widget.video.uri != uri || b == null) return;
    setState(() => _bytes = b);
  }

  static String _len(int ms) {
    if (ms <= 0) return '';
    final d = Duration(milliseconds: ms);
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    return '${h > 0 ? '$h:' : ''}${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final len = _len(widget.video.durationMs);
    return SizedBox(
      width: widget.width,
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(fit: StackFit.expand, children: [
            Container(color: scheme.surfaceContainerHighest, child: Icon(Icons.movie_outlined, color: scheme.onSurfaceVariant)),
            if (_bytes != null) Image.memory(_bytes!, fit: BoxFit.cover, gaplessPlayback: true, cacheWidth: 360),
            if (len.isNotEmpty)
              Positioned(
                right: 4, bottom: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(4)),
                  child: Text(len, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
