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

/// Pure vector circle-help icon for the Tutorial tile.
class MarshmallowHelpIcon extends StatelessWidget {
  const MarshmallowHelpIcon({super.key, required this.color, this.size = 18});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _HelpPainter(color: color)),
    );
  }
}

class _HelpPainter extends CustomPainter {
  const _HelpPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.095)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.40, stroke);
    final q = Path()
      ..moveTo(w * 0.39, h * 0.38)
      ..cubicTo(w * 0.40, h * 0.26, w * 0.62, h * 0.26, w * 0.61, h * 0.40)
      ..cubicTo(w * 0.61, h * 0.48, w * 0.50, h * 0.50, w * 0.50, h * 0.58);
    canvas.drawPath(q, stroke);
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.71),
      math.max(0.95, w * 0.055),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _HelpPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector sparkles icon (immune to Web icon-font cache bugs).
class MarshmallowSparklesIcon extends StatelessWidget {
  const MarshmallowSparklesIcon({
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
      child: CustomPaint(painter: _SparklesPainter(color: color)),
    );
  }
}

class _SparklesPainter extends CustomPainter {
  const _SparklesPainter({required this.color});
  final Color color;

  void _star(Canvas canvas, Offset c, double r, Paint paint) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(p, paint);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, w * 0.085)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    _star(canvas, Offset(w * 0.44, h * 0.52), w * 0.30, stroke);
    _star(canvas, Offset(w * 0.78, h * 0.24), w * 0.13, stroke);
  }

  @override
  bool shouldRepaint(covariant _SparklesPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector share-nodes icon.
class MarshmallowShareIcon extends StatelessWidget {
  const MarshmallowShareIcon({super.key, required this.color, this.size = 18});
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _SharePainter(color: color)),
    );
  }
}

class _SharePainter extends CustomPainter {
  const _SharePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, w * 0.09)
      ..strokeCap = StrokeCap.round;

    final pLeft = Offset(w * 0.24, h * 0.50);
    final pTop = Offset(w * 0.74, h * 0.23);
    final pBot = Offset(w * 0.74, h * 0.77);
    final r = w * 0.12;

    canvas.drawLine(pLeft, pTop, stroke);
    canvas.drawLine(pLeft, pBot, stroke);
    final bg = Paint()..color = Colors.transparent;
    canvas.drawCircle(pLeft, r, bg);
    canvas.drawCircle(pLeft, r, Paint()..color = color);
    canvas.drawCircle(pTop, r, Paint()..color = color);
    canvas.drawCircle(pBot, r, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _SharePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector lightbulb icon for hint pills.
class MarshmallowLightbulbIcon extends StatelessWidget {
  const MarshmallowLightbulbIcon({
    super.key,
    required this.color,
    this.size = 14,
  });
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _LightbulbPainter(color: color)),
    );
  }
}

class _LightbulbPainter extends CustomPainter {
  const _LightbulbPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, w * 0.10)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.5, h * 0.40), radius: w * 0.27),
      math.pi * 0.72,
      math.pi * 1.56,
      false,
      stroke,
    );
    canvas.drawLine(Offset(w * 0.37, h * 0.64), Offset(w * 0.63, h * 0.64), stroke);
    canvas.drawLine(Offset(w * 0.40, h * 0.78), Offset(w * 0.60, h * 0.78), stroke);
  }

  @override
  bool shouldRepaint(covariant _LightbulbPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector speaker/volume icon for pronunciation pills.
class MarshmallowVolumeIcon extends StatelessWidget {
  const MarshmallowVolumeIcon({
    super.key,
    required this.color,
    this.size = 14,
  });
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _VolumePainter(color: color)),
    );
  }
}

class _VolumePainter extends CustomPainter {
  const _VolumePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, w * 0.10)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cone = Path()
      ..moveTo(w * 0.16, h * 0.39)
      ..lineTo(w * 0.33, h * 0.39)
      ..lineTo(w * 0.54, h * 0.21)
      ..lineTo(w * 0.54, h * 0.79)
      ..lineTo(w * 0.33, h * 0.61)
      ..lineTo(w * 0.16, h * 0.61)
      ..close();
    canvas.drawPath(cone, stroke);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.55, h * 0.5), radius: w * 0.18),
      -math.pi * 0.35,
      math.pi * 0.70,
      false,
      stroke,
    );
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.55, h * 0.5), radius: w * 0.32),
      -math.pi * 0.35,
      math.pi * 0.70,
      false,
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _VolumePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector puzzle/hint icon for morpheme hint pills.
class MarshmallowPuzzleIcon extends StatelessWidget {
  const MarshmallowPuzzleIcon({
    super.key,
    required this.color,
    this.size = 14,
  });
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PuzzlePainter(color: color)),
    );
  }
}

