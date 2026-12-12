import 'package:material_ui/material_ui.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import 'neon_glow.dart';

/// Primary action: action gradient, radius 28, height 56, pulsing cyan to
/// magenta glow.
class NeonButton extends StatelessWidget {
  const NeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = OrbitSizes.buttonHeight,
    this.radius,
    this.fontSize = 15,
    this.leading,
    this.trailing,
    this.gap = 10,
    this.expand = true,
    this.horizontalPadding = 0,
    this.glow = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;

  /// Defaults to a full pill (half the height).
  final double? radius;
  final double fontSize;
  final Widget? leading;
  final Widget? trailing;
  final double gap;

  /// Fill the available width (the mockups' `width: 100%`).
  final bool expand;
  final double horizontalPadding;
  final bool glow;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(radius ?? height / 2);
    final enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: NeonGlow(
          borderRadius: r,
          enabled: glow && enabled,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: OrbitGradients.action,
              borderRadius: r,
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: onPressed,
                borderRadius: r,
                splashColor: const Color(0x33FFFFFF),
                highlightColor: const Color(0x14FFFFFF),
                child: SizedBox(
                  height: height,
                  width: expand ? double.infinity : null,
                  child: Padding(
                    padding:
                        EdgeInsets.symmetric(horizontal: horizontalPadding),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      spacing: gap,
                      children: [
                        ?leading,
                        Text(
                          label,
                          style: OrbitText.body(
                            size: fontSize,
                            weight: FontWeight.w600,
                          ),
                        ),
                        ?trailing,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
