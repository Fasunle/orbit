import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 37 · Coins added (CoinBurst.dc.html).
class CoinBurstScreen extends ConsumerWidget {
  const CoinBurstScreen({super.key, this.added = 300});
  final int added;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balance = ref.watch(coinsProvider);
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 32),
      background: const [Positioned.fill(child: CoinRain())],
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 16,
            children: [
              const CoinIcon(size: 120, glowRadius: 30),
              Semantics(
                liveRegion: true,
                child: Text(
                  '+$added',
                  style: OrbitText.display(
                    size: 48,
                    color: OrbitColors.gold,
                    shadows: const [
                      Shadow(color: Color(0xBFFFC83D), blurRadius: 18),
                    ],
                  ),
                ),
              ),
              const ShimmerHeading(
                [ShimmerSpan('Coins added')],
                size: 26,
                textAlign: TextAlign.center,
              ),
              Text(
                'Your balance is now $balance coins. Connect, message and '
                'boost whenever you like.',
                textAlign: TextAlign.center,
                style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
              ),
              NeonCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                radius: 22,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 10,
                  children: [
                    const CoinIcon(size: 20),
                    Text(
                      '$added-coin pack',
                      style: OrbitText.body(size: 13, weight: FontWeight.w600),
                    ),
                    Text(
                      'Receipt sent to your email',
                      style: OrbitText.body(size: 12, color: OrbitColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        NeonButton(
          label: 'Start connecting',
          onPressed: () => context.go(Routes.discover),
        ),
      ],
    );
  }
}
