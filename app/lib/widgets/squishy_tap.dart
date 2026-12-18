import 'package:flutter/material.dart';

import '../theme/marshmallow_theme.dart';

/// Marshmallow tactile press wrapper with 0ms instant pointer response.
///
/// Uses [Listener] so pressing or holding down (`長按`) shrinks immediately to
/// [pressedScale] without waiting for Flutter's gesture arena delay, and
/// springs back with an iOS-like overshoot curve on release.
class SquishyTap extends StatefulWidget {
  const SquishyTap({
    super.key,
    required this.child,
    this.onTap,
    this.pressedScale = 0.95,
    this.enabled = true,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;
  final bool enabled;

  @override
  State<SquishyTap> createState() => _SquishyTapState();
}

class _SquishyTapState extends State<SquishyTap> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || widget.onTap == null) return;
    if (_isPressed != value) {
      setState(() => _isPressed = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && widget.onTap != null;
    return MouseRegion(
      cursor: active ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: active ? (_) => _setPressed(true) : null,
        onPointerUp: active ? (_) => _setPressed(false) : null,
        onPointerCancel: active ? (_) => _setPressed(false) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: active ? widget.onTap : null,
          child: AnimatedScale(
            scale: _isPressed ? widget.pressedScale : 1.0,
            duration: Duration(milliseconds: _isPressed ? 110 : 320),
            curve: _isPressed
                ? Curves.easeOut
                : const Cubic(0.22, 1.35, 0.36, 1.0),
            child: RepaintBoundary(child: widget.child),
          ),
        ),
      ),
    );
  }
}

/// iOS-style sliding pill segmented control (`matchedGeometryEffect` feel).
///
/// The active pill physically glides across from the previous item to the newly
/// selected item while text colors cross-fade smoothly.
class MarshmallowSlidingSegmented<T> extends StatelessWidget {
  const MarshmallowSlidingSegmented({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onSelected,
    this.height = 40,
    this.padding = const EdgeInsets.all(4),
    this.trackColor,
    this.pillColor,
    this.activeTextColor,
    this.inactiveTextColor,
    this.pillShadow,
    this.fontSize = 13,
    this.pageController,
  });

  final List<({T value, String label, IconData? icon})> items;
  final T selectedValue;
  final ValueChanged<T> onSelected;
  final double height;
  final EdgeInsets padding;
  final Color? trackColor;
  final Color? pillColor;
  final Color? activeTextColor;
  final Color? inactiveTextColor;
  final List<BoxShadow>? pillShadow;
  final double fontSize;
  final PageController? pageController;

  @override
  Widget build(BuildContext context) {
    final theme = context.marshmallow;
    final selectedIndex = mathIndex();
    final count = items.length;
    final activeColor = activeTextColor ?? theme.textPrimary;
    final inactiveColor = inactiveTextColor ?? theme.textSecondary;

    Widget buildContent(double? livePage) {
      final pos = livePage ?? selectedIndex.toDouble();
      final alignX = count <= 1
          ? 0.0
          : (-1.0 + (2.0 * pos / (count - 1))).clamp(-1.0, 1.0);

      final pillBox = FractionallySizedBox(
        widthFactor: 1 / count,
        heightFactor: 1,
        child: Container(
          decoration: BoxDecoration(
            color: pillColor ?? theme.bgSurface,
            borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
            boxShadow: pillShadow ?? theme.cardShadow,
          ),
        ),
      );

      return Stack(
        children: <Widget>[
          if (livePage != null)
            Align(
              alignment: Alignment(alignX, 0),
              child: pillBox,
            )
          else
            AnimatedAlign(
              alignment: Alignment(alignX, 0),
              duration: const Duration(milliseconds: 320),
              curve: const Cubic(0.22, 1.0, 0.36, 1.0),
              child: pillBox,
            ),
          Row(
            children: List<Widget>.generate(count, (index) {
              final item = items[index];
              final weight = livePage != null
                  ? (1.0 - (pos - index).abs()).clamp(0.0, 1.0)
                  : (item.value == selectedValue ? 1.0 : 0.0);
              final color = Color.lerp(inactiveColor, activeColor, weight)!;
              final selected = weight >= 0.5;
              return Expanded(
                child: SquishyTap(
                  pressedScale: 0.94,
                  onTap: () => onSelected(item.value),
                  child: Center(
                    child: AnimatedDefaultTextStyle(
                      duration: livePage != null
                          ? Duration.zero
                          : const Duration(milliseconds: 200),
                      style: TextStyle(
                        fontFamily: 'Nunito',
                        fontFamilyFallback: const <String>[
                          'NotoSansTC',
                          'PingFang TC',
                          'Microsoft JhengHei',
                          'sans-serif',
                        ],
                        fontSize: fontSize,
                        fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                        color: color,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          if (item.icon != null) ...<Widget>[
                            Icon(item.icon, size: fontSize + 3, color: color),
                            const SizedBox(width: 5),
                          ],
                          Flexible(
                            child: Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      );
    }

    return Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: trackColor ?? theme.bgSurfaceSecondary,
        borderRadius: BorderRadius.circular(MarshmallowRadii.pill),
      ),
      child: pageController == null
          ? buildContent(null)
          : AnimatedBuilder(
              animation: pageController!,
              builder: (context, _) {
                final hasDims = pageController!.hasClients &&
                    pageController!.position.haveDimensions;
                final livePage = hasDims
                    ? (pageController!.page ?? selectedIndex.toDouble())
                    : selectedIndex.toDouble();
                return buildContent(livePage);
              },
            ),
    );
  }

  int mathIndex() {
    final idx = items.indexWhere((e) => e.value == selectedValue);
    return idx < 0 ? 0 : idx;
  }
}
