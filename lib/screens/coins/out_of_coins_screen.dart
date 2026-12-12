import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';
import 'coins_screen.dart';

/// Screen 7 · Out of coins, a bottom sheet over the chat (OutOfCoins.dc.html).
class OutOfCoinsScreen extends ConsumerWidget {
  const OutOfCoinsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pack = coinPacks[1];
    return Scaffold(
      backgroundColor: const Color(0xE6050410),
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onTap: () => goBack(context, Routes.chats),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                22,
                12,
                22,
                24 + MediaQuery.paddingOf(context).bottom,
              ),
              decoration: const BoxDecoration(
                color: OrbitColors.surface1,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: OrbitColors.border2)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 5,
                      decoration: BoxDecoration(
                        color: OrbitColors.border2,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  const Center(child: CoinIcon(size: 64, glowRadius: 18)),
                  const ShimmerHeading(
                    [ShimmerSpan("You're out of coins")],
                    size: 22,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    'Top up to keep chatting with Adaeze. Your conversation '
                    'is saved and waiting.',
                    textAlign: TextAlign.center,
                    style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
                  ),
                  NeonCard(
                    padding: const EdgeInsets.all(14),
                    borderColor: OrbitColors.gold,
                    color: OrbitColors.goldPanel,
                    child: Row(
                      spacing: 12,
                      children: [
                        const CoinIcon(size: 30),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            spacing: 2,
                            children: [
                              Text(
                                '${pack.coins} coins',
                                style: OrbitText.body(
                                  size: 15,
                                  weight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                'Most picked pack',
                                style: OrbitText.body(
                                  size: 12,
                                  color: OrbitColors.cyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '[PRICE]',
                          style: OrbitText.body(
                            weight: FontWeight.w600,
                            color: OrbitColors.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  NeonButton(
                    label: 'Buy ${pack.coins} coins',
                    onPressed: () => buyPack(context, ref, pack),
                  ),
                  SecondaryButton(
                    label: 'See all packs and plans',
                    onPressed: () => context.pushReplacement(Routes.coins),
                  ),
                  LinkButton(
                    'Not now',
                    size: 14,
                    weight: FontWeight.w600,
                    onPressed: () => goBack(context, Routes.chats),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
