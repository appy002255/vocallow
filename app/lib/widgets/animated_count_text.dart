import 'dart:async';

import 'package:flutter/material.dart';

/// Smoothly animates integer transitions with an odometer rolling-digit effect.
///
/// - When increasing (`newValue > oldValue`), only changed/carried digits roll
///   upward (new digit enters from below, old digit exits upward).
/// - When decreasing (`newValue < oldValue`), changed/borrowed digits roll in
///   the opposite direction (new digit enters from above, old digit exits down).
/// - Unchanged higher-place digits remain completely still.
class AnimatedCountText extends StatefulWidget {
  const AnimatedCountText({
    super.key,
    required this.value,
    this.prefix = '',
    this.suffix = '',
    this.style,
    this.duration = const Duration(milliseconds: 360),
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

class _AnimatedCountTextState extends State<AnimatedCountText> {
  static const Cubic _curve = Cubic(0.22, 1.0, 0.36, 1.0);

  late int _displayValue;
  int _direction = 1; // +1 = upward (addition), -1 = downward (subtraction)
  Timer? _delayTimer;

  @override
  void initState() {
    super.initState();
    if (widget.value == 0) {
      _displayValue = 0;
    } else {
      _displayValue = 0;
      _direction = widget.value > 0 ? 1 : -1;
      if (widget.delay > Duration.zero) {
        _delayTimer = Timer(widget.delay, () {
          if (!mounted) return;
          setState(() {
            _displayValue = widget.value;
          });
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          setState(() {
            _displayValue = widget.value;
          });
        });
      }
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedCountText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value) {
      _delayTimer?.cancel();
      _direction = widget.value >= _displayValue ? 1 : -1;
      _displayValue = widget.value;
    }
  }

  @override
  void dispose() {
    _delayTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveStyle = (widget.style ?? DefaultTextStyle.of(context).style)
        .copyWith(fontFeatures: const <FontFeature>[FontFeature.tabularFigures()]);

    final absText = _displayValue.abs().toString();
    final isNegative = _displayValue < 0;
    final digitCount = absText.length;

    return Semantics(
      label: '${widget.prefix}$_displayValue${widget.suffix}',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: <Widget>[
            if (widget.prefix.isNotEmpty)
              Text(widget.prefix, style: effectiveStyle),
            if (isNegative) Text('-', style: effectiveStyle),
            for (int i = 0; i < digitCount; i++)
              _RollingDigitSlot(
                placeFromRight: digitCount - 1 - i,
                digit: absText[i],
                direction: _direction,
                duration: widget.duration,
                curve: _curve,
                style: effectiveStyle,
              ),
            if (widget.suffix.isNotEmpty)
              Text(widget.suffix, style: effectiveStyle),
          ],
        ),
      ),
    );
  }
}

class _RollingDigitSlot extends StatelessWidget {
  const _RollingDigitSlot({
    required this.placeFromRight,
    required this.digit,
    required this.direction,
    required this.duration,
    required this.curve,
    required this.style,
  });

  final int placeFromRight;
  final String digit;
  final int direction;
  final Duration duration;
  final Curve curve;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    // Stagger higher places slightly on carry/borrow for a crisp mechanical feel.
    final slotDuration = Duration(
      milliseconds: duration.inMilliseconds + placeFromRight * 45,
    );

    return ClipRect(
      child: AnimatedSwitcher(
        duration: slotDuration,
        switchInCurve: curve,
        switchOutCurve: curve,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            alignment: Alignment.center,
            children: <Widget>[
              ...previousChildren,
              if (currentChild != null) currentChild,
            ],
          );
        },
        transitionBuilder: (child, animation) {
          final isIncoming =
              child.key == ValueKey<String>('$placeFromRight:$digit');
          final beginOffset = isIncoming
              ? Offset(0, direction > 0 ? 0.85 : -0.85)
              : Offset(0, direction > 0 ? -0.85 : 0.85);

          return SlideTransition(
            position: Tween<Offset>(
              begin: beginOffset,
              end: Offset.zero,
            ).animate(animation),
            child: FadeTransition(
              opacity: animation,
              child: child,
            ),
          );
        },
        child: Text(
          digit,
          key: ValueKey<String>('$placeFromRight:$digit'),
          style: style,
        ),
      ),
    );
  }
}
