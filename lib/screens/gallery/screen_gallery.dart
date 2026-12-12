import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/router.dart';
import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';

/// One mockup from ai-docs/README.md, in build order.
class GalleryEntry {
  const GalleryEntry(this.number, this.title, this.batch, [this.route]);
  final int number;
  final String title;
  final int batch;

  /// Null until the screen is built.
  final String? route;
}

const galleryEntries = [
  GalleryEntry(8, 'Splash', 1, Routes.splashPreview),
  GalleryEntry(9, 'Welcome and sign-up', 1, Routes.welcome),
  GalleryEntry(26, 'Phone code', 1, Routes.phoneCode),
  GalleryEntry(27, 'Basic info', 1, Routes.basicInfo),
  GalleryEntry(28, 'Interests', 1, Routes.interests),
  GalleryEntry(1, 'Onboarding: photos (at least 3)', 2, Routes.photos),
  GalleryEntry(2, 'Location check', 2, Routes.verify),
  GalleryEntry(29, 'Selfie check', 2, '${Routes.selfie}?preview=1'),
  GalleryEntry(38, "You're verified", 2, Routes.verified),
  GalleryEntry(35, 'Matching loader', 2, '${Routes.matching}?preview=1'),
  GalleryEntry(3, 'Discover', 3, Routes.discover),
  GalleryEntry(14, 'Discover: no one left', 3, Routes.emptyDiscover),
  GalleryEntry(34, 'People nearby radar', 3, Routes.nearby),
  GalleryEntry(12, 'Discovery filters', 3, Routes.filters),
  GalleryEntry(4, 'Profile', 3, Routes.profile),
  GalleryEntry(30, 'Connect confirmation', 4, Routes.connectConfirm),
  GalleryEntry(19, 'Connection accepted', 4, Routes.connected),
  GalleryEntry(39, 'New connection: say hi', 4, Routes.sayHi),
  GalleryEntry(31, 'Connections', 4, Routes.connections),
  GalleryEntry(32, 'Chats list', 4, Routes.chats),
  GalleryEntry(5, 'Chat', 5, Routes.chat),
  GalleryEntry(6, 'Coin store and plans', 5, Routes.coins),
  GalleryEntry(7, 'Out of coins (bottom sheet)', 5, Routes.outOfCoins),
  GalleryEntry(37, 'Coins added', 5, Routes.coinBurst),
  GalleryEntry(36, 'Boost', 5, Routes.boost),
  GalleryEntry(15, 'Wallet', 6, Routes.wallet),
  GalleryEntry(16, 'Invite friends', 6, Routes.invite),
  GalleryEntry(17, 'Sell coins', 6, Routes.sellCoins),
  GalleryEntry(18, 'Cash out', 6, Routes.cashOut),
  GalleryEntry(10, 'Settings', 6, Routes.settings),
  GalleryEntry(11, 'Edit profile', 7, Routes.editProfile),
  GalleryEntry(24, 'Share your profile', 7, Routes.shareProfile),
  GalleryEntry(25, 'Shared profile link', 7, Routes.profileLink),
  GalleryEntry(13, 'Activity inbox', 7, Routes.notifications),
  GalleryEntry(22, 'Push notification designs', 7, Routes.pushCards),
  GalleryEntry(20, 'Success states', 8, Routes.success),
  GalleryEntry(21, 'Error states', 8, Routes.errors),
  GalleryEntry(23, 'Report and block', 8, Routes.report),
  GalleryEntry(33, 'Delete account', 8, Routes.deleteAccount),
  GalleryEntry(40, 'Neon motion kit', 8, Routes.motionKit),
];

/// Development index: opens any screen directly (README "ScreenGallery").
/// Debug builds only. While it is open, session checks are lifted so every
/// screen can be previewed whatever the sign-in state.
class ScreenGallery extends ConsumerStatefulWidget {
  const ScreenGallery({super.key});

  @override
  ConsumerState<ScreenGallery> createState() => _ScreenGalleryState();
}

class _ScreenGalleryState extends ConsumerState<ScreenGallery> {
  late final DevGalleryMode _mode = ref.read(devGalleryModeProvider.notifier);

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _mode.set(true));
  }

  @override
  void dispose() {
    Future.microtask(() => _mode.set(false));
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final built = galleryEntries.where((e) => e.route != null).length;
    return Scaffold(
      backgroundColor: OrbitColors.bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text('Screen gallery', style: OrbitText.display(size: 22)),
            const SizedBox(height: 4),
            Text(
              '$built of ${galleryEntries.length} screens built · dev only',
              style: OrbitText.body(size: 12, color: OrbitColors.muted),
            ),
            const SizedBox(height: 16),
            _Tile(
              leading: '★',
              title: 'Neon widgets',
              subtitle: 'Theme and motion check',
              onTap: () => context.push(Routes.widgets),
            ),
            const SizedBox(height: 8),
            for (final e in galleryEntries)
              _Tile(
                leading: '${e.number}',
                title: e.title,
                subtitle: e.route == null ? 'Batch ${e.batch}' : null,
                onTap: e.route == null ? null : () => context.push(e.route!),
              ),
          ],
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.leading,
    required this.title,
    this.subtitle,
    this.onTap,
  });

  final String leading;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          child: Row(
            spacing: 12,
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  leading,
                  style: OrbitText.body(
                    size: 12,
                    weight: FontWeight.w600,
                    color: OrbitColors.cyan,
                  ),
                ),
              ),
              Expanded(
                child: Text(title, style: OrbitText.body(size: 15)),
              ),
              if (subtitle != null)
                Text(
                  subtitle!,
                  style: OrbitText.body(size: 12, color: OrbitColors.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder for a route whose screen is in a later batch.
class NotBuiltScreen extends StatelessWidget {
  const NotBuiltScreen({super.key, required this.name});
  final String name;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: OrbitColors.bg,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              Text(
                '$name is not built yet',
                style: OrbitText.body(color: OrbitColors.muted),
              ),
              TextButton(
                onPressed: () => goBack(context, Routes.gallery),
                child: Text(
                  'Back',
                  style: OrbitText.body(color: OrbitColors.cyan),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