class _PuzzlePainter extends CustomPainter {
  const _PuzzlePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, w * 0.10)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.18, w * 0.64, h * 0.64),
      Radius.circular(w * 0.16),
    );
    canvas.drawRRect(rect, stroke);
    canvas.drawLine(Offset(w * 0.5, h * 0.18), Offset(w * 0.5, h * 0.82), stroke);
    canvas.drawLine(Offset(w * 0.18, h * 0.5), Offset(w * 0.82, h * 0.5), stroke);
  }

  @override
  bool shouldRepaint(covariant _PuzzlePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector clipboard-paste icon (immune to Web icon-font cache bugs).
class MarshmallowPasteIcon extends StatelessWidget {
  const MarshmallowPasteIcon({
    super.key,
    required this.color,
    this.size = 14,
  });
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _PastePainter(color: color)),
    );
  }
}

class _PastePainter extends CustomPainter {
  const _PastePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, w * 0.10)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Clipboard body
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.18, h * 0.22, w * 0.64, h * 0.64),
        Radius.circular(w * 0.12),
      ),
      stroke,
    );
    // Top clip
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.34, h * 0.12, w * 0.32, h * 0.16),
        Radius.circular(w * 0.06),
      ),
      stroke,
    );
    // Text lines inside
    canvas.drawLine(Offset(w * 0.34, h * 0.49), Offset(w * 0.66, h * 0.49), stroke);
    canvas.drawLine(Offset(w * 0.34, h * 0.66), Offset(w * 0.56, h * 0.66), stroke);
  }

  @override
  bool shouldRepaint(covariant _PastePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector list icon for list section headers (immune to Web icon-font bugs).
class MarshmallowListIcon extends StatelessWidget {
  const MarshmallowListIcon({
    super.key,
    required this.color,
    this.size = 15,
  });
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _ListPainter(color: color)),
    );
  }
}

class _ListPainter extends CustomPainter {
  const _ListPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, w * 0.11)
      ..strokeCap = StrokeCap.round;
    final dotPaint = Paint()..color = color;
    final dotR = math.max(1.0, w * 0.065);

    for (final yFrac in <double>[0.25, 0.50, 0.75]) {
      final y = h * yFrac;
      canvas.drawCircle(Offset(w * 0.19, y), dotR, dotPaint);
      canvas.drawLine(Offset(w * 0.36, y), Offset(w * 0.85, y), stroke);
    }
  }

  @override
  bool shouldRepaint(covariant _ListPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector upload icon for import buttons (immune to Web icon-font bugs).
class MarshmallowUploadIcon extends StatelessWidget {
  const MarshmallowUploadIcon({
    super.key,
    required this.color,
    this.size = 14,
  });
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _UploadPainter(color: color)),
    );
  }
}

