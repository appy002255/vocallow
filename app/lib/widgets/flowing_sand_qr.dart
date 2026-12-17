import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr/qr.dart';

/// Flowing-sand dot-matrix QR Code that morphs between Web App and Android APK.
///
/// Uses Error Correction Level H (~30%) with a clean center cutout for the
/// seamless `WEB` / `APK` label so mobile cameras scan reliably.
class FlowingSandQrCode extends StatefulWidget {
  const FlowingSandQrCode({
    super.key,
    required this.isApk,
    required this.onToggle,
    this.size = 188,
  });

  final bool isApk;
  final VoidCallback onToggle;
  final double size;

  static const String webUrl = 'https://vocallow.appy002255.workers.dev/app/';
  static const String apkUrl =
      'https://github.com/appy002255/vocallow/releases/download/v1.2.4/GXTRO_Vocallow_v1.2.4.apk';

  @override
  State<FlowingSandQrCode> createState() => _FlowingSandQrCodeState();
}

class _SandGrain {
  _SandGrain({
    required this.sx,
    required this.sy,
    required this.tx,
    required this.ty,
    required this.cx,
    required this.cy,
    required this.sr,
    required this.tr,
    required this.sScale,
    required this.tScale,
    required this.delayFrac,
    required this.durFrac,
  });

  final double sx;
  final double sy;
  final double tx;
  final double ty;
  final double cx;
  final double cy;
  final double sr;
  final double tr;
  final double sScale;
  final double tScale;
  final double delayFrac;
  final double durFrac;
}

