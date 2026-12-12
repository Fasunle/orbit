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

/// Screen 15 · Wallet (Wallet.dc.html).
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  static const _history = [
    (Icons.link_rounded, 'Connected with Adaeze', 'Today, 21:40', -10),
    (Icons.card_giftcard_rounded, 'Invite reward: Ife', 'Today, 20:12', 20),
    (Icons.chat_bubble_outline_rounded, '4 messages', 'Today', -4),
    (Icons.sell_outlined, 'Sold 200 coins', 'Yesterday · to cash', -200),
    (Icons.shopping_bag_outlined, 'Bought 300 coins', 'Mon · App Store', 300),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinsProvider);
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Wallet',
          onBack: () => goBack(context, Routes.settings),
        ),
        NeonCard(
          padding: const EdgeInsets.all(16),
          color: OrbitColors.goldPanel,
          borderColor: const Color(0x80FFC83D),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Text(
                'Coin balance',
                style: OrbitText.body(size: 12, color: const Color(0xFFE9D9A8)),
              ),
              Row(
                spacing: 10,
                children: [
                  const CoinIcon(size: 30, glowRadius: 8),
                  Text(
                    '$coins',
                    style: OrbitText.display(size: 30, color: OrbitColors.gold),
                  ),
                ],
              ),
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: 'Bought 80  ·  '),
                    TextSpan(
                      text: 'Earned 60 · can be sold',
                      style: OrbitText.body(size: 12, color: OrbitColors.green),
                    ),
                  ],
                ),
                style: OrbitText.body(size: 12, color: const Color(0xFFE9D9A8)),
              ),
            ],
          ),
        ),
        NeonCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      'Cash from coin sales',
                      style: OrbitText.body(size: 12, color: OrbitColors.muted),
                    ),
                    Text('₦[AMOUNT]', style: OrbitText.display(size: 20)),
                  ],
                ),
              ),
              NeonButton(
                label: 'Cash out',
                height: 40,
                fontSize: 13,
                expand: false,
                horizontalPadding: 16,
                onPressed: () => context.push(Routes.cashOut),
              ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            for (final (icon, label, route) in const [
              (Icons.add_circle_outline_rounded, 'Buy coins', Routes.coins),
              (Icons.sell_outlined, 'Sell coins', Routes.sellCoins),
              (Icons.person_add_alt_rounded, 'Invite', Routes.invite),
              (Icons.receipt_long_outlined, 'Statements', null),
            ])
              Expanded(
                child: TapCard(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  borderColor: OrbitColors.cardBorder,
                  onTap: route == null
                      ? () => showOrbitToast(context, 'Statement emailed to you')
                      : () => context.push(route),
                  child: Column(
                    spacing: 6,
                    children: [
                      Icon(icon, size: 22, color: OrbitColors.cyan),
                      Text(
                        label,
                        textAlign: TextAlign.center,
                        style: OrbitText.body(size: 11),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SectionLabel('History'),
            LinkButton(
              'See all',
              size: 12,
              color: OrbitColors.cyan,
              onPressed: () {},
            ),
          ],
        ),
        GroupCard(
          children: [
            for (final (icon, title, sub, amount) in _history)
              GroupRow(
                icon: icon,
                title: title,
                subtitle: sub,
                iconColor: amount > 0 ? OrbitColors.green : OrbitColors.cyan,
                trailing: Text(
                  amount > 0 ? '+$amount' : '$amount',
                  style: OrbitText.body(
                    weight: FontWeight.w600,
                    color: amount > 0 ? OrbitColors.green : OrbitColors.white,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
