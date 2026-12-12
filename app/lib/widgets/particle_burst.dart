import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/marshmallow_theme.dart';

/// Lightweight pastel particle burst overlay reserved strictly for milestone
/// celebrations (e.g., finishing a review deck or scoring >= 80% on a quiz).
class MarshmallowBurst extends StatefulWidget {
  const MarshmallowBurst({
    super.key,
    required this.child,
    this.trigger = true,
    this.duration = const Duration(milliseconds: 620),
  });

  final Widget child;
  final bool trigger;
  final Duration duration;

  @override
  State<MarshmallowBurst> createState() => _MarshmallowBurstState();
}

class _MarshmallowBurstState extends State<MarshmallowBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_BurstParticle> _particles;
  bool _hasTriggered = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _particles = _buildParticles();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasTriggered && widget.trigger) {
      _hasTriggered = true;
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduceMotion) {
        _controller.forward(from: 0);
      }
    }
  }

  @override
  void didUpdateWidget(covariant MarshmallowBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger && !oldWidget.trigger) {
      final reduceMotion =
          MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      if (!reduceMotion) {
        _controller.forward(from: 0);
      }
    }
  }

  List<_BurstParticle> _buildParticles() {
    const count = 16;
    return List<_BurstParticle>.generate(count, (i) {
      final angle = (i / count) * math.pi * 2 + (i.isEven ? 0.12 : -0.08);
      final speed = 58.0 + (i % 4) * 22.0;
      final radius = 3.2 + (i % 3) * 1.4;
      return _BurstParticle(
        angle: angle,
        distance: speed,
        radius: radius,
        colorIndex: i % 4,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final palette = <Color>[
      theme.brandPrimary,
      theme.known.accent,
      theme.star.text,
      theme.unknown.accent,
    ];

    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: <Widget>[
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                if (_controller.value == 0 || _controller.isCompleted) {
                  return const SizedBox.shrink();
                }
                return CustomPaint(
                  painter: _BurstPainter(
                    progress: _controller.value,
                    particles: _particles,
                    palette: palette,
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _BurstParticle {
  const _BurstParticle({
    required this.angle,
    required this.distance,
    required this.radius,
    required this.colorIndex,
  });

  final double angle;
  final double distance;
  final double radius;
  final int colorIndex;
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({
    required this.progress,
    required this.particles,
    required this.palette,
  });

  final double progress;
  final List<_BurstParticle> particles;
  final List<Color> palette;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final eased = const Cubic(0.16, 1.0, 0.3, 1.0).transform(progress);
    final opacity = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    final gravity = 18.0 * progress * progress;

    for (final p in particles) {
      final dx = math.cos(p.angle) * p.distance * eased;
      final dy = math.sin(p.angle) * p.distance * eased + gravity;
      final paint = Paint()
        ..color = palette[p.colorIndex].withValues(alpha: opacity * 0.9)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(
        Offset(cx + dx, cy + dy),
        p.radius * (1.0 - progress * 0.35),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
