import 'package:flutter/widgets.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';

/// Gradient circle with an initial, a 2 px cyan ring at 35% and a magenta
/// glow (`0 0 0 2px rgba(34,228,255,.35), 0 0 18px rgba(214,31,115,.4)`).
class GlowAvatar extends StatelessWidget {
  const GlowAvatar({
    super.key,
    required this.initial,
    this.size = 48,
    this.colors = OrbitGradients.violetMagenta,
    this.glow = true,
    this.fontSize,
  });

  final String initial;
  final double size;

  /// Two colours for the 160deg gradient.
  final List<Color> colors;

  /// The ring and magenta glow. Off for plain list avatars.
  final bool glow;

  /// Defaults to the mockups' ratio (36 → 15, 48 → 20, 96 → 40).
  final double? fontSize;

  static const ringAndGlow = [
    BoxShadow(color: Color(0x5922E4FF), spreadRadius: 2),
    BoxShadow(color: Color(0x66D61F73), blurRadius: 18),
  ];

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: OrbitGradients.card(colors),
          boxShadow: glow ? ringAndGlow : null,
        ),
        child: Text(
          initial,
          style: OrbitText.display(
            size: fontSize ?? (size * 5 / 12).roundToDouble(),
            height: 1,
          ),
        ),
      ),
    );
  }
}
