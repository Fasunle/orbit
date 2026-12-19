import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/config/app_config.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/onboarding_state.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/neon/neon.dart';

/// Screen 10 · Settings, the Profile tab (Settings.dc.html).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final coins = ref.watch(coinsProvider);
    final f = ref.watch(filtersProvider);
    final prefs = ref.watch(settingsProvider);
    final settings = ref.read(settingsProvider.notifier);
    final user = ref.watch(sessionProvider).value?.user;
    final draft = ref.watch(onboardingProvider);
    final name = user?.firstName ?? draft.firstName;
    final age = ageOn(draft.birthday, DateTime.now());
    final devTools = ref.watch(appConfigProvider).showDevTools;

    return TabScreen(
      tab: OrbitTab.profile,
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      children: [
        SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const ShimmerHeading([ShimmerSpan('You')], size: 22),
              Row(
                spacing: 4,
                children: [
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () => context.push(Routes.notifications),
                    icon: const Icon(
                      Icons.notifications_none_rounded,
                      color: OrbitColors.white,
                    ),
                  ),
                  HeaderCoinChip(balance: coins),
                ],
              ),
            ],
          ),
        ),
        NeonCard(
          padding: const EdgeInsets.all(14),
          child: Row(
            spacing: 14,
            children: [
              GlowAvatar(
                initial: name.isEmpty ? '?' : name[0],
                size: 60,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Row(
                      spacing: 6,
                      children: [
                        Text(
                          '$name, $age',
                          style: OrbitText.display(
                            size: 18,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const Icon(
                          Icons.verified_rounded,
                          size: 18,
                          color: OrbitColors.green,
                          semanticLabel: 'Verified',
                        ),
                      ],
                    ),
                    Text(
                      'Profile 80% complete · Edit profile',
                      style: OrbitText.body(size: 12, color: OrbitColors.muted),
                    ),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: const LinearProgressIndicator(
                        value: 0.8,
                        minHeight: 4,
                        color: OrbitColors.magenta,
                        backgroundColor: OrbitColors.border1,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Edit profile',
                onPressed: () => context.push(Routes.editProfile),
                icon: const Icon(Icons.edit_outlined, color: OrbitColors.cyan),
              ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: _Quick(
                icon: Icons.ios_share_rounded,
                label: 'Share profile',
                onTap: () => context.push(Routes.shareProfile),
              ),
            ),
            Expanded(
              child: _Quick(
                icon: Icons.rocket_launch_outlined,
                label: 'Boost',
                onTap: () => context.push(Routes.boost),
              ),
            ),
          ],
        ),
        const SectionLabel('Discovery'),
        GroupCard(
          children: [
            GroupRow(
              icon: Icons.tune_rounded,
              title: 'Who you see',
              subtitle: 'Age ${f.minAge} to ${f.maxAge} · within '
                  '${f.distanceKm} km',
              onTap: () => context.push(Routes.filters),
            ),
            GroupRow(
              icon: Icons.visibility_outlined,
              title: 'Show me in Discover',
              trailing: NeonToggle(
                value: !(prefs['incognito'] ?? false),
                semanticLabel: 'Show me in Discover',
                onChanged: (_) => settings.toggle('incognito'),
              ),
            ),
          ],
        ),
        const SectionLabel('Coins'),
        GroupCard(
          children: [
            GroupRow(
              icon: Icons.account_balance_wallet_outlined,
              iconColor: OrbitColors.gold,
              iconBackground: OrbitColors.goldPanel,
              title: 'Wallet',
              subtitle: '$coins coins · history and cash out',
              onTap: () => context.push(Routes.wallet),
            ),
            GroupRow(
              icon: Icons.card_giftcard_rounded,
              iconColor: OrbitColors.gold,
              iconBackground: OrbitColors.goldPanel,
              title: 'Invite friends, earn coins',
              subtitle: '3 of 10 joined',
              onTap: () => context.push(Routes.invite),
            ),
          ],
        ),
        const SectionLabel('Privacy and safety'),
        GroupCard(
          children: [
            GroupRow(
              icon: Icons.lock_outline_rounded,
              title: 'Profile privacy',
              subtitle: '${prefs['showReligion']! ? 'Religion shown' : 'Religion hidden'}'
                  ' · '
                  '${prefs['showNationality']! ? 'nationality shown' : 'nationality hidden'}',
              onTap: () => _privacySheet(context, ref),
            ),
            GroupRow(
              icon: Icons.notifications_none_rounded,
              title: 'Notifications',
              subtitle: 'Messages, connections, coins',
              onTap: () => context.push(Routes.notifications),
            ),
            GroupRow(
              icon: Icons.shield_outlined,
              title: 'Blocked people and safety',
              onTap: () => context.push(Routes.report),
            ),
            GroupRow(
              icon: Icons.help_outline_rounded,
              title: 'Help and support',
              onTap: () => showOrbitToast(context, 'Opening help centre…'),
            ),
          ],
        ),
        GroupCard(
          children: [
            GroupRow(
              icon: Icons.logout_rounded,
              iconColor: OrbitColors.red,
              iconBackground: OrbitColors.tintRed,
              title: 'Log out',
              titleColor: OrbitColors.red,
              chevron: false,
              // The router sends people to Welcome once signed out.
              onTap: () => ref.read(sessionProvider.notifier).signOut(),
            ),
            GroupRow(
              icon: Icons.delete_outline_rounded,
              iconColor: OrbitColors.red,
              iconBackground: OrbitColors.tintRed,
              title: 'Delete account',
              titleColor: OrbitColors.red,
              onTap: () => context.push(Routes.deleteAccount),
            ),
          ],
        ),
        if (devTools)
          GroupCard(
            children: [
              GroupRow(
                icon: Icons.developer_mode_rounded,
                title: 'Developer · Screen gallery',
                subtitle: 'Debug builds only',
                onTap: () => context.push(Routes.gallery),
              ),
            ],
          ),
      ],
    );
  }

  void _privacySheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: OrbitColors.surface1,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => Consumer(
        builder: (context, ref, _) {
          final prefs = ref.watch(settingsProvider);
          final ctrl = ref.read(settingsProvider.notifier);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Profile privacy',
                    style: OrbitText.display(size: 16, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  for (final (key, label) in const [
                    ('showReligion', 'Show my religion'),
                    ('showNationality', 'Show my nationality'),
                    ('showDistance', 'Show my distance'),
                  ])
                    Row(
                      children: [
                        Expanded(child: Text(label, style: OrbitText.body())),
                        NeonToggle(
                          value: prefs[key] ?? false,
                          semanticLabel: label,
                          onChanged: (_) async {
                            if (!await ctrl.toggle(key) && context.mounted) {
                              showOrbitToast(
                                context,
                                "Couldn't save that. Try again.",
                                error: true,
                              );
                            }
                          },
                        ),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Quick extends StatelessWidget {
  const _Quick({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TapCard(
        onTap: onTap,
        borderColor: OrbitColors.cardBorder,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            Icon(icon, size: 18, color: OrbitColors.cyan),
            Text(label, style: OrbitText.body(size: 13, weight: FontWeight.w600)),
          ],
        ),
      );
}
