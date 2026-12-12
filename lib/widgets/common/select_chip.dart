import 'package:material_ui/material_ui.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../neon/neon_card.dart';

/// Selectable chip, 36 high, radius 18. On: action gradient with a magenta
/// glow. Off: neon card with muted text.
class SelectChip extends StatelessWidget {
  const SelectChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  static const _onGlow = [BoxShadow(color: Color(0x80D61F73), blurRadius: 12)];

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(OrbitRadii.chip);
    final content = Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        borderRadius: r,
        child: Container(
          height: OrbitSizes.chipHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(
            label,
            style: OrbitText.body(
              size: 13,
              weight: FontWeight.w500,
              color: selected ? OrbitColors.white : OrbitColors.muted,
            ),
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: selected
          ? DecoratedBox(
              decoration: BoxDecoration(
                gradient: OrbitGradients.action,
                borderRadius: r,
                boxShadow: _onGlow,
              ),
              child: content,
            )
          : NeonCard(radius: OrbitRadii.chip, child: content),
    );
  }
}