class _UploadPainter extends CustomPainter {
  const _UploadPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.35, w * 0.105)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Up arrow
    canvas.drawLine(Offset(w * 0.5, h * 0.62), Offset(w * 0.5, h * 0.16), stroke);
    final head = Path()
      ..moveTo(w * 0.30, h * 0.35)
      ..lineTo(w * 0.50, h * 0.15)
      ..lineTo(w * 0.70, h * 0.35);
    canvas.drawPath(head, stroke);
    // Tray
    final tray = Path()
      ..moveTo(w * 0.16, h * 0.64)
      ..lineTo(w * 0.16, h * 0.76)
      ..quadraticBezierTo(w * 0.16, h * 0.84, w * 0.24, h * 0.84)
      ..lineTo(w * 0.76, h * 0.84)
      ..quadraticBezierTo(w * 0.84, h * 0.84, w * 0.84, h * 0.76)
      ..lineTo(w * 0.84, h * 0.64);
    canvas.drawPath(tray, stroke);
  }

  @override
  bool shouldRepaint(covariant _UploadPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector undo icon for list detail top bar.
class MarshmallowUndoIcon extends StatelessWidget {
  const MarshmallowUndoIcon({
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
      child: CustomPaint(painter: _UndoPainter(color: color)),
    );
  }
}

class _UndoPainter extends CustomPainter {
  const _UndoPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, w * 0.095)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final head = Path()
      ..moveTo(w * 0.34, h * 0.22)
      ..lineTo(w * 0.16, h * 0.40)
      ..lineTo(w * 0.34, h * 0.58);
    canvas.drawPath(head, stroke);

    final curve = Path()
      ..moveTo(w * 0.18, h * 0.40)
      ..lineTo(w * 0.60, h * 0.40)
      ..cubicTo(w * 0.84, h * 0.40, w * 0.84, h * 0.78, w * 0.60, h * 0.78)
      ..lineTo(w * 0.44, h * 0.78);
    canvas.drawPath(curve, stroke);
  }

  @override
  bool shouldRepaint(covariant _UndoPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector copy icon for list export sheet.
class MarshmallowCopyIcon extends StatelessWidget {
  const MarshmallowCopyIcon({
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
      child: CustomPaint(painter: _CopyPainter(color: color)),
    );
  }
}

class _CopyPainter extends CustomPainter {
  const _CopyPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.35, w * 0.09)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.34, h * 0.34, w * 0.50, h * 0.50),
        Radius.circular(w * 0.09),
      ),
      stroke,
    );
    final back = Path()
      ..moveTo(w * 0.24, h * 0.64)
      ..lineTo(w * 0.22, h * 0.64)
      ..quadraticBezierTo(w * 0.16, h * 0.64, w * 0.16, h * 0.56)
      ..lineTo(w * 0.16, h * 0.22)
      ..quadraticBezierTo(w * 0.16, h * 0.16, w * 0.22, h * 0.16)
      ..lineTo(w * 0.56, h * 0.16)
      ..quadraticBezierTo(w * 0.64, h * 0.16, w * 0.64, h * 0.22)
      ..lineTo(w * 0.64, h * 0.24);
    canvas.drawPath(back, stroke);
  }

  @override
  bool shouldRepaint(covariant _CopyPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector check icon.
class MarshmallowCheckIcon extends StatelessWidget {
  const MarshmallowCheckIcon({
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
      child: CustomPaint(painter: _CheckPainter(color: color)),
    );
  }
}

class _CheckPainter extends CustomPainter {
  const _CheckPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.6, w * 0.105)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(w * 0.20, h * 0.52)
      ..lineTo(w * 0.42, h * 0.74)
      ..lineTo(w * 0.80, h * 0.28);
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _CheckPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Pure vector document/file-text icon for JSON export rows.
class MarshmallowFileTextIcon extends StatelessWidget {
  const MarshmallowFileTextIcon({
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
      child: CustomPaint(painter: _FileTextPainter(color: color)),
    );
  }
}

class _FileTextPainter extends CustomPainter {
  const _FileTextPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.35, w * 0.09)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final body = Path()
      ..moveTo(w * 0.24, h * 0.14)
      ..lineTo(w * 0.58, h * 0.14)
      ..lineTo(w * 0.78, h * 0.34)
      ..lineTo(w * 0.78, h * 0.80)
      ..quadraticBezierTo(w * 0.78, h * 0.86, w * 0.70, h * 0.86)
      ..lineTo(w * 0.28, h * 0.86)
      ..quadraticBezierTo(w * 0.20, h * 0.86, w * 0.20, h * 0.80)
      ..lineTo(w * 0.20, h * 0.20)
      ..quadraticBezierTo(w * 0.20, h * 0.14, w * 0.24, h * 0.14)
      ..close();
    canvas.drawPath(body, stroke);
    final fold = Path()
      ..moveTo(w * 0.58, h * 0.14)
      ..lineTo(w * 0.58, h * 0.34)
      ..lineTo(w * 0.78, h * 0.34);
    canvas.drawPath(fold, stroke);
    canvas.drawLine(Offset(w * 0.34, h * 0.52), Offset(w * 0.64, h * 0.52), stroke);
    canvas.drawLine(Offset(w * 0.34, h * 0.68), Offset(w * 0.56, h * 0.68), stroke);
  }

  @override
  bool shouldRepaint(covariant _FileTextPainter oldDelegate) =>
      oldDelegate.color != color;
}
