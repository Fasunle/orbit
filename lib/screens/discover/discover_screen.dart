import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../models/models.dart';
import '../../state/data_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../theme/css_gradient.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/neon_icon_button.dart';
import '../../widgets/neon/neon.dart';
import 'empty_discover_screen.dart';

/// Hero gradient used behind profile photos (165deg violet, plum, orange).
const profileHeroGradient = CssLinearGradient(
  angle: 165,
  colors: [OrbitColors.violet, Color(0xFFB0248E), Color(0xFFFF7A45)],
  stops: [0, 0.55, 1],
);

/// Screen 3 · Discover (Discover.dc.html). Shows Empty Discover when the
/// deck runs out.
class DiscoverScreen extends ConsumerWidget {
  const DiscoverScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deck = ref.watch(deckProvider);
    if (deck.hasValue && deck.requireValue.isEmpty) {
      return const EmptyDiscoverScreen();
    }
    final person = deck.value?.firstOrNull;
    final coins = ref.watch(coinsProvider);
    final chips = filterChipLabels(ref.watch(filtersProvider));

    return TabScreen(
      tab: OrbitTab.discover,
      scroll: false,
      children: [
        SizedBox(
          height: 44,
          child: Row(
            children: [
              const OrbitWordmark(),
              const Spacer(),
              HeaderCoinChip(balance: coins),
              const SizedBox(width: 8),
              NeonIconButton(
                icon: const Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: OrbitColors.white,
                ),
                semanticLabel: 'Filters',
                onPressed: () => context.push(Routes.filters),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 32,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (var i = 0; i < chips.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => context.push(Routes.filters),
                    child: TagPill(
                      chips[i],
                      height: 32,
                      fontSize: 12,
                      weight: i == 0 ? FontWeight.w600 : FontWeight.w400,
                      background:
                          i == 0 ? OrbitColors.violet : OrbitColors.surface1,
                      borderColor: i == 0 ? null : OrbitColors.border2,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: person == null
              ? AsyncView(
                  value: deck,
                  onRetry: () => ref.read(deckProvider.notifier).refresh(),
                  data: (_) => const SizedBox.shrink(),
                )
              : GestureDetector(
                  onTap: () =>
                      context.push('${Routes.profile}?id=${person.id}'),
                  child: PersonCard(person: person),
                ),
        ),
        if (person != null)
          Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 14,
          children: [
            _RoundAction(
              icon: Icons.close_rounded,
              label: 'Pass',
              onTap: () => ref.read(deckProvider.notifier).pass(person.id),
            ),
            ConnectButton(
              label: 'Connect',
              height: 60,
              onPressed: () =>
                  context.push('${Routes.connectConfirm}?id=${person.id}'),
            ),
            _RoundAction(
              icon: Icons.bookmark_border_rounded,
              label: 'Save for later',
              onTap: () {
                showOrbitToast(context, '${person.name} saved for later');
                ref.read(deckProvider.notifier).saveForLater(person.id);
              },
            ),
          ],
        ),
      ],
    );
  }
}

/// Short labels for the active filters, shown above the deck.
List<String> filterChipLabels(DiscoveryFilters f) => [
      'Age ${f.minAge}–${f.maxAge}',
      'Within ${f.distanceKm} km',
      f.showMe,
      ...f.lookingFor,
    ];

/// The big Discover card.
class PersonCard extends StatelessWidget {
  const PersonCard({super.key, required this.person});
  final Person person;

  @override
  Widget build(BuildContext context) {
    return NeonGlow(
      borderRadius: BorderRadius.circular(28),
      period: const Duration(seconds: 4),
      child: Container(
        decoration: BoxDecoration(
          gradient: profileHeroGradient,
          borderRadius: BorderRadius.circular(28),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            Positioned(
              right: -30,
              top: 10,
              child: ExcludeSemantics(
                child: Text(
                  person.initial,
                  style: OrbitText.display(
                    size: 300,
                    height: 1,
                    color: const Color(0x29FFFFFF),
                  ),
                ),
              ),
            ),
            const Positioned(
              left: 14,
              right: 14,
              top: 14,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  VerifiedBadge(height: 28, dark: true),
                  TagPill(
                    'Online now',
                    height: 28,
                    background: OrbitColors.bg,
                    leading: StatusDot(size: 7),
                  ),
                ],
              ),
            ),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: OrbitColors.bg,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Text(
                      '${person.name}, ${person.age}',
                      style: OrbitText.display(size: 26, height: 1.1),
                    ),
                    Text(
                      '${person.job} · ${person.area} · '
                      '${person.distanceKm} km away',
                      style: OrbitText.body(size: 13, color: OrbitColors.muted),
                    ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        TagPill(
                          '${person.sharedCount} shared interests',
                          height: 26,
                          color: OrbitColors.cyan,
                          background: OrbitColors.tintCyan,
                        ),
                        for (final i in person.interests.take(2))
                          TagPill(
                            i,
                            height: 26,
                            weight: FontWeight.w400,
                            borderColor: OrbitColors.border2,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Gradient "Connect" button with the 10-coin price tag.
class ConnectButton extends StatelessWidget {
  const ConnectButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = 56,
    this.expand = false,
  });

  final String label;
  final VoidCallback onPressed;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) => NeonButton(
        label: label,
        height: height,
        expand: expand,
        horizontalPadding: 24,
        onPressed: onPressed,
        trailing: const TagPill(
          '${AppConstants.connectCost}',
          height: 26,
          fontSize: 12,
          color: OrbitColors.gold,
          background: OrbitColors.bg,
          leading: CoinIcon(size: 14),
        ),
      );
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: OrbitColors.surface1,
        shape: const CircleBorder(side: BorderSide(color: OrbitColors.border2)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Tooltip(
            message: label,
            child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(icon, color: OrbitColors.white, size: 24),
            ),
          ),
        ),
      );
}
