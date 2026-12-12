import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import 'motion.dart';

/// One run of text in a [ShimmerHeading]. A run with a [color] is drawn solid
/// in that colour (the mockups' `<span style="color: #22E4FF">`); the rest
/// shows the moving gradient.
class ShimmerSpan {
  const ShimmerSpan(this.text, {this.color});
  final String text;
  final Color? color;
}

/// Gradient text (cyan to #B06BFF to #FF4FA3) sliding every 4 s, with a soft
/// violet drop shadow. Used on the main heading of each screen.
///
/// Follows the CSS `.nText` rule: the gradient is twice the heading box wide
/// and moves one full width per loop, so it repeats without a seam.
class ShimmerHeading extends StatelessWidget {
  const ShimmerHeading(
    this.spans, {
    super.key,
    required this.size,
    this.weight = FontWeight.w800,
    this.height = 1.15,
    this.textAlign = TextAlign.start,
    this.glow = true,
  });

  ShimmerHeading.text(
    String text, {
    Key? key,
    required double size,
    FontWeight weight = FontWeight.w800,
    double height = 1.15,
    TextAlign textAlign = TextAlign.start,
    bool glow = true,
  }) : this(
          [ShimmerSpan(text)],
          key: key,
          size: size,
          weight: weight,
          height: height,
          textAlign: textAlign,
          glow: glow,
        );

  final List<ShimmerSpan> spans;
  final double size;
  final FontWeight weight;
  final double height;
  final TextAlign textAlign;

  /// `filter: drop-shadow(0 0 10px rgba(176,107,255,.55))`.
  final bool glow;

  static const _period = Duration(seconds: 4);
  static const _stops = [0.0, 1 / 3, 2 / 3, 1.0];
  static const _glow = [Shadow(color: Color(0x8CB06BFF), blurRadius: 10)];

  Widget _layer(Color Function(ShimmerSpan) colorOf, {List<Shadow>? shadows}) {
    final base = OrbitText.display(size: size, weight: weight, height: height);
    return Text.rich(
      TextSpan(
        children: [
          for (final s in spans)
            TextSpan(
              text: s.text,
              style: base.copyWith(color: colorOf(s), shadows: shadows),
            ),
        ],
      ),
      textAlign: textAlign,
    );
  }

  static Shader _shader(Rect bounds, double t) {
    final period = bounds.width * 2;
    final x = bounds.left + t * period;
    return ui.Gradient.linear(
      Offset(x, 0),
      Offset(x + period, 0),
      OrbitGradients.shimmerColors,
      _stops,
      TileMode.repeated,
    );
  }

  @override
  Widget build(BuildContext context) {
    const clear = Color(0x00000000);
    return Semantics(
      header: true,
      label: spans.map((s) => s.text).join(),
      child: ExcludeSemantics(
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            if (glow) _layer((_) => clear, shadows: _glow),
            NeonLoop(
              duration: _period,
              builder: (context, t, child) => ShaderMask(
                blendMode: BlendMode.srcIn,
                shaderCallback: (bounds) => _shader(bounds, t),
                child: child,
              ),
              child: _layer(
                (s) => s.color == null ? OrbitColors.white : clear,
              ),
            ),
            _layer((s) => s.color ?? clear),
          ],
        ),
      ),
    );
  }
}
