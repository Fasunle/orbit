import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/data_providers.dart';
import '../../state/session.dart';
import '../../widgets/common/async_view.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/neon/neon.dart';

/// Screen 34 · People nearby radar (NearbyRadar.dc.html).
class NearbyRadarScreen extends ConsumerWidget {
  const NearbyRadarScreen({super.key});

  static const _dots = [
    ('A', OrbitGradients.violetMagenta, Offset(64, 70), 0),
    ('T', OrbitGradients.tealViolet, Offset(212, 58), 600),
    ('Z', OrbitGradients.magentaOrange, Offset(40, 206), 1200),
    ('M', OrbitGradients.goldMagenta, Offset(214, 196), 1800),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinsProvider);
    final nearby = ref.watch(nearbyProvider);
    final me = ref.watch(sessionProvider).value?.user?.firstName ?? '';
    final count = nearby.value?.length;
    return TabScreen(
      tab: OrbitTab.discover,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        OrbitTopBar(
          title: 'People nearby',
          onBack: () => context.go(Routes.discover),
          trailing: HeaderCoinChip(balance: coins),
        ),
        Center(
          child: SizedBox(
            width: 280,
            height: 280,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x5922E4FF)),
                    gradient: const RadialGradient(
                      colors: [Color(0x1422E4FF), Color(0x0022E4FF)],
                      stops: [0, 0.7],
                    ),
                  ),
                ),
                for (final (d, a) in const [(188.0, 0x40), (96.0, 0x33)])
                  Container(
                    width: d,
                    height: d,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: OrbitColors.cyan.withAlpha(a)),
                    ),
                  ),
                NeonLoop(
                  duration: const Duration(milliseconds: 3200),
                  builder: (context, t, child) => Transform.rotate(
                    angle: t * 2 * math.pi,
                    child: child,
                  ),
                  child: Container(
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: SweepGradient(
                        colors: [
                          Color(0x8022E4FF),
                          Color(0x0022E4FF),
                          Color(0x0022E4FF),
                        ],
                        stops: [0, 70 / 360, 1],
                      ),
                    ),
                  ),
                ),
                const RadarPing(size: 80, color: OrbitColors.cyan),
                const RadarPing(
                  size: 80,
                  color: OrbitColors.magenta,
                  delay: Duration(milliseconds: 1200),
                ),
                Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: OrbitColors.bg, spreadRadius: 3),
                      BoxShadow(color: OrbitColors.cyan, spreadRadius: 5),
                      BoxShadow(color: OrbitColors.cyan, blurRadius: 24),
                    ],
                  ),
                  child: Avatar(me.isEmpty ? '?' : me[0], size: 48),
                ),
                for (final (initial, colors, pos, delay) in _dots)
                  Positioned(
                    left: pos.dx,
                    top: pos.dy,
                    child: NeonGlow(
                      borderRadius: BorderRadius.circular(22),
                      delay: Duration(milliseconds: delay),
                      child: Avatar(initial, size: 40, colors: colors),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Column(
          spacing: 4,
          children: [
            NeonFlicker(
              count == null
                  ? 'Scanning nearby…'
                  : '$count ${count == 1 ? 'person' : 'people'} within 5 km',
              style: OrbitText.display(
                size: 15,
                weight: FontWeight.w600,
                letterSpacing: 0.6,
              ),
            ),
            Text(
              "Distances are rounded, so no one's exact spot is shown.",
              textAlign: TextAlign.center,
              style: OrbitText.body(size: 12, color: OrbitColors.muted),
            ),
          ],
        ),
        if (!nearby.hasValue)
          AsyncView(
            value: nearby,
            expand: false,
            onRetry: () => ref.invalidate(nearbyProvider),
            data: (_) => const SizedBox.shrink(),
          ),
        for (final p in nearby.value ?? const <PersonSummary>[])
          TapCard(
            onTap: () => context.push('${Routes.profile}?id=${p.id}'),
            child: Row(
              spacing: 12,
              children: [
                Avatar(p.initial, size: 36, colors: p.colors),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(
                        p.nameAndAge,
                        style: OrbitText.body(weight: FontWeight.w600),
                      ),
                      Text(
                        'about ${p.distanceKm ?? '?'} km away',
                        style: OrbitText.body(
                          size: 12,
                          color: OrbitColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const StatusDot(),
              ],
            ),
          ),
      ],
    );
  }
}
