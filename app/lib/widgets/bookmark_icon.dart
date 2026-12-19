import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Pure vector rounded Marshmallow bookmark icon (filled or outline).
///
/// Immune to MaterialIcons / Lucide font tree-shaking and stale browser font caches.
class MarshmallowBookmarkIcon extends StatelessWidget {
  const MarshmallowBookmarkIcon({
    super.key,
    required this.filled,
    required this.color,
    this.size = 19,
  });

  final bool filled;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final bookmark = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _BookmarkPainter(filled: filled, color: color),
      ),
    );

    return TweenAnimationBuilder<double>(
      key: ValueKey<bool>(filled),
      tween: Tween<double>(begin: filled ? 0.80 : 1.0, end: 1.0),
      duration: const Duration(milliseconds: 200),
      curve: const Cubic(0.34, 1.56, 0.64, 1.0),
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: bookmark,
    );
  }
}

class _BookmarkPainter extends CustomPainter {
  const _BookmarkPainter({required this.filled, required this.color});

  final bool filled;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final left = w * 0.21;
    final right = w * 0.79;
    final top = h * 0.13;
    final bottom = h * 0.88;
    final notchY = h * 0.71;
    final r = w * 0.11;

    final path = Path()
      ..moveTo(left + r, top)
      ..lineTo(right - r, top)
      ..quadraticBezierTo(right, top, right, top + r)
      ..lineTo(right, bottom - w * 0.03)
      ..quadraticBezierTo(right, bottom, right - w * 0.05, bottom - h * 0.03)
      ..lineTo(w * 0.5, notchY)
      ..lineTo(left + w * 0.05, bottom - h * 0.03)
      ..quadraticBezierTo(left, bottom, left, bottom - w * 0.03)
      ..lineTo(left, top + r)
      ..quadraticBezierTo(left, top, left + r, top)
      ..close();

    if (filled) {
      final fillPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;
      final joinPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.06
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(path, fillPaint);
      canvas.drawPath(path, joinPaint);
    } else {
      final strokePaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.5, w * 0.095)
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round;
      canvas.drawPath(path, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _BookmarkPainter oldDelegate) {
    return oldDelegate.filled != filled || oldDelegate.color != color;
  }
}

/// Pure vector heart icon for the Acknowledgements tile.
///
/// Immune to Lucide font tree-shaking and stale browser font caches.
class MarshmallowHeartIcon extends StatelessWidget {
  const MarshmallowHeartIcon({
    super.key,
    required this.color,
    this.size = 18,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _HeartPainter(color: color),
      ),
    );
  }
}

class _HeartPainter extends CustomPainter {
  const _HeartPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path()
      ..moveTo(w * 0.50, h * 0.84)
      ..cubicTo(w * 0.44, h * 0.79, w * 0.14, h * 0.58, w * 0.14, h * 0.36)
      ..cubicTo(w * 0.14, h * 0.21, w * 0.26, h * 0.13, w * 0.38, h * 0.16)
      ..cubicTo(w * 0.44, h * 0.17, w * 0.48, h * 0.21, w * 0.50, h * 0.25)
      ..cubicTo(w * 0.52, h * 0.21, w * 0.56, h * 0.17, w * 0.62, h * 0.16)
      ..cubicTo(w * 0.74, h * 0.13, w * 0.86, h * 0.21, w * 0.86, h * 0.36)
      ..cubicTo(w * 0.86, h * 0.58, w * 0.56, h * 0.79, w * 0.50, h * 0.84)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.095)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HeartPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Pure vector trash icon for delete actions.
///
/// Immune to Lucide font tree-shaking and stale browser font caches.
class MarshmallowTrashIcon extends StatelessWidget {
  const MarshmallowTrashIcon({
    super.key,
    required this.color,
    this.size = 17,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TrashPainter(color: color),
      ),
    );
  }
}

class _TrashPainter extends CustomPainter {
  const _TrashPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.095)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    // Lid line
    canvas.drawLine(Offset(w * 0.16, h * 0.27), Offset(w * 0.84, h * 0.27), paint);
    // Lid handle
    final handle = Path()
      ..moveTo(w * 0.36, h * 0.27)
      ..lineTo(w * 0.36, h * 0.18)
      ..quadraticBezierTo(w * 0.36, h * 0.13, w * 0.42, h * 0.13)
      ..lineTo(w * 0.58, h * 0.13)
      ..quadraticBezierTo(w * 0.64, h * 0.13, w * 0.64, h * 0.18)
      ..lineTo(w * 0.64, h * 0.27);
    canvas.drawPath(handle, paint);
    // Body
    final body = Path()
      ..moveTo(w * 0.24, h * 0.27)
      ..lineTo(w * 0.28, h * 0.80)
      ..quadraticBezierTo(w * 0.29, h * 0.87, w * 0.36, h * 0.87)
      ..lineTo(w * 0.64, h * 0.87)
      ..quadraticBezierTo(w * 0.71, h * 0.87, w * 0.72, h * 0.80)
      ..lineTo(w * 0.76, h * 0.27);
    canvas.drawPath(body, paint);
    // Inner slats
    canvas.drawLine(Offset(w * 0.42, h * 0.44), Offset(w * 0.43, h * 0.72), paint);
    canvas.drawLine(Offset(w * 0.58, h * 0.44), Offset(w * 0.57, h * 0.72), paint);
  }

  @override
  bool shouldRepaint(covariant _TrashPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Pure vector pencil icon for rename/edit actions.
class MarshmallowPencilIcon extends StatelessWidget {
  const MarshmallowPencilIcon({
    super.key,
    required this.color,
    this.size = 17,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PencilPainter(color: color),
      ),
    );
  }
}

class _PencilPainter extends CustomPainter {
  const _PencilPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.095)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(w * 0.68, h * 0.14)
      ..lineTo(w * 0.86, h * 0.32)
      ..lineTo(w * 0.34, h * 0.84)
      ..lineTo(w * 0.14, h * 0.86)
      ..lineTo(w * 0.16, h * 0.66)
      ..close();
    canvas.drawPath(path, paint);
    canvas.drawLine(Offset(w * 0.58, h * 0.24), Offset(w * 0.76, h * 0.42), paint);
  }

  @override
  bool shouldRepaint(covariant _PencilPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}

/// Pure vector plus icon for create/add actions.
///
/// Immune to Lucide font tree-shaking and stale browser font caches.
class MarshmallowPlusIcon extends StatelessWidget {
  const MarshmallowPlusIcon({
    super.key,
    required this.color,
    this.size = 20,
  });

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PlusPainter(color: color),
      ),
    );
  }
}

class _PlusPainter extends CustomPainter {
  const _PlusPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.7, w * 0.105)
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(Offset(w * 0.5, h * 0.22), Offset(w * 0.5, h * 0.78), paint);
    canvas.drawLine(Offset(w * 0.22, h * 0.5), Offset(w * 0.78, h * 0.5), paint);
  }

  @override
  bool shouldRepaint(covariant _PlusPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
