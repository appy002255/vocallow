import 'package:flutter/material.dart';

/// Pure vector Marshmallow archive box icon (normal or restore/unarchive).
///
/// Immune to font tree-shaking and stale browser font caches.
class MarshmallowArchiveIcon extends StatelessWidget {
  const MarshmallowArchiveIcon({
    super.key,
    required this.archived,
    required this.color,
    this.size = 17,
  });

  final bool archived;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ArchivePainter(archived: archived, color: color),
      ),
    );
  }
}

class _ArchivePainter extends CustomPainter {
  const _ArchivePainter({required this.archived, required this.color});

  final bool archived;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.11).clamp(1.5, 2.2)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Lid
    final lid = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.10, h * 0.16, w * 0.80, h * 0.22),
      Radius.circular(w * 0.08),
    );
    canvas.drawRRect(lid, stroke);

    // Box body
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.16, h * 0.38, w * 0.68, h * 0.46),
      Radius.circular(w * 0.10),
    );
    canvas.drawRRect(body, stroke);

    if (archived) {
      // Restore arrow pointing up inside box
      final cx = w * 0.50;
      canvas.drawLine(Offset(cx, h * 0.72), Offset(cx, h * 0.50), stroke);
      final arrow = Path()
        ..moveTo(w * 0.37, h * 0.59)
        ..lineTo(cx, h * 0.49)
        ..lineTo(w * 0.63, h * 0.59);
      canvas.drawPath(arrow, stroke);
    } else {
      // Clean handle slot inside box
      canvas.drawLine(
        Offset(w * 0.36, h * 0.57),
        Offset(w * 0.64, h * 0.57),
        stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ArchivePainter oldDelegate) =>
      oldDelegate.archived != archived || oldDelegate.color != color;
}
