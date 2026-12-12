import 'package:material_ui/material_ui.dart';

import '../../theme/tokens.dart';
import '../neon/drifting_orbs.dart';

/// The 390 x 844 frame every mockup starts from: the dark ground, the
/// drifting orbs, any absolutely placed decoration, and a padded column with
/// a fixed gap between items.
///
/// The column scrolls when a phone is shorter than the mockup, and `Spacer`
/// children still push content apart (the HTML's `flex: 1`) when it fits.
class OrbitScreen extends StatelessWidget {
  const OrbitScreen({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 20, 20, 24),
    this.gap = 0,
    this.orbs = DriftingOrbs.defaults,
    this.background = const [],
    this.crossAxisAlignment = CrossAxisAlignment.stretch,
  });

  final List<Widget> children;
  final EdgeInsets padding;

  /// CSS `gap` of the root flex column.
  final double gap;
  final List<Orb> orbs;

  /// Positioned decoration placed against the full screen, between the orbs
  /// and the content (the HTML's `position: absolute` elements).
  final List<Widget> background;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbitColors.bg,
      body: Stack(
        children: [
          if (orbs.isNotEmpty) Positioned.fill(child: DriftingOrbs(orbs: orbs)),
          ...background,
          SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: padding,
                    child: Column(
                      crossAxisAlignment: crossAxisAlignment,
                      spacing: gap,
                      children: children,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
