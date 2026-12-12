import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';
import 'motion.dart';

/// Orbit spin (`nSpin` / `nSpinBack`): a circle whose border is coloured on
/// some sides only, turning at a constant speed. Linear, 1.6 to 4.5 s per
/// turn. Uses a plain AnimationController and a painter.
class OrbitSpinner extends StatefulWidget {
  const OrbitSpinner({
    super.key,
    this.size = 44,
    this.strokeWidth = 2,
    this.top = OrbitColors.cyan,
    this.right = OrbitColors.shimmerPink,
    this.bottom,
    this.left,
    this.period = const Duration(milliseconds: 1600),
    this.clockwise = true,
    this.glowColor,
  });

  final double size;
  final double strokeWidth;
  final Color? top;
  final Color? right;
  final Color? bottom;
  final Color? left;
  final Duration period;
  final bool clockwise;

  /// `filter: drop-shadow(0 0 10px <color>)`, as on the Boost rings.
  final Color? glowColor;

  @override
  State<OrbitSpinner> createState() => _OrbitSpinnerState();
}

class _OrbitSpinnerState extends State<OrbitSpinner>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.period);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(OrbitSpinner old) {
    super.didUpdateWidget(old);
    if (old.period != widget.period) {
      _controller.duration = widget.period;
      _controller.stop();
      _sync();
    }
  }

  void _sync() {
    if (reduceMotion(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final turns = widget.clockwise
        ? _controller.view
        : Tween<double>(begin: 0, end: -1).animate(_controller);
    return IgnorePointer(
      child: RotationTransition(
        turns: turns,
        child: CustomPaint(
          size: Size.square(widget.size),
          painter: _ArcPainter(
            strokeWidth: widget.strokeWidth,
            sides: [widget.top, widget.right, widget.bottom, widget.left],
            glowColor: widget.glowColor,
          ),
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  const _ArcPainter({
    required this.strokeWidth,
    required this.sides,
    this.glowColor,
  });

  final double strokeWidth;

  /// Top, right, bottom, left. A CSS border side on a circle covers the
  /// 90-degree arc centred on that side.
  final List<Color?> sides;
  final Color? glowColor;

  static const _starts = [
    -0.75 * math.pi,
    -0.25 * math.pi,
    0.25 * math.pi,
    0.75 * math.pi,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(strokeWidth / 2);
    Paint stroke(Color color) => Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = color;
    for (var i = 0; i < 4; i++) {
      final color = sides[i];
      if (color == null) continue;
      if (glowColor != null) {
        canvas.drawArc(
          rect,
          _starts[i],
          math.pi / 2,
          false,
          stroke(glowColor!)
            ..maskFilter = MaskFilter.blur(
              BlurStyle.normal,
              Shadow.convertRadiusToSigma(10),
            ),
        );
      }
      canvas.drawArc(rect, _starts[i], math.pi / 2, false, stroke(color));
    }
  }

  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.strokeWidth != strokeWidth ||
      old.glowColor != glowColor ||
      !_sameSides(old.sides, sides);

  static bool _sameSides(List<Color?> a, List<Color?> b) {
    for (var i = 0; i < 4; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
