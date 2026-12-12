import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/secondary_button.dart';
import '../../widgets/neon/neon.dart';
import 'share_profile_screen.dart';

/// Screen 25 · Shared profile link, what a visitor sees (ProfileLink.dc.html).
class ProfileLinkScreen extends StatelessWidget {
  const ProfileLinkScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      gap: 16,
      children: [
        Row(
          children: [
            OrbitIcons.orbitMark(size: 22),
            const SizedBox(width: 8),
            const OrbitWordmark(size: 15, spacing: 0.18),
            const Spacer(),
            Text(
              profileUrl,
              style: OrbitText.body(size: 11, color: OrbitColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Center(child: GlowAvatar(initial: 'K', size: 120, fontSize: 48)),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            const ShimmerHeading([ShimmerSpan('Kemi, 29')], size: 26),
            const Icon(
              Icons.verified_rounded,
              color: OrbitColors.green,
              semanticLabel: 'Verified',
            ),
          ],
        ),
        Text(
          'Lagos · Photo and location verified',
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 13, color: OrbitColors.muted),
        ),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            InterestPill('Afrobeats'),
            InterestPill('Food spots'),
            InterestPill('Tennis'),
          ],
        ),
        NeonCard(
          padding: const EdgeInsets.all(14),
          child: Text(
            'Kemi shared this profile with you. Get ORBIT, verify your photos '
            'and send Kemi a connection request.',
            textAlign: TextAlign.center,
            style: OrbitText.body(height: 1.5),
          ),
        ),
        const Spacer(),
        NeonButton(
          label: 'Connect with Kemi',
          onPressed: () => context.go(Routes.welcome),
        ),
        SecondaryButton(
          label: 'I already have ORBIT · Open the app',
          onPressed: () => context.go(Routes.discover),
        ),
        Text(
          "Opens in the app if it's installed, or the App Store or Google "
          "Play if not. You'll land on Kemi's profile after sign-up.",
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 11, height: 1.5, color: OrbitColors.muted),
        ),
      ],
    );
  }
}
