import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 36 · Boost (Boost.dc.html).
class BoostScreen extends ConsumerWidget {
  const BoostScreen({super.key});

  static const cost = 30;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinsProvider);
    return OrbitScreen(
      gap: 16,
      children: [
        OrbitTopBar(
          title: 'Boost',
          onBack: () => goBack(context, Routes.settings),
          trailing: HeaderCoinChip(balance: coins),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 200,
          child: Stack(
            alignment: Alignment.center,
            children: [
              const RadarPing(size: 140, color: OrbitColors.magenta),
              const RadarPing(
                size: 140,
                color: OrbitColors.cyan,
                delay: Duration(milliseconds: 1200),
              ),
              NeonGlow(
                borderRadius: BorderRadius.circular(60),
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: OrbitGradients.action,
                  ),
                  child: const Icon(
                    Icons.rocket_launch_rounded,
                    size: 54,
                    color: OrbitColors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        const ShimmerHeading(
          [ShimmerSpan('Be seen first')],
          size: 26,
          textAlign: TextAlign.center,
        ),
        Text(
          'Your profile goes to the top of Discover for people nearby for '
          '30 minutes.',
          textAlign: TextAlign.center,
          style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
        ),
        Row(
          spacing: 8,
          children: [
            for (final (v, l, gold) in const [
              ('30 min', 'How long', false),
              ('Up to 10x', 'More views', false),
              ('30', 'Coins', true),
            ])
              Expanded(
                child: NeonCard(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Column(
                    spacing: 4,
                    children: [
                      Text(
                        v,
                        style: OrbitText.display(
                          size: 16,
                          color: gold ? OrbitColors.gold : OrbitColors.cyan,
                        ),
                      ),
                      Text(
                        l,
                        style: OrbitText.body(
                          size: 12,
                          color: OrbitColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        const Spacer(),
        NeonButton(
          label: 'Boost for $cost coins',
          leading: const CoinIcon(size: 18),
          onPressed: () {
            if (!ref.read(coinsProvider.notifier).spend(cost)) {
              context.push(Routes.outOfCoins);
              return;
            }
            showOrbitToast(context, "You're boosted for 30 minutes");
            context.go(Routes.discover);
          },
        ),
        Text(
          '"Up to 10x" is an example until you have real numbers.',
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 11, color: OrbitColors.muted),
        ),
      ],
    );
  }
}
