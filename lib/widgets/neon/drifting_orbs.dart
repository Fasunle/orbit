import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';
import 'motion.dart';

/// One blurred light behind the content. Offsets follow CSS absolute
/// positioning against the full screen.
class Orb {
  const Orb({
    required this.color,
    required this.opacity,
    required this.diameter,
    this.left,
    this.top,
    this.right,
    this.bottom,
    this.blur = 90,
    this.drift = true,
  });

  final Color color;
  final double opacity;
  final double diameter;
  final double? left;
  final double? top;
  final double? right;
  final double? bottom;

  /// CSS `filter: blur(Npx)`, a Gaussian standard deviation.
  final double blur;
  final bool drift;
}

/// Two large blurred circles (violet 35%, magenta 22%, blur 90) behind the
/// content, drifting 24 px right and 36 px up with scale 1.12 over 11 s,
/// alternating. Put it in a `Positioned.fill`.
class DriftingOrbs extends StatelessWidget {
  const DriftingOrbs({super.key, this.orbs = defaults});

  final List<Orb> orbs;

  static const defaults = [
    Orb(
      color: OrbitColors.violet,
      opacity: 0.35,
      diameter: 320,
      right: -120,
      top: -80,
    ),
    Orb(
      color: OrbitColors.magenta,
      opacity: 0.22,
      diameter: 260,
      left: -110,
      bottom: 60,
    ),
  ];

  static const _period = Duration(seconds: 11);

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final orb in orbs)
              Positioned(
                left: orb.left,
                top: orb.top,
                right: orb.right,
                bottom: orb.bottom,
                width: orb.diameter,
                height: orb.diameter,
                child: _drift(
                  orb,
                  RepaintBoundary(
                    child: CustomPaint(painter: _OrbPainter(orb)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _drift(Orb orb, Widget child) {
    if (!orb.drift) return child;
    return NeonLoop(
      duration: _period,
      curve: Curves.easeInOut,
      reverse: true,
      child: child,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(24 * t, -36 * t),
        child: Transform.scale(scale: 1 + 0.12 * t, child: child),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  const _OrbPainter(this.orb);
  final Orb orb;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2,
      Paint()
        ..color = orb.color.withValues(alpha: orb.opacity)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, orb.blur),
    );
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.orb != orb;
}
