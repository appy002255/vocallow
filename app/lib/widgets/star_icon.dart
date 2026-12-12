import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Pure vector 5-point rounded Marshmallow star icon (filled or outline).
///
/// Immune to MaterialIcons font tree-shaking and stale browser font caches.
class MarshmallowStarIcon extends StatelessWidget {
  const MarshmallowStarIcon({
    super.key,
    required this.filled,
    required this.color,
    this.size = 20,
  });

  final bool filled;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final star = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _StarPainter(filled: filled, color: color),
      ),
    );
    if (reduceMotion) return star;

    return TweenAnimationBuilder<double>(
      key: ValueKey<bool>(filled),
      tween: Tween<double>(begin: filled ? 0.78 : 1.0, end: 1.0),
      duration: const Duration(milliseconds: 220),
      curve: const Cubic(0.34, 1.56, 0.64, 1.0),
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: star,
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter({required this.filled, required this.color});

  final bool filled;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outerR = math.min(cx, cy) * 0.90;
    final innerR = outerR * 0.46;

    final path = Path();
    const points = 5;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? outerR : innerR;
      final angle = -math.pi / 2 + (i * math.pi / points);
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();

    if (filled) {
      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      final joinPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.08
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, joinPaint);
    } else {
      final strokePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, size.width * 0.095)
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter oldDelegate) =>
      oldDelegate.filled != filled || oldDelegate.color != color;
}
