import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../services/device_services.dart';
import '../../state/app_state.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// A coin pack in the store.
typedef CoinPack = ({String id, int coins, String tag});

const coinPacks = <CoinPack>[
  (id: 'pack_100', coins: 100, tag: 'Starter'),
  (id: 'pack_300', coins: 300, tag: 'Most picked'),
  (id: 'pack_800', coins: 800, tag: 'For big plans'),
];

/// Buys [pack] through the stubbed payment service, adds the coins and
/// opens Coins added. Shared by the store and Out of coins.
Future<void> buyPack(BuildContext context, WidgetRef ref, CoinPack pack) async {
  final ok = await ref.read(paymentServiceProvider).purchase(pack.id);
  if (!context.mounted) return;
  if (!ok) {
    showOrbitToast(context, 'Payment did not go through', error: true);
    return;
  }
  ref.read(coinsProvider.notifier).add(pack.coins);
  context.pushReplacement('${Routes.coinBurst}?added=${pack.coins}');
}

/// Screen 6 · Coin store and plans (Coins.dc.html).
class CoinsScreen extends ConsumerWidget {
  const CoinsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinsProvider);
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Coins',
          onBack: () => goBack(context, Routes.discover),
          trailing: IconButton(
            tooltip: 'Wallet',
            onPressed: () => context.push(Routes.wallet),
            icon: const Icon(
              Icons.account_balance_wallet_outlined,
              color: OrbitColors.white,
            ),
          ),
        ),
        NeonCard(
          padding: const EdgeInsets.all(16),
          color: OrbitColors.goldPanel,
          borderColor: const Color(0x80FFC83D),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              Text(
                'Your balance',
                style: OrbitText.body(size: 12, color: const Color(0xFFE9D9A8)),
              ),
              Row(
                spacing: 10,
                children: [
                  const CoinIcon(size: 30, glowRadius: 8),
                  Text(
                    '$coins coins',
                    style: OrbitText.display(size: 26, color: OrbitColors.gold),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final t in const [
                    'Connect · 10',
                    'Message · 1',
                    'Boost · 30',
                  ])
                    TagPill(
                      t,
                      height: 24,
                      color: const Color(0xFFE9D9A8),
                      background: OrbitColors.tintGoldDeep,
                      borderColor: const Color(0x40FFC83D),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SectionLabel('Plans'),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: _PlanCard(
                title: 'Monthly',
                onTap: () => _buyPlan(context, ref, 'plan_monthly'),
              ),
            ),
            Expanded(
              child: _PlanCard(
                title: '3 months',
                badge: 'Best value',
                highlighted: true,
                onTap: () => _buyPlan(context, ref, 'plan_quarterly'),
              ),
            ),
          ],
        ),
        const SectionLabel('Coin packs'),
        GroupCard(
          indent: 0,
          children: [
            for (final p in coinPacks)
              InkWell(
                onTap: () => buyPack(context, ref, p),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      const CoinIcon(size: 28),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          spacing: 2,
                          children: [
                            Text(
                              '${p.coins} coins',
                              style: OrbitText.body(
                                size: 15,
                                weight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              p.tag,
                              style: OrbitText.body(
                                size: 12,
                                color: p.coins == 300
                                    ? OrbitColors.cyan
                                    : OrbitColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const TagPill(
                        '[PRICE]',
                        height: 32,
                        fontSize: 13,
                        color: OrbitColors.gold,
                        borderColor: OrbitColors.gold,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        Text(
          'Paid through your App Store or Google Play account. Plans renew '
          'until you cancel.',
          style: OrbitText.body(size: 12, height: 1.5, color: OrbitColors.muted),
        ),
        Center(
          child: LinkButton(
            'Restore purchases',
            color: OrbitColors.cyan,
            weight: FontWeight.w600,
            onPressed: () => showOrbitToast(context, 'Purchases restored'),
          ),
        ),
      ],
    );
  }

  Future<void> _buyPlan(BuildContext context, WidgetRef ref, String id) async {
    final ok = await ref.read(paymentServiceProvider).purchase(id);
    if (!context.mounted) return;
    showOrbitToast(
      context,
      ok ? 'Plan active. Coins arrive every month.' : 'Payment failed',
      error: !ok,
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.onTap,
    this.badge,
    this.highlighted = false,
  });

  final String title;
  final VoidCallback onTap;
  final String? badge;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final card = NeonCard(
      padding: const EdgeInsets.all(14),
      borderColor: highlighted ? OrbitColors.magenta : OrbitColors.cardBorder,
      borderWidth: highlighted ? 1.5 : 1,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: OrbitText.body(weight: FontWeight.w600)),
              if (badge != null)
                TagPill(
                  badge!,
                  height: 20,
                  fontSize: 10,
                  background: OrbitColors.magenta,
                ),
            ],
          ),
          Text('[PRICE]', style: OrbitText.display(size: 18)),
          Text(
            '[X] coins each month',
            style: OrbitText.body(size: 12, color: OrbitColors.muted),
          ),
        ],
      ),
    );
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: highlighted
            ? NeonGlow(borderRadius: BorderRadius.circular(18), child: card)
            : card,
      ),
    );
  }
}
