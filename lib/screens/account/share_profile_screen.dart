import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';
import '../discover/discover_screen.dart';
import '../social/connections_screen.dart';

const profileUrl = 'orbit.app/kemi-7q4';

/// Screen 24 · Share your profile (ShareProfile.dc.html).
class ShareProfileScreen extends StatefulWidget {
  const ShareProfileScreen({super.key});

  @override
  State<ShareProfileScreen> createState() => _ShareProfileScreenState();
}

class _ShareProfileScreenState extends State<ShareProfileScreen> {
  int _format = 0;
  bool _public = true;

  @override
  Widget build(BuildContext context) {
    final story = _format == 0;
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Share your profile',
          onBack: () => goBack(context, Routes.settings),
        ),
        Segmented(
          labels: const ['Story card', 'Post card'],
          index: _format,
          onChanged: (i) => setState(() => _format = i),
        ),
        Center(
          child: GestureDetector(
            onTap: () => context.push(Routes.profileLink),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              width: story ? 200 : 260,
              height: story ? 330 : 260,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: profileHeroGradient,
                borderRadius: BorderRadius.circular(24),
                boxShadow: const [
                  BoxShadow(color: Color(0x666A3DF5), blurRadius: 30),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    spacing: 6,
                    children: [
                      OrbitIcons.orbitMark(size: 16),
                      Text(
                        'ORBIT',
                        style: OrbitText.display(size: 11, letterSpacing: 2),
                      ),
                    ],
                  ),
                  const Spacer(),
                  const Center(child: GlowAvatar(initial: 'K', size: 84)),
                  const Spacer(),
                  Row(
                    spacing: 6,
                    children: [
                      Text('Kemi, 29', style: OrbitText.display(size: 18)),
                      const Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: OrbitColors.green,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Lagos · Afrobeats, food spots, tennis',
                    style: OrbitText.body(size: 11),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: OrbitColors.bg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Connect with me on ORBIT',
                      style: OrbitText.body(size: 11, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (final (icon, label) in const [
              (Icons.close_rounded, 'X'),
              (Icons.facebook_rounded, 'Facebook'),
              (Icons.camera_alt_outlined, 'Instagram'),
              (Icons.chat_rounded, 'WhatsApp'),
              (Icons.more_horiz_rounded, 'More'),
            ])
              GestureDetector(
                onTap: () => showOrbitToast(context, 'Sharing to $label…'),
                child: Column(
                  spacing: 6,
                  children: [
                    IconCircle(
                      icon: icon,
                      size: 48,
                      background: OrbitColors.surface1,
                      color: OrbitColors.white,
                    ),
                    Text(label, style: OrbitText.body(size: 11)),
                  ],
                ),
              ),
          ],
        ),
        NeonCard(
          padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
          child: Row(
            spacing: 8,
            children: [
              const Icon(Icons.link_rounded, size: 18, color: OrbitColors.cyan),
              Expanded(
                child: Text(profileUrl, style: OrbitText.body(size: 13)),
              ),
              LinkButton(
                'Copy',
                color: OrbitColors.cyan,
                weight: FontWeight.w600,
                onPressed: () async {
                  await Clipboard.setData(
                    const ClipboardData(text: 'https://$profileUrl'),
                  );
                  if (context.mounted) showOrbitToast(context, 'Link copied');
                },
              ),
            ],
          ),
        ),
        GroupCard(
          children: [
            GroupRow(
              icon: Icons.public_rounded,
              title: 'Public profile link',
              subtitle: 'Turn off to stop new visits',
              trailing: NeonToggle(
                value: _public,
                semanticLabel: 'Public profile link',
                onChanged: (v) => setState(() => _public = v),
              ),
            ),
          ],
        ),
        Text(
          'Shared cards show your first name, age, city and main photo only. '
          'Religion, nationality and your exact location are never shared.',
          style: OrbitText.body(size: 12, height: 1.5, color: OrbitColors.muted),
        ),
      ],
    );
  }
}
