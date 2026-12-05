// =============================================================================
// ZEB Music Module — Waveform Seek Bar with A-B Loop & Bookmark Markers
// =============================================================================

import 'package:flutter/material.dart';
import '../../domain/models/music_models.dart';
import '../../domain/services/queue_manager.dart';

class WaveformSeekBar extends StatelessWidget {
  final Duration position;
  final Duration duration;
  final List<double> peaks;
  final AbLoopState abLoop;
  final List<SongBookmark> bookmarks;
  final ValueChanged<Duration> onSeek;

  const WaveformSeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.peaks,
    required this.abLoop,
    required this.bookmarks,
    required this.onSeek,
  });

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final int totalMs = duration.inMilliseconds > 0
        ? duration.inMilliseconds
        : 1;
    final double progress = (position.inMilliseconds / totalMs).clamp(0.0, 1.0);

    if (peaks.isEmpty) {
      return Slider(
        value: progress,
        onChanged: (double v) {
          onSeek(Duration(milliseconds: (v * totalMs).round()));
        },
      );
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = constraints.maxWidth > 0
            ? constraints.maxWidth
            : 1;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (TapDownDetails d) {
            final double ratio = (d.localPosition.dx / width).clamp(0.0, 1.0);
            onSeek(Duration(milliseconds: (ratio * totalMs).round()));
          },
          onHorizontalDragUpdate: (DragUpdateDetails d) {
            final double ratio = (d.localPosition.dx / width).clamp(0.0, 1.0);
            onSeek(Duration(milliseconds: (ratio * totalMs).round()));
          },
          child: SizedBox(
            height: 48,
            width: double.infinity,
            child: CustomPaint(
              painter: _WaveformPainter(
                peaks: peaks,
                progress: progress,
                activeColor: cs.primary,
                inactiveColor: cs.onSurfaceVariant.withValues(alpha: 0.28),
                markerColor: cs.tertiary,
                totalMs: totalMs,
                abLoop: abLoop,
                bookmarks: bookmarks,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WaveformPainter extends CustomPainter {
  final List<double> peaks;
  final double progress;
  final Color activeColor;
  final Color inactiveColor;
  final Color markerColor;
  final int totalMs;
  final AbLoopState abLoop;
  final List<SongBookmark> bookmarks;

  _WaveformPainter({
    required this.peaks,
    required this.progress,
    required this.activeColor,
    required this.inactiveColor,
    required this.markerColor,
    required this.totalMs,
    required this.abLoop,
    required this.bookmarks,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final int count = peaks.length;
    if (count == 0) return;

    final double barSpacing = size.width / count;
    final double barWidth = (barSpacing * 0.62).clamp(1.5, 4.0);
    final Paint activePaint = Paint()..color = activeColor;
    final Paint inactivePaint = Paint()..color = inactiveColor;
    final double midY = size.height / 2;

    for (int i = 0; i < count; i++) {
      final double x = i * barSpacing + (barSpacing - barWidth) / 2;
      final double h = (peaks[i].clamp(0.08, 1.0)) * (size.height * 0.78);
      final RRect rect = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(x + barWidth / 2, midY),
          width: barWidth,
          height: h,
        ),
        const Radius.circular(2),
      );
      final double barRatio = i / count;
      canvas.drawRRect(
        rect,
        barRatio <= progress ? activePaint : inactivePaint,
      );
    }

    final Paint pinPaint = Paint()
      ..color = markerColor
      ..strokeWidth = 2;

    if (abLoop.pointA != null) {
      final double ax =
          (abLoop.pointA!.inMilliseconds / totalMs).clamp(0.0, 1.0) *
          size.width;
      canvas.drawLine(Offset(ax, 2), Offset(ax, size.height - 2), pinPaint);
    }
    if (abLoop.pointB != null) {
      final double bx =
          (abLoop.pointB!.inMilliseconds / totalMs).clamp(0.0, 1.0) *
          size.width;
      canvas.drawLine(Offset(bx, 2), Offset(bx, size.height - 2), pinPaint);
    }
    for (final SongBookmark b in bookmarks) {
      final double x = (b.positionMs / totalMs).clamp(0.0, 1.0) * size.width;
      canvas.drawCircle(Offset(x, size.height - 4), 3, pinPaint);
    }
  }

  @override
  bool shouldRepaint(_WaveformPainter old) =>
      old.progress != progress ||
      old.peaks != peaks ||
      old.abLoop.pointA != abLoop.pointA ||
      old.abLoop.pointB != abLoop.pointB ||
      old.bookmarks.length != bookmarks.length;
}
