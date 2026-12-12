import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Tap target that sinks slightly while pressed and gives a light haptic
/// tick, so buttons feel physical instead of flashing a splash.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.child,
    required this.onTap,
    this.pressedScale = 0.97,
    this.builder,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double pressedScale;

  /// Optional: rebuild the child with the pressed flag (for pressed fills).
  final Widget Function(BuildContext context, bool pressed, Widget child)?
      builder;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _pressed = false;

  void _set(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final still = reduceMotion(context);
    final child = widget.builder?.call(context, _pressed, widget.child) ??
        widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _set(true) : null,
      onTapUp: enabled ? (_) => _set(false) : null,
      onTapCancel: enabled ? () => _set(false) : null,
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onTap!();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed && !still ? widget.pressedScale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: child,
      ),
    );
  }
}
