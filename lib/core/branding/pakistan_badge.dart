import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/zeb_extra_text.dart';

/// The flag of Pakistan, drawn in code (no image file, always sharp).
class PakistanFlagPainter extends CustomPainter {
  const PakistanFlagPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width, h = size.height;
    final RRect clip = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(h * 0.16),
    );
    canvas.save();
    canvas.clipRRect(clip);
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF01411C),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w * 0.25, h),
      Paint()..color = Colors.white,
    );

    final Offset c = Offset(w * 0.62, h * 0.5);
    final double r = h * 0.30;
    final Path crescent = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: c, radius: r)),
      Path()..addOval(
        Rect.fromCircle(
          center: c.translate(r * 0.36, -r * 0.10),
          radius: r * 0.80,
        ),
      ),
    );
    final Paint white = Paint()..color = Colors.white;
    canvas.drawPath(crescent, white);

    final Offset sc = c.translate(r * 0.62, -r * 0.40);
    final double ro = r * 0.36, ri = ro * 0.382;
    final Path star = Path();
    for (int i = 0; i < 10; i++) {
      final double rad = i.isEven ? ro : ri;
      final double a = -math.pi / 2 + i * math.pi / 5 + 0.35;
      final Offset p = Offset(
        sc.dx + rad * math.cos(a),
        sc.dy + rad * math.sin(a),
      );
      if (i == 0) {
        star.moveTo(p.dx, p.dy);
      } else {
        star.lineTo(p.dx, p.dy);
      }
    }
    star.close();
    canvas.drawPath(star, white);
    canvas.restore();
    canvas.drawRRect(
      clip,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.6
        ..color = const Color(0x33000000),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class PakistanFlag extends StatelessWidget {
  const PakistanFlag({super.key, this.width = 24});
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: width * 2 / 3,
    child: const CustomPaint(painter: PakistanFlagPainter()),
  );
}

/// Small "Made in Pakistan" badge (flag + text). [compact] shows only the flag and "Pakistan".
class PakistanBadge extends StatelessWidget {
  const PakistanBadge({super.key, this.compact = false});
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final ColorScheme cs = Theme.of(context).colorScheme;
    final ZebText t = ZebText.of(context);
    return Semantics(
      label: t.t('madeInPk'),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 8 : 10,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF01411C).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF01411C).withValues(alpha: 0.35),
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            PakistanFlag(width: compact ? 18 : 20),
            const SizedBox(width: 6),
            Text(
              compact ? t.t('pkShort') : t.t('madeInPk'),
              style: TextStyle(
                fontSize: compact ? 11 : 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
                color: cs.onSurface.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
