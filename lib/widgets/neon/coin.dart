import 'package:flutter/widgets.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import 'neon_glow.dart';

/// Gold coin: a gold circle with a darker inner ring (24-unit SVG: r 10 fill
/// #FFC83D, r 6.5 stroke #8A5A00 1.6).
class CoinIcon extends StatelessWidget {
  const CoinIcon({super.key, this.size = 20, this.glowRadius});

  final double size;

  /// Blur of the gold drop shadow, for example 5 in the balance chip and 6 in
  /// the coin rain. Null for no glow.
  final double? glowRadius;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: CustomPaint(
          size: Size.square(size),
          painter: CoinPainter(glowRadius: glowRadius),
        ),
      );
}

class CoinPainter extends CustomPainter {
  const CoinPainter({
    this.glowRadius,
    this.glowColor = const Color(0xBFFFC83D),
  });

  final double? glowRadius;
  final Color glowColor;

  static void paintCoin(
    Canvas canvas,
    Offset center,
    double size, {
    double? glowRadius,
    Color glowColor = const Color(0xBFFFC83D),
    double opacity = 1,
  }) {
    final k = size / 24;
    final alpha = opacity.clamp(0.0, 1.0);
    if (glowRadius != null) {
      canvas.drawCircle(
        center,
        10 * k,
        Paint()
          ..color = glowColor.withValues(alpha: glowColor.a * alpha)
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            Shadow.convertRadiusToSigma(glowRadius),
          ),
      );
    }
    canvas.drawCircle(
      center,
      10 * k,
      Paint()..color = OrbitColors.gold.withValues(alpha: alpha),
    );
    canvas.drawCircle(
      center,
      6.5 * k,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6 * k
        ..color = OrbitColors.coinRing.withValues(alpha: alpha),
    );
  }

  @override
  void paint(Canvas canvas, Size size) => paintCoin(
        canvas,
        size.center(Offset.zero),
        size.shortestSide,
        glowRadius: glowRadius,
        glowColor: glowColor,
      );

  @override
  bool shouldRepaint(CoinPainter old) =>
      old.glowRadius != glowRadius || old.glowColor != glowColor;
}

/// Coin balance chip: gold border, #2A2210 fill and a gold glow pulsing every
/// 2.6 s.
class CoinChip extends StatelessWidget {
  const CoinChip({
    super.key,
    required this.balance,
    this.onTap,
    this.glow = true,
    this.semanticLabel,
  });

  final int balance;
  final VoidCallback? onTap;
  final bool glow;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(22);
    return Semantics(
      button: onTap != null,
      label: semanticLabel ?? 'Coin balance: $balance coins',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: NeonGlow(
          borderRadius: r,
          palette: NeonGlowPalette.gold,
          enabled: glow,
          child: Container(
            height: 44,
            padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
            decoration: BoxDecoration(
              color: OrbitColors.goldPanel,
              border: Border.all(color: OrbitColors.gold),
              borderRadius: r,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                const CoinIcon(size: 20, glowRadius: 5),
                Text(
                  '$balance',
                  style: OrbitText.body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: OrbitColors.gold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
