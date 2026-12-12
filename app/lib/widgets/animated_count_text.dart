import 'dart:async';

import 'package:flutter/material.dart';

/// Smoothly animates integer transitions with a crisp, zero-ghosting odometer
/// rolling-digit wheel.
///
/// - On initial mount (`0 -> value`), even values ending in `0` (like `10` or
///   `30`) spin the ones wheel through a full `0..9..0` cycle so every digit
///   visibly rolls into place.
/// - On live updates:
///   - Addition (`newValue > oldValue`): changed/carried digits roll upward.
///   - Subtraction (`newValue < oldValue`): changed/borrowed digits roll downward.
///   - Unchanged higher digits stay completely still.
class AnimatedCountText extends StatefulWidget {
  const AnimatedCountText({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 340),
    this.delay = Duration.zero,
  });

  final int value;
  final String prefix;
  final String suffix;
  final TextStyle? style;
  final Duration duration;
  final Duration delay;

  @override
  State<AnimatedCountText> createState() => _AnimatedCountTextState();
}

class _AnimatedCountTextState extends State<AnimatedCountText>
    with SingleTickerProviderStateMixin {
  static const Cubic _curve = Cubic(0.22, 1.0, 0.36, 1.0);

  late final AnimationController _controller;
  late Animation<double> _curved;
  Timer? _delayTimer;

  int _fromValue = 0;
  int _toValue = 0;
  int _direction = 1;
  bool _isInitialMount = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration);
    _curved = CurvedAnimation(parent: _controller, curve: _curve);

    _fromValue = 0;
    _toValue = widget.value;
    _direction = widget.value >= 0 ? 1 : -1;

    if (widget.value == 0) {
      _controller.value = 1.0;
    } else if (widget.delay > Duration.zero) {
      _controller.value = 0.0;
      _delayTimer = Timer(widget.delay, () {
        if (!mounted) return;
        _controller.forward(from: 0.0);
      });
    } else {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedCountText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.value != oldWidget.value) {
      _delayTimer?.cancel();
      _isInitialMount = false;
      _fromValue = _controller.isAnimating ? _currentSteppedValue() : _toValue;
      _toValue = widget.value;
      _direction = _toValue >= _fromValue ? 1 : -1;
      _controller.forward(from: 0.0);
    }
  }

  int _currentSteppedValue() {
    final t = _curved.value;
    return (_fromValue + (_toValue - _fromValue) * t).round();
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = (widget.style ?? DefaultTextStyle.of(context).style)
        .copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]);

    final fromStr = _fromValue.abs().toString();
    final toStr = _toValue.abs().toString();
    final digitCount = toStr.length;
    final isNegative = _toValue < 0;

    return Semantics(
      label: '${widget.prefix}${widget.value}${widget.suffix}',
      child: ExcludeSemantics(
        child: AnimatedBuilder(
          animation: _curved,
          builder: (context, _) {
            final t = _curved.value;
            return Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: <Widget>[
                if (widget.prefix.isNotEmpty)
                  Text(widget.prefix, style: effectiveStyle),
                if (isNegative) Text('-', style: effectiveStyle),
                for (int i = 0; i < digitCount; i++)
                  _buildDigitSlot(
                    placeFromRight: digitCount - 1 - i,
                    fromStr: fromStr,
                    toStr: toStr,
                    digitIndexInTo: i,
                    t: t,
                    style: effectiveStyle,
                  ),
                if (widget.suffix.isNotEmpty)
                  Text(widget.suffix, style: effectiveStyle),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildDigitSlot({
    required int placeFromRight,
    required String fromStr,
    required String toStr,
    required int digitIndexInTo,
    required double t,
    required TextStyle style,
  }) {
    final targetDigit = int.parse(toStr[digitIndexInTo]);
    final fromIdx = fromStr.length - 1 - placeFromRight;
    final startDigit = fromIdx >= 0 ? int.parse(fromStr[fromIdx]) : 0;

    int steps;
    if (_isInitialMount && _fromValue == 0 && _toValue != 0) {
      // Ensure even numbers ending in 0 (e.g. 10, 30) spin the ones digit!
      if (placeFromRight == 0 && _toValue.abs() >= 10) {
        steps = 10 + targetDigit;
      } else {
        steps = targetDigit;
      }
    } else if (startDigit == targetDigit) {
      steps = 0;
    } else if (_direction > 0) {
      steps = (targetDigit - startDigit + 10) % 10;
    } else {
      steps = (startDigit - targetDigit + 10) % 10;
    }

    if (steps == 0 || t >= 1.0) {
      return Text('$targetDigit', style: style);
    }

    final pos = _direction > 0
        ? startDigit + t * steps
        : startDigit - t * steps;

    final int currentDigit;
    final int nextDigit;
    final double offsetCurrent;
    final double offsetNext;

    if (_direction > 0) {
      final floorPos = pos.floor();
      final frac = pos - floorPos;
      currentDigit = ((floorPos % 10) + 10) % 10;
      nextDigit = (currentDigit + 1) % 10;
      offsetCurrent = -frac;
      offsetNext = 1.0 - frac;
    } else {
      final ceilPos = pos.ceil();
      final frac = ceilPos - pos;
      currentDigit = ((ceilPos % 10) + 10) % 10;
      nextDigit = (currentDigit - 1 + 10) % 10;
      offsetCurrent = frac;
      offsetNext = frac - 1.0;
    }

    return ClipRect(
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          FractionalTranslation(
            translation: Offset(0, offsetCurrent),
            child: Text('$currentDigit', style: style),
          ),
          FractionalTranslation(
            translation: Offset(0, offsetNext),
            child: Text('$nextDigit', style: style),
          ),
        ],
      ),
    );
  }
}
