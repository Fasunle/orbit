import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/data_providers.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';

/// Screen 14 · Discover: no one left (EmptyDiscover.dc.html).
class EmptyDiscoverScreen extends ConsumerWidget {
  const EmptyDiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinsProvider);
    return TabScreen(
      tab: OrbitTab.discover,
      gap: 16,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const OrbitWordmark(size: 18, spacing: 0.16),
              HeaderCoinChip(balance: coins),
            ],
          ),
        ),
        const Spacer(),
        SizedBox(
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final (d, c, w) in const [
                (220.0, OrbitColors.border1, 1.0),
                (150.0, OrbitColors.border2, 1.0),
                (80.0, OrbitColors.cyan, 1.5),
              ])
                Container(
                  width: d,
                  height: d,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: c, width: w),
                  ),
                ),
              Container(
                width: 220,
                height: 220,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: SweepGradient(
                    startAngle: 0.35,
                    colors: [Color(0x5922E4FF), Color(0x0022E4FF)],
                    stops: [0, 0.25],
                  ),
                ),
              ),
              const GlowAvatar(initial: 'K', size: 48),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Column(
            spacing: 10,
            children: [
              const ShimmerHeading(
                [ShimmerSpan("You've seen everyone nearby")],
                size: 22,
                textAlign: TextAlign.center,
              ),
              Text(
                'New verified people join every day. Widen your search or '
                'bring friends along and earn coins.',
                textAlign: TextAlign.center,
                style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
              ),
            ],
          ),
        ),
        const Spacer(),
        NeonButton(
          label: 'Widen to 30 km',
          onPressed: () {
            final f = ref.read(filtersProvider);
            ref.read(filtersProvider.notifier).update(f.copyWith(distanceKm: 30));
            ref.invalidate(deckProvider);
            context.go(Routes.matching);
          },
        ),
        SecondaryButton(
          label: 'Invite friends, earn 20 coins each',
          foreground: OrbitColors.gold,
          onPressed: () => context.push(Routes.invite),
        ),
      ],
    );
  }
}
