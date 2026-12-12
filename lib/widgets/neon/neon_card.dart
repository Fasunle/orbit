import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';

/// Surface 1 with a 1 px #3A2F6E border, a cyan inner top highlight at 28%
/// and an outer violet glow (blur 22 at 16%).
///
/// CSS: `box-shadow: inset 0 1px 0 rgba(34,228,255,.28), 0 0 22px
/// rgba(106,61,245,.16)`. Flutter has no inset shadow, so the highlight is
/// painted as the 1 px crescent it produces along the inner top edge.
class NeonCard extends StatelessWidget {
  const NeonCard({
    super.key,
    this.child,
    this.padding,
    this.radius = OrbitRadii.card,
    this.color = OrbitColors.surface1,
    this.borderColor = OrbitColors.cardBorder,
    this.borderWidth = 1,
    this.width,
    this.height,
    this.alignment,
  });

  final Widget? child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final Color color;
  final Color borderColor;
  final double borderWidth;
  final double? width;
  final double? height;
  final AlignmentGeometry? alignment;

  static const glow = [BoxShadow(color: Color(0x296A3DF5), blurRadius: 22)];

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: InsetHighlightPainter(
        radius: radius,
        inset: borderWidth,
      ),
      child: Container(
        width: width,
        height: height,
        padding: padding,
        alignment: alignment,
        decoration: BoxDecoration(
          color: color,
          border: Border.all(color: borderColor, width: borderWidth),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: glow,
        ),
        child: child,
      ),
    );
  }
}

/// Paints `inset 0 1px 0 <color>` inside a rounded rectangle.
class InsetHighlightPainter extends CustomPainter {
  const InsetHighlightPainter({
    required this.radius,
    this.inset = 1,
    this.color = const Color(0x4722E4FF),
  });

  final double radius;

  /// Border width: inset shadows start inside the border.
  final double inset;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final inner = outer.deflate(inset);
    final crescent = Path.combine(
      PathOperation.difference,
      Path()..addRRect(inner),
      Path()..addRRect(inner.shift(const Offset(0, 1))),
    );
    canvas.drawPath(crescent, Paint()..color = color);
  }

  @override
  bool shouldRepaint(InsetHighlightPainter old) =>
      old.radius != radius || old.inset != inset || old.color != color;
}
