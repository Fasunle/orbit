import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../neon/neon_card.dart';

/// 44 x 44 round icon button on a neon card (back, filters, close).
class NeonIconButton extends StatelessWidget {
  const NeonIconButton({
    super.key,
    required this.icon,
    required this.semanticLabel,
    required this.onPressed,
    this.size = OrbitSizes.touchTarget,
    this.neon = true,
    this.borderColor = OrbitColors.cardBorder,
  });

  final Widget icon;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final double size;

  /// Off for the plain variant (border #2E2A52, no highlight or glow).
  final bool neon;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox.square(dimension: size, child: Center(child: icon)),
      ),
    );
    return Semantics(
      button: true,
      label: semanticLabel,
      child: neon
          ? NeonCard(
              radius: size / 2,
              width: size,
              height: size,
              borderColor: borderColor,
              child: button,
            )
          : Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: OrbitColors.surface1,
                shape: BoxShape.circle,
                border: Border.all(color: borderColor),
              ),
              child: button,
            ),
    );
  }
}
