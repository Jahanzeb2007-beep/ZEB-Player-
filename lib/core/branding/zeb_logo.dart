import 'dart:async';

import 'package:flutter/material.dart';

/// The ZEB Player mark: a bold Z with a play-button accent.
/// Geometry matches assets/branding/zeb_logo.svg and tool/generate_branding.py
/// (1024 x 1024 design grid).
class ZebLogoPainter extends CustomPainter {
  const ZebLogoPainter({this.background = true});

  /// Draw the rounded gradient tile behind the Z.
  final bool background;

  static const _tile = Rect.fromLTWH(0, 0, 1024, 1024);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 1024);

    if (background) {
      final bg = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A1464), Color(0xFF5B2EE0)],
        ).createShader(_tile);
      canvas.drawRRect(
        RRect.fromRectAndRadius(_tile, const Radius.circular(232)),
        bg,
      );
    }

    final z = Path()
      ..moveTo(262, 268)
      ..lineTo(762, 268)
      ..lineTo(762, 364)
      ..lineTo(430, 660)
      ..lineTo(762, 660)
      ..lineTo(762, 756)
      ..lineTo(262, 756)
      ..lineTo(262, 660)
      ..lineTo(594, 364)
      ..lineTo(262, 364)
      ..close();
    final zPaint = Paint()
      ..isAntiAlias = true
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFFFFF), Color(0xFFD9D2FF)],
      ).createShader(const Rect.fromLTWH(262, 268, 500, 488));
    canvas.drawPath(z, zPaint);

    final play = Path()
      ..moveTo(292, 430)
      ..lineTo(292, 560)
      ..lineTo(396, 495)
      ..close();
    final playPaint = Paint()
      ..isAntiAlias = true
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF2CE6C8), Color(0xFF18B7FF)],
      ).createShader(const Rect.fromLTWH(292, 430, 104, 130));
    canvas.drawPath(play, playPaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ZebLogoPainter oldDelegate) =>
      oldDelegate.background != background;
}

class ZebLogo extends StatelessWidget {
  const ZebLogo({super.key, this.size = 64, this.background = true});

  final double size;
  final bool background;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'ZEB Player logo',
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: ZebLogoPainter(background: background)),
      ),
    );
  }
}

/// Logo + "ZEB Player" wordmark.
///
/// Tapping the brand seven times (each tap within 2 seconds of the last)
/// calls [onSevenTaps]. The hidden Owner Info page is wired to this in a
/// later build stage; in this stage the callback is optional.
class ZebBrand extends StatefulWidget {
  const ZebBrand({
    super.key,
    this.size = 32,
    this.onSevenTaps,
    this.onLongPress,
  });

  final double size;
  final VoidCallback? onSevenTaps;
  final VoidCallback? onLongPress;

  @override
  State<ZebBrand> createState() => _ZebBrandState();
}

class _ZebBrandState extends State<ZebBrand> {
  int _taps = 0;
  Timer? _reset;

  void _onTap() {
    _taps++;
    _reset?.cancel();
    _reset = Timer(const Duration(seconds: 2), () => _taps = 0);
    if (_taps >= 7) {
      _taps = 0;
      _reset?.cancel();
      widget.onSevenTaps?.call();
    }
  }

  @override
  void dispose() {
    _reset?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _onTap,
      onLongPress: widget.onLongPress,
      // FittedBox: when the bar is narrow (big system font, long badge text, small phone) the brand
      // shrinks a little instead of overflowing the app bar.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: AlignmentDirectional.centerStart,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZebLogo(size: widget.size),
            const SizedBox(width: 10),
            Text(
              'ZEB',
              style: text.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Player',
              style: text.titleLarge?.copyWith(fontWeight: FontWeight.w300),
            ),
          ],
        ),
      ),
    );
  }
}
