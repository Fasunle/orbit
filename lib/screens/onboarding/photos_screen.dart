import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../router/routes.dart';
import '../../state/auth_flow.dart';
import '../../state/data_providers.dart';
import '../../theme/css_gradient.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/onboarding_header.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 1 · Onboarding: photos, at least 3 (Main.dc.html).
class PhotosScreen extends ConsumerStatefulWidget {
  const PhotosScreen({super.key});

  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  static const _required = requiredPhotoCount;
  static const _slots = 6;

  bool _picking = false;

  Future<void> _add(int count) async {
    if (_picking || count >= _slots) return;
    setState(() => _picking = true);
    await runGuarded(
      context,
      () => ref.read(myPhotosProvider.notifier).add(),
    );
    if (mounted) setState(() => _picking = false);
  }

  Future<void> _remove(String id) => runGuarded(
        context,
        () => ref.read(myPhotosProvider.notifier).remove(id),
      );

  @override
  Widget build(BuildContext context) {
    final photos = ref.watch(myPhotosProvider);
    final list = photos.value ?? const <ProfilePhoto>[];
    final count = list.length;
    final usable = list.where((p) => p.usable).length;
    final missing = (_required - usable).clamp(0, _required);
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      gap: 18,
      children: [
        OnboardingTopBar(
          step: 3,
          onBack: () => goBack(context, Routes.interests),
        ),
        const StepProgress(step: 3),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const ShimmerHeading(
              [
                ShimmerSpan('Show the world '),
                ShimmerSpan('you.', color: OrbitColors.cyan),
              ],
              size: 30,
              height: 1.12,
            ),
            Text(
              'Add at least 3 photos. Your first one is the one people see '
              'first, so make it shine.',
              style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
            ),
          ],
        ),
        AsyncView(
          value: photos,
          expand: false,
          onRetry: () => ref.invalidate(myPhotosProvider),
          data: (_) => SimpleGrid(
            columns: 3,
            aspectRatio: 3 / 4,
            children: [
              for (var i = 0; i < _slots; i++)
                if (i < count)
                  PhotoTile(
                    photo: list[i],
                    index: i,
                    onRemove: () => _remove(list[i].id),
                  )
                else if (i == count)
                  _AddSlot(onTap: () => _add(count), busy: _picking)
                else
                  _EmptySlot(onTap: () => _add(count)),
            ],
          ),
        ),
        NeonCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          radius: 16,
          child: Row(
            spacing: 12,
            children: [
              IconCircle(
                icon: missing == 0
                    ? Icons.check_rounded
                    : Icons.photo_camera_outlined,
                background: OrbitColors.tintGreen,
                color: OrbitColors.green,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      '${usable.clamp(0, _required)} of $_required required '
                      'photos',
                      style: OrbitText.body(size: 13, weight: FontWeight.w600),
                    ),
                    Text(
                      'Clear face, no group shots. Every photo is checked.',
                      style: OrbitText.body(
                        size: 12,
                        color: OrbitColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        NeonButton(
          label: missing == 0
              ? 'Continue'
              : 'Add $missing more photo${missing == 1 ? '' : 's'} to '
                  'continue',
          onPressed: missing == 0
              ? () => context.push(Routes.selfie)
              : _picking || !photos.hasValue
                  ? null
                  : () => _add(count),
        ),
      ],
    );
  }
}

/// One of my photos: the signed thumbnail (or a gradient placeholder for
/// mock photos), "MAIN" on the first, and its moderation state.
class PhotoTile extends StatelessWidget {
  const PhotoTile({
    super.key,
    required this.photo,
    required this.index,
    this.onRemove,
  });

  static const _gradients = [
    OrbitGradients.violetMagenta,
    OrbitGradients.tealViolet,
    OrbitGradients.magentaOrange,
    OrbitGradients.goldMagenta,
  ];

  final ProfilePhoto photo;
  final int index;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final main = index == 0;
    final url = photo.thumbUrl ?? photo.displayUrl;
    final status = switch (photo.status) {
      PhotoStatus.pending || PhotoStatus.inReview => ('CHECKING', OrbitColors.bg),
      PhotoStatus.rejected => ('REJECTED', OrbitColors.red),
      PhotoStatus.approved => null,
    };
    return Semantics(
      label: [
        main ? 'Main photo' : 'Photo',
        if (photo.status == PhotoStatus.rejected)
          'rejected${photo.rejectionReason == null ? '' : ': ${photo.rejectionReason}'}',
      ].join(', '),
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          gradient: CssLinearGradient(
            angle: 160,
            colors: _gradients[index % _gradients.length],
          ),
          borderRadius: BorderRadius.circular(OrbitRadii.card),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (url != null)
              Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              )
            else
              Center(
                child: Text(
                  index.isEven ? 'A' : 'a',
                  style: OrbitText.display(size: 40),
                ),
              ),
            if (photo.status == PhotoStatus.rejected)
              const ColoredBox(color: Color(0x99050410)),
            if (status != null)
              Positioned(
                left: 8,
                top: 8,
                child: TagPill(
                  status.$1,
                  height: 20,
                  fontSize: 10,
                  background: status.$2,
                ),
              ),
            if (main)
              const Positioned(
                left: 8,
                bottom: 8,
                child: TagPill(
                  'MAIN',
                  height: 20,
                  fontSize: 10,
                  background: OrbitColors.bg,
                ),
              ),
            if (onRemove != null)
            Positioned(
              right: 0,
              top: 0,
              child: IconButton(
                tooltip: 'Remove photo',
                onPressed: onRemove,
                icon: Container(
                  width: 22,
                  height: 22,
                  decoration: const BoxDecoration(
                    color: OrbitColors.bg,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    size: 14,
                    color: OrbitColors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddSlot extends StatelessWidget {
  const _AddSlot({required this.onTap, required this.busy});
  final VoidCallback onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(OrbitRadii.card);
    return Material(
      color: OrbitColors.tintCyan,
      shape: RoundedRectangleBorder(
        borderRadius: r,
        side: const BorderSide(color: OrbitColors.cyan, width: 1.5),
      ),
      child: InkWell(
        onTap: busy ? null : onTap,
        borderRadius: r,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            busy
                ? const OrbitSpinner(size: 24)
                : const Icon(
                    Icons.add_rounded,
                    color: OrbitColors.cyan,
                    size: 26,
                  ),
            Text(
              'Add photo',
              style: OrbitText.body(
                size: 12,
                weight: FontWeight.w600,
                color: OrbitColors.cyan,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptySlot extends StatelessWidget {
  const _EmptySlot({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = BorderRadius.circular(OrbitRadii.card);
    return Material(
      color: const Color(0xFF13122A),
      shape: RoundedRectangleBorder(
        borderRadius: r,
        side: const BorderSide(color: OrbitColors.border2),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: r,
        child: Center(
          child: Text(
            'Optional',
            style: OrbitText.body(size: 11, color: OrbitColors.muted),
          ),
        ),
      ),
    );
  }
}
