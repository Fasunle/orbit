import 'package:material_ui/material_ui.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../neon/pressable.dart';

/// Secondary button: dark glass with a cool cyan-to-violet hairline edge.
/// Pass [borderColor] for a solid edge (for example red on destructive
/// actions).
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.background = const Color(0x00000000),
    this.foreground = OrbitColors.white,
    this.borderColor = OrbitColors.border2,
    this.leading,
    this.height = OrbitSizes.buttonHeightSmall,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color background;
  final Color foreground;
  final Color borderColor;
  final Widget? leading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(OrbitRadii.buttonCore);
    final hairline = borderColor == OrbitColors.border2;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      child: Pressable(
        onTap: onPressed,
        builder: (context, pressed, child) => Container(
          // Outer box paints the gradient edge; inner box the glass.
          padding: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            borderRadius: r,
            color: hairline ? null : borderColor,
            gradient: hairline
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0x9922E4FF),
                      Color(0x553B3766),
                      Color(0x997B5CFF),
                    ],
                  )
                : null,
          ),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(OrbitRadii.buttonCore - 1),
              color: background.a == 0 ? null : background,
              gradient: background.a == 0
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: pressed
                          ? const [Color(0xFF1A1838), Color(0xFF12102A)]
                          : const [Color(0xFF1C1A3C), Color(0xFF0F0E24)],
                    )
                  : null,
            ),
            child: child,
          ),
        ),
        child: SizedBox(
          height: height - 2,
          width: double.infinity,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              ?leading,
              Text(
                label,
                style: OrbitText.body(
                  weight: FontWeight.w600,
                  letterSpacing: 0.3,
                  color: foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