class _FlowingSandQrCodeState extends State<FlowingSandQrCode>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_SandGrain> _grains;
  late int _prevFinderModules;
  late int _finderModules;

  static final Map<bool, ({int n, List<Offset> pts, double rDot})> _cache = {};

  ({int n, List<Offset> pts, double rDot}) _getLayout(bool isApk) {
    final existing = _cache[isApk];
    if (existing != null) return existing;

    final data = isApk ? FlowingSandQrCode.apkUrl : FlowingSandQrCode.webUrl;
    final qr = QrCode(
      payload: QrPayload.fromString(data),
      errorCorrectLevel: QrErrorCorrectLevel.quartile,
    );
    final img = QrImage(qr);
    final n = img.moduleCount;
    const pad = 10.0;
    final cell = (widget.size - pad * 2) / n;
    final mid = (n - 1) / 2.0;
    final halfW = n * 0.145;
    final halfH = n * 0.085;

    final raw = <({Offset pos, double order})>[];
    for (var r = 0; r < n; r++) {
      for (var c = 0; c < n; c++) {
        if (!img.isDark(r, c)) continue;
        final inFinder =
            (r < 7 && c < 7) || (r < 7 && c >= n - 7) || (r >= n - 7 && c < 7);
        if (inFinder) continue;
        if ((r - mid).abs() <= halfH && (c - mid).abs() <= halfW) continue;

        final x = pad + (c + 0.5) * cell;
        final y = pad + (r + 0.5) * cell;
        final jitter = math.sin(r * 12.9898 + c * 78.233) * 0.035;
        raw.add((pos: Offset(x, y), order: (r + c) / (n * 2) + jitter));
      }
    }
    raw.sort((a, b) => a.order.compareTo(b.order));
    final layout = (
      n: n,
      pts: raw.map((e) => e.pos).toList(growable: false),
      rDot: cell * 0.40,
    );
    _cache[isApk] = layout;
    return layout;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 980),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _grains = _grains.where((g) => g.tScale > 0).toList(growable: false);
          });
        }
      });

    final initial = _getLayout(widget.isApk);
    _prevFinderModules = initial.n;
    _finderModules = initial.n;
    _grains = initial.pts
        .map(
          (p) => _SandGrain(
            sx: p.dx,
            sy: p.dy,
            tx: p.dx,
            ty: p.dy,
            cx: p.dx,
            cy: p.dy,
            sr: initial.rDot,
            tr: initial.rDot,
            sScale: 1.0,
            tScale: 1.0,
            delayFrac: 0.0,
            durFrac: 1.0,
          ),
        )
        .toList(growable: false);
    _controller.value = 1.0;
  }

  @override
  void didUpdateWidget(covariant FlowingSandQrCode oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isApk != widget.isApk) {
      _morphTo(widget.isApk);
    }
  }

  void _morphTo(bool nextIsApk) {
    final target = _getLayout(nextIsApk);
    final progress = _controller.value;
    final currentPts = <({double x, double y, double r, double scale})>[];
    for (final g in _grains) {
      final eval = _evalGrain(g, progress);
      if (eval.scale > 0.05) {
        currentPts.add(eval);
      }
    }

    final count = math.max(currentPts.length, target.pts.length);
    final nextGrains = <_SandGrain>[];
    for (var i = 0; i < count; i++) {
      final hasSrc = i < currentPts.length;
      final hasDst = i < target.pts.length;
      final src = hasSrc
          ? currentPts[i]
          : (
              x: target.pts[i % target.pts.length].dx,
              y: target.pts[i % target.pts.length].dy,
              r: target.rDot,
              scale: 0.0,
            );
      final dst = hasDst
          ? target.pts[i]
          : Offset(currentPts[i % currentPts.length].x,
              currentPts[i % currentPts.length].y);

      final mx = (src.x + dst.dx) * 0.5;
      final my = (src.y + dst.dy) * 0.5;
      final dx = dst.dx - src.x;
      final dy = dst.dy - src.y;
      final dist = math.sqrt(dx * dx + dy * dy);
      final curl = ((i % 7) - 3) * 4.5 + math.min(24.0, dist * 0.24);
      final nx = dist > 1 ? -dy / dist : 0.7;
      final ny = dist > 1 ? dx / dist : 0.7;
      final sweep = (src.x + src.y) / (widget.size * 2);

      nextGrains.add(
        _SandGrain(
          sx: src.x,
          sy: src.y,
          tx: dst.dx,
          ty: dst.dy,
          cx: mx + nx * curl + 8,
          cy: my + ny * curl + 10,
          sr: src.r,
          tr: target.rDot,
          sScale: hasSrc ? src.scale : 0.0,
          tScale: hasDst ? 1.0 : 0.0,
          delayFrac: (sweep * 0.28 + (i % 5) * 0.015).clamp(0.0, 0.36),
          durFrac: (0.62 + (i % 4) * 0.05).clamp(0.5, 0.85),
        ),
      );
    }

    setState(() {
      _prevFinderModules = _finderModules;
      _finderModules = target.n;
      _grains = nextGrains;
    });
    _controller.forward(from: 0.0);
  }

  static double _easeSand(double t) {
    if (t < 0.5) {
      return 16 * t * t * t * t * t;
    }
    final u = -2 * t + 2;
    return 1 - (u * u * u * u * u) / 2;
  }

  static ({double x, double y, double r, double scale}) _evalGrain(
    _SandGrain g,
    double rawProgress,
  ) {
    final local = ((rawProgress - g.delayFrac) / g.durFrac).clamp(0.0, 1.0);
    if (local <= 0.0) {
      return (x: g.sx, y: g.sy, r: g.sr, scale: g.sScale);
    }
    if (local >= 1.0) {
      return (x: g.tx, y: g.ty, r: g.tr, scale: g.tScale);
    }
    final t = _easeSand(local);
    final inv = 1.0 - t;
    final x = inv * inv * g.sx + 2 * inv * t * g.cx + t * t * g.tx;
    final y = inv * inv * g.sy + 2 * inv * t * g.cy + t * t * g.ty;
    final r = g.sr + (g.tr - g.sr) * t;
    final midDip = 1.0 - 0.34 * math.sin(t * math.pi);
    final scale = (g.sScale + (g.tScale - g.sScale) * t) * midDip;
    return (x: x, y: y, r: r, scale: scale);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onToggle();
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              size: Size.square(widget.size),
              painter: _FlowingSandQrPainter(
                grains: _grains,
                progress: _controller.value,
                prevFinderModules: _prevFinderModules,
                finderModules: _finderModules,
                isApk: widget.isApk,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FlowingSandQrPainter extends CustomPainter {
  const _FlowingSandQrPainter({
    required this.grains,
    required this.progress,
    required this.prevFinderModules,
    required this.finderModules,
    required this.isApk,
  });

  final List<_SandGrain> grains;
  final double progress;
  final int prevFinderModules;
  final int finderModules;
  final bool isApk;

  static const List<Color> _mistColors = <Color>[
    Color(0xFFC3B2F7),
    Color(0xFF8FD0F5),
    Color(0xFF72D6B8),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 10.0;
    final tFinder = _FlowingSandQrCodeState._easeSand(progress.clamp(0.0, 1.0));
    final effectiveModules =
        prevFinderModules + (finderModules - prevFinderModules) * tFinder;
    final cell = (size.width - pad * 2) / effectiveModules;
    final finderPulse = math.sin(tFinder * math.pi);
    final finderScale = 1.0 - 0.16 * finderPulse;
    final shader = ui.Gradient.linear(
      Offset.zero,
      Offset(size.width, size.height),
      _mistColors,
      const <double>[0.0, 0.52, 1.0],
    );

    final fillPaint = Paint()..shader = shader;
    final strokePaint = Paint()
      ..shader = shader
      ..style = PaintingStyle.stroke
      ..strokeWidth = cell * 0.96;

    void drawFinder(double ox, double oy) {
      final s = cell * 7;
      final cx = ox + s * 0.5;
      final cy = oy + s * 0.5;
      canvas.save();
      canvas.translate(cx, cy);
      canvas.scale(finderScale);
      canvas.translate(-cx, -cy);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            ox + cell * 0.48,
            oy + cell * 0.48,
            s - cell * 0.96,
            s - cell * 0.96,
          ),
          Radius.circular(cell * 1.5),
        ),
        strokePaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(ox + cell * 2, oy + cell * 2, cell * 3, cell * 3),
          Radius.circular(cell * 0.85),
        ),
        fillPaint,
      );
      canvas.restore();
    }

    drawFinder(pad, pad);
    drawFinder(pad + (effectiveModules - 7) * cell, pad);
    drawFinder(pad, pad + (effectiveModules - 7) * cell);

    // Batch all dots into at most 3 drawPoints calls (1 call when settled) for 120fps on Android.
    if (progress >= 0.999) {
      final pts = <Offset>[];
      double dotDiameter = 4.0;
      for (final g in grains) {
        if (g.tScale <= 0.03) continue;
        pts.add(Offset(g.tx, g.ty));
        dotDiameter = g.tr * 2.0;
      }
      if (pts.isNotEmpty) {
        final pointPaint = Paint()
          ..shader = shader
          ..strokeCap = StrokeCap.round
          ..strokeWidth = dotDiameter;
        canvas.drawPoints(ui.PointMode.points, pts, pointPaint);
      }
    } else {
      final largePts = <Offset>[];
      final midPts = <Offset>[];
      final smallPts = <Offset>[];
      double baseR = 2.0;
      for (final g in grains) {
        final eval = _FlowingSandQrCodeState._evalGrain(g, progress);
        if (eval.scale <= 0.06) continue;
        baseR = eval.r;
        final pos = Offset(eval.x, eval.y);
        if (eval.scale >= 0.82) {
          largePts.add(pos);
        } else if (eval.scale >= 0.48) {
          midPts.add(pos);
        } else {
          smallPts.add(pos);
        }
      }
      void drawBucket(List<Offset> pts, double scale) {
        if (pts.isEmpty) return;
        final p = Paint()
          ..shader = shader
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (baseR * 2.0 * scale).clamp(1.2, 16.0);
        canvas.drawPoints(ui.PointMode.points, pts, p);
      }

      drawBucket(largePts, 0.95);
      drawBucket(midPts, 0.66);
      drawBucket(smallPts, 0.34);
    }

    final textPainter = TextPainter(
      text: TextSpan(
        text: isApk ? 'APK' : 'WEB',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.8,
          foreground: Paint()..shader = shader,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant _FlowingSandQrPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.isApk != isApk ||
      oldDelegate.prevFinderModules != prevFinderModules ||
      oldDelegate.finderModules != finderModules ||
      oldDelegate.grains != grains;
}

/// Pure vector Marshmallow QR icon for Settings tiles (immune to icon font issues).
class MarshmallowQrIcon extends StatelessWidget {
  const MarshmallowQrIcon({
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
      child: CustomPaint(painter: _QrIconPainter(color: color)),
    );
  }
}

class _QrIconPainter extends CustomPainter {
  const _QrIconPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (w * 0.105).clamp(1.4, 2.1)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = color;

    void drawCorner(double x, double y) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w * 0.30, h * 0.30),
          Radius.circular(w * 0.06),
        ),
        stroke,
      );
    }

    drawCorner(w * 0.10, h * 0.10);
    drawCorner(w * 0.60, h * 0.10);
    drawCorner(w * 0.10, h * 0.60);

    // Bottom-right data dots
    final dotR = (w * 0.065).clamp(0.9, 1.5);
    canvas.drawCircle(Offset(w * 0.64, h * 0.64), dotR, fill);
    canvas.drawCircle(Offset(w * 0.84, h * 0.64), dotR, fill);
    canvas.drawCircle(Offset(w * 0.64, h * 0.84), dotR, fill);
    canvas.drawCircle(Offset(w * 0.84, h * 0.84), dotR, fill);
  }

  @override
  bool shouldRepaint(covariant _QrIconPainter oldDelegate) =>
      oldDelegate.color != color;
}
