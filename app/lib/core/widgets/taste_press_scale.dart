import 'package:material_ui/material_ui.dart';

import '../theme/taste_trail_theme.dart';

/// Restrained tactile press-down micro-scale wrapper.
///
/// Uses [Listener] instead of [GestureDetector] so it never competes with
/// child tap handlers (`InkWell`, `GestureDetector`) or parent scroll views.
class TastePressScale extends StatefulWidget {
  const TastePressScale({
    super.key,
    required this.child,
    this.enabled = true,
    this.pressedScale = 0.97,
  });

  final Widget child;
  final bool enabled;
  final double pressedScale;

  @override
  State<TastePressScale> createState() => _TastePressScaleState();
}

class _TastePressScaleState extends State<TastePressScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(covariant TastePressScale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _pressed) {
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final Duration duration = TasteTrailMotion.resolve(
      context,
      TasteTrailMotion.press,
    );

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: widget.enabled && _pressed ? widget.pressedScale : 1.0,
        duration: duration,
        curve: TasteTrailMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}
