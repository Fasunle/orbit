import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';

/// Reusable success or error card (Success.dc.html / Errors.dc.html).
class StateCard extends StatelessWidget {
  const StateCard({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.error = false,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String body;
  final bool error;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final color = error ? OrbitColors.red : OrbitColors.green;
    return NeonCard(
      padding: const EdgeInsets.all(14),
      borderColor: color.withValues(alpha: 0.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              IconCircle(
                icon: icon,
                size: 40,
                background: error ? OrbitColors.tintRed : OrbitColors.tintGreen,
                color: color,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 3,
                  children: [
                    Text(title, style: OrbitText.body(weight: FontWeight.w600)),
                    Text(
                      body,
                      style: OrbitText.body(
                        size: 12,
                        height: 1.5,
                        color: OrbitColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (actions.isNotEmpty) Row(spacing: 8, children: actions),
        ],
      ),
    );
  }
}

/// Screen 20 · Success states (reusable snackbars and dialogs).
class SuccessStatesScreen extends StatelessWidget {
  const SuccessStatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Success states',
          onBack: () => goBack(context, Routes.gallery),
        ),
        NeonCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            spacing: 8,
            children: [
              const CoinIcon(size: 56, glowRadius: 14),
              Text(
                '300 coins added',
                style: OrbitText.display(size: 20, color: OrbitColors.gold),
              ),
              Text(
                'Your balance is now 420 coins.',
                style: OrbitText.body(color: OrbitColors.muted),
              ),
            ],
          ),
        ),
        const SectionLabel('Cards and toasts'),
        const StateCard(
          icon: Icons.verified_rounded,
          title: "You're verified",
          body: 'Your selfie matched your photos. You now show up in Discover.',
        ),
        const StateCard(
          icon: Icons.photo_library_outlined,
          title: 'Photos approved',
          body: 'All 4 photos passed the check.',
        ),
        StateCard(
          icon: Icons.account_balance_outlined,
          title: 'Cash-out sent',
          body: '₦[AMOUNT] is on its way to your bank. It usually lands the '
              'same day.',
          actions: [
            LinkButton(
              'View receipt',
              color: OrbitColors.cyan,
              weight: FontWeight.w600,
              onPressed: () {},
            ),
          ],
        ),
        const StateCard(
          icon: Icons.card_giftcard_rounded,
          title: 'Invite reward earned',
          body: '+20 coins. Ife joined and got verified.',
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: SecondaryButton(
                label: 'Show "Profile saved"',
                onPressed: () => showOrbitToast(context, 'Profile saved'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Screen 21 · Error states (reusable snackbars and dialogs).
class ErrorStatesScreen extends StatelessWidget {
  const ErrorStatesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Error states',
          onBack: () => goBack(context, Routes.gallery),
        ),
        StateCard(
          error: true,
          icon: Icons.credit_card_off_outlined,
          title: "Payment didn't go through",
          body: "You weren't charged. Check your payment method in the App "
              'Store, then try again.',
          actions: [
            Expanded(
              child: NeonButton(
                label: 'Try again',
                height: 40,
                fontSize: 13,
                onPressed: () {},
              ),
            ),
            Expanded(
              child: SecondaryButton(
                label: 'Get help',
                height: 40,
                onPressed: () {},
              ),
            ),
          ],
        ),
        const SectionLabel('Inline errors'),
        StateCard(
          error: true,
          icon: Icons.location_off_outlined,
          title: "We couldn't confirm your location",
          body: 'Turn on precise location and switch off any location-'
              'changing apps, then try again.',
          actions: [
            LinkButton(
              'Try again',
              color: OrbitColors.cyan,
              weight: FontWeight.w600,
              onPressed: () {},
            ),
          ],
        ),
        StateCard(
          error: true,
          icon: Icons.image_not_supported_outlined,
          title: "This photo wasn't approved",
          body: 'We need a clear photo of your face, without other people in '
              'it.',
          actions: [
            LinkButton(
              'Choose another photo',
              color: OrbitColors.cyan,
              weight: FontWeight.w600,
              onPressed: () {},
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Text(
              'Phone number',
              style: OrbitText.body(size: 12, color: OrbitColors.muted),
            ),
            Container(
              height: 52,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              alignment: Alignment.centerLeft,
              decoration: BoxDecoration(
                color: OrbitColors.surface1,
                borderRadius: BorderRadius.circular(OrbitRadii.input),
                border: Border.all(color: OrbitColors.red, width: 1.5),
              ),
              child: Text('+234 803 12', style: OrbitText.body(size: 15)),
            ),
            Text(
              'Enter all 10 digits after +234.',
              style: OrbitText.body(size: 12, color: OrbitColors.red),
            ),
          ],
        ),
        SecondaryButton(
          label: 'Show offline toast',
          onPressed: () => showOrbitToast(
            context,
            "You're offline. We'll send it when you're back.",
            error: true,
          ),
        ),
      ],
    );
  }
}

/// Screen 22 · Push notification designs (reference for FCM payloads).
class PushCardsScreen extends StatelessWidget {
  const PushCardsScreen({super.key});

  static const _pushes = [
    ('now', 'Adaeze accepted',
        "You're connected. Say hello before the moment passes."),
    ('2m ago', 'Tolu wants to connect',
        'Tolu, 31 · 4 km away · 3 shared interests'),
    ('5m ago', 'New message from Adaeze',
        'Saturday works! What time are you free?'),
    ('1h ago', '+20 coins from your invite',
        'Ife just got verified. You have 140 coins.'),
    ('3h ago', 'Your coins sold', '200 coins sold. The cash is in your wallet.'),
  ];

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 10,
      children: [
        OrbitTopBar(
          title: 'Push notifications',
          onBack: () => goBack(context, Routes.gallery),
        ),
        Text(
          'Thursday 10 December',
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 13, color: OrbitColors.muted),
        ),
        Text(
          '22:57',
          textAlign: TextAlign.center,
          style: OrbitText.display(size: 56, weight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        for (final (time, title, body) in _pushes)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xCC1E1C3A),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: OrbitGradients.action,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Icon(
                    Icons.blur_circular_rounded,
                    color: OrbitColors.white,
                    size: 20,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'ORBIT',
                            style: OrbitText.body(
                              size: 11,
                              color: OrbitColors.muted,
                            ),
                          ),
                          Text(
                            time,
                            style: OrbitText.body(
                              size: 11,
                              color: OrbitColors.muted,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        title,
                        style: OrbitText.body(weight: FontWeight.w600),
                      ),
                      Text(body, style: OrbitText.body(size: 13)),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
