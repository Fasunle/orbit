import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/neon_icon_button.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Dev page showing every neon widget, to check timings against
/// MotionKit.dc.html and the still state with reduce motion on.
class NeonWidgetsPage extends StatefulWidget {
  const NeonWidgetsPage({super.key});

  @override
  State<NeonWidgetsPage> createState() => _NeonWidgetsPageState();
}

class _NeonWidgetsPageState extends State<NeonWidgetsPage> {
  final _rain = GlobalKey<CoinRainState>();

  @override
  Widget build(BuildContext context) {
    final label = OrbitText.sectionLabel();
    return OrbitScreen(
      gap: 14,
      background: [Positioned.fill(child: CoinRain(key: _rain))],
      children: [
        Row(
          spacing: 12,
          children: [
            NeonIconButton(
              icon: OrbitIcons.back(),
              semanticLabel: 'Back',
              onPressed: () => goBack(context, Routes.gallery),
            ),
            Expanded(child: ShimmerHeading.text('Neon widgets', size: 22)),
          ],
        ),
        Text(
          reduceMotion(context)
              ? 'Reduce motion is on: everything is still.'
              : 'Turn on reduce motion to check the still states.',
          style: OrbitText.body(size: 12, color: OrbitColors.muted),
        ),
        Text('NEON BUTTON', style: label),
        NeonButton(label: 'Continue', onPressed: () {}),
        Text('NEON CARD', style: label),
        NeonCard(
          padding: const EdgeInsets.all(16),
          child: Text('Surface 1, #3A2F6E border', style: OrbitText.body()),
        ),
        Text('COINS AND AVATARS', style: label),
        Row(
          spacing: 16,
          children: [
            const CoinChip(balance: 120),
            const GlowAvatar(initial: 'K', size: 48),
            const GlowAvatar(
              initial: 'A',
              size: 40,
              colors: OrbitGradients.tealViolet,
              glow: false,
            ),
            const CoinIcon(size: 30, glowRadius: 6),
          ],
        ),
        Text('RADAR PING · ORBIT SPIN · FLICKER', style: label),
        SizedBox(
          height: 80,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              const SizedBox.square(
                dimension: 56,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    RadarPing(size: 40, color: OrbitColors.cyan),
                    RadarPing(
                      size: 40,
                      color: OrbitColors.magenta,
                      delay: Duration(milliseconds: 1200),
                    ),
                    SizedBox.square(
                      dimension: 12,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: OrbitColors.cyan,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const OrbitSpinner(),
              NeonFlicker(
                'On',
                style: OrbitText.display(size: 20, weight: FontWeight.w600),
              ),
            ],
          ),
        ),
        Text('COIN RAIN', style: label),
        NeonButton(
          label: 'Replay coin rain',
          onPressed: () => _rain.currentState?.replay(),
        ),
      ],
    );
  }
}
