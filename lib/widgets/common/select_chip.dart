import 'package:material_ui/material_ui.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../neon/pressable.dart';

/// Selectable chip, 36 high. Matches the primary button language:
/// on is a deep plasma core with a cyan edge, a check mark and a soft violet
/// halo; off is dark glass with a faint edge.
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

  static const _radius = 12.0;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(_radius);
    return Semantics(
      button: true,
      selected: selected,
      child: Pressable(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          height: OrbitSizes.chipHeight,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: r,
            gradient: LinearGradient(
              begin: const Alignment(-1, -0.4),
              end: const Alignment(1, 0.4),
              colors: selected
                  ? OrbitGradients.plasma
                  : const [Color(0xFF1A1838), Color(0xFF100F26), Color(0xFF100F26)],
            ),
            border: Border.all(
              color: selected
                  ? const Color(0xB322E4FF)
                  : const Color(0xFF2A2750),
            ),
            boxShadow: selected
                ? const [
                    BoxShadow(
                      color: Color(0x665A32F0),
                      blurRadius: 18,
                      spreadRadius: -4,
                      offset: Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: selected
                    ? const Icon(
                        Icons.check_rounded,
                        size: 15,
                        color: OrbitColors.cyan,
                      )
                    : const SizedBox.shrink(),
              ),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: OrbitText.body(
                    size: 13,
                    weight: selected ? FontWeight.w600 : FontWeight.w500,
                    letterSpacing: 0.2,
                    color: selected ? OrbitColors.white : OrbitColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
