import 'package:flutter/widgets.dart';

import '../../theme/tokens.dart';
import 'motion.dart';

/// The two pulsing glows from the mockups' keyframes.
enum NeonGlowPalette {
  /// `nGlow`: cyan (0 0 10 + 0 0 26 at 45%) to magenta (0 0 16 + 0 0 44 at
  /// 60%), 3 s ease-in-out loop.
  action(
    period: Duration(milliseconds: 3000),
    from: [
      BoxShadow(color: OrbitColors.cyan, blurRadius: 10),
      BoxShadow(color: Color(0x7322E4FF), blurRadius: 26),
    ],
    to: [
      BoxShadow(color: OrbitColors.magenta, blurRadius: 16),
      BoxShadow(color: Color(0x99D61F73), blurRadius: 44),
    ],
  ),


  /// `nGlowGold`: coins, 2.6 s ease-in-out loop.
  gold(
    period: Duration(milliseconds: 2600),
    from: [
      BoxShadow(color: Color(0xB3FFC83D), blurRadius: 12),
      BoxShadow(color: Color(0x59FFC83D), blurRadius: 30),
    ],
    to: [
      BoxShadow(color: Color(0xF2FFC83D), blurRadius: 22),
      BoxShadow(color: Color(0x80FFC83D), blurRadius: 56),
    ],
  );

  const NeonGlowPalette({
    required this.period,
    required this.from,
    required this.to,
  });

  final Duration period;
  final List<BoxShadow> from;
  final List<BoxShadow> to;

  List<BoxShadow> at(double t) => BoxShadow.lerpList(from, to, t)!;
}

/// Wraps any shape in a pulsing neon glow. The still state (reduce motion) is
/// the first keyframe, so the neon look stays without movement.
class NeonGlow extends StatelessWidget {
  const NeonGlow({
    super.key,
    required this.child,
    required this.borderRadius,
    this.palette = NeonGlowPalette.action,
    this.period,
    this.delay = Duration.zero,
    this.enabled = true,
  });

  final Widget child;
  final BorderRadius borderRadius;
  final NeonGlowPalette palette;

  /// Overrides the palette's loop length (for example 2.4 s on Matching).
  final Duration? period;
  final Duration delay;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (!enabled) return child;
    final full = period ?? palette.period;
    return NeonLoop(
      duration: full ~/ 2,
      reverse: true,
      curve: Curves.easeInOut,
      delay: delay,
      child: child,
      builder: (context, t, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: palette.at(t),
        ),
        child: child,
      ),
    );
  }
}
