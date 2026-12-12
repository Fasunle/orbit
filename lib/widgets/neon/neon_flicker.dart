import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';
import 'motion.dart';

/// Neon flicker (`nFlicker`): live labels only, used once a screen. A 5 s
/// cycle that dips to 55% with no glow at 20% and 63%.
class NeonFlicker extends StatelessWidget {
  const NeonFlicker(
    this.text, {
    super.key,
    required this.style,
    this.textAlign,
  });

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  static const _period = Duration(seconds: 5);
  static const textColor = Color(0xFFE9FCFF);

  /// 1 = fully lit, 0 = dimmed. Linear between the CSS keyframes
  /// `0%,19%,22%,62%,64%,100%` (lit) and `20%,63%` (dim).
  static double intensity(double t) {
    double ramp(double from, double to, double a, double b) =>
        lerpDouble(a, b, (t - from) / (to - from))!;
    if (t >= 0.19 && t < 0.20) return ramp(0.19, 0.20, 1, 0);
    if (t >= 0.20 && t < 0.22) return ramp(0.20, 0.22, 0, 1);
    if (t >= 0.62 && t < 0.63) return ramp(0.62, 0.63, 1, 0);
    if (t >= 0.63 && t < 0.64) return ramp(0.63, 0.64, 0, 1);
    return 1;
  }

  static List<Shadow> _shadows(double k) => [
        Shadow(color: OrbitColors.cyan.withValues(alpha: k), blurRadius: 6),
        Shadow(color: OrbitColors.cyan.withValues(alpha: k), blurRadius: 18),
        Shadow(color: OrbitColors.violet.withValues(alpha: k), blurRadius: 36),
      ];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: text,
      excludeSemantics: true,
      child: NeonLoop(
        duration: _period,
        builder: (context, t, _) {
          final k = intensity(t);
          return Opacity(
            opacity: lerpDouble(0.55, 1, k)!,
            child: Text(
              text,
              textAlign: textAlign,
              style: style.copyWith(color: textColor, shadows: _shadows(k)),
            ),
          );
        },
      ),
    );
  }
}
