import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';

/// Screen 16 · Invite friends (Invite.dc.html).
class InviteScreen extends StatelessWidget {
  const InviteScreen({super.key});

  static const code = 'KEMI-7Q4';
  static const _invites = [
    ('Ife', 'Joined and verified', OrbitGradients.tealViolet, '+20'),
    ('Chidi', 'Joined, verifying photos', OrbitGradients.goldMagenta, null),
    ('Mo', 'Invited 2 days ago', OrbitGradients.muted, 'Remind'),
  ];

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Invite friends',
          onBack: () => goBack(context, Routes.wallet),
        ),
        const ShimmerHeading(
          [
            ShimmerSpan('Invite friends.\n'),
            ShimmerSpan('Earn 20 coins each.', color: OrbitColors.gold),
          ],
          size: 24,
        ),
        Text(
          'When a friend joins with your link and gets verified, you both '
          'get ${AppConstants.inviteReward} coins. Up to 10 friends.',
          style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
        ),
        NeonCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '3 of 10 friends joined',
                    style: OrbitText.body(size: 13, weight: FontWeight.w600),
                  ),
                  Text(
                    '60 coins earned',
                    style: OrbitText.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: OrbitColors.gold,
                    ),
                  ),
                ],
              ),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: const SizedBox(
                  height: 6,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: OrbitGradients.action,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 7,
                        child: ColoredBox(color: OrbitColors.border1),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        NeonCard(
          padding: const EdgeInsets.fromLTRB(16, 6, 6, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  code,
                  style: OrbitText.display(
                    size: 18,
                    letterSpacing: 2,
                    color: OrbitColors.cyan,
                  ),
                ),
              ),
              LinkButton(
                'Copy',
                color: OrbitColors.cyan,
                weight: FontWeight.w600,
                onPressed: () async {
                  await Clipboard.setData(const ClipboardData(text: code));
                  if (context.mounted) {
                    showOrbitToast(context, 'Invite code copied');
                  }
                },
              ),
            ],
          ),
        ),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: NeonButton(
                label: 'WhatsApp',
                height: 52,
                onPressed: () => showOrbitToast(context, 'Opening WhatsApp…'),
              ),
            ),
            Expanded(
              child: SecondaryButton(
                label: 'Contacts',
                leading: const Icon(
                  Icons.contacts_outlined,
                  size: 18,
                  color: OrbitColors.white,
                ),
                onPressed: () => showOrbitToast(context, 'Opening contacts…'),
              ),
            ),
          ],
        ),
        const SectionLabel('Your invites'),
        GroupCard(
          indent: 64,
          children: [
            for (final (name, status, colors, action) in _invites)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  spacing: 12,
                  children: [
                    Avatar(name[0], size: 40, colors: colors),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 2,
                        children: [
                          Text(
                            name,
                            style: OrbitText.body(weight: FontWeight.w600),
                          ),
                          Text(
                            status,
                            style: OrbitText.body(
                              size: 12,
                              color: OrbitColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (action == '+20')
                      Text(
                        action!,
                        style: OrbitText.body(
                          weight: FontWeight.w600,
                          color: OrbitColors.gold,
                        ),
                      )
                    else if (action != null)
                      LinkButton(
                        action,
                        color: OrbitColors.cyan,
                        weight: FontWeight.w600,
                        onPressed: () =>
                            showOrbitToast(context, 'Reminder sent to $name'),
                      ),
                  ],
                ),
              ),
          ],
        ),
        Text(
          'Rewards land once your friend passes verification. One reward per '
          'person and phone number. Coin amounts are examples.',
          style: OrbitText.body(size: 11, height: 1.5, color: OrbitColors.muted),
        ),
      ],
    );
  }
}
