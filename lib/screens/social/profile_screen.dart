import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../models/models.dart';
import '../../router/routes.dart';
import '../../state/data_providers.dart';
import '../../widgets/common/async_view.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/option_sheet.dart';
import '../../widgets/neon/neon.dart';
import '../discover/discover_screen.dart';

/// Screen 4 · Profile (Profile.dc.html): another person's full profile.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, this.personId});
  final String? personId;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _photo = 0;

  @override
  Widget build(BuildContext context) {
    final id = widget.personId ?? 'adaeze';
    final async = ref.watch(personProvider(id));
    final p = async.value;
    if (p == null) {
      return Scaffold(
        backgroundColor: OrbitColors.bg,
        body: SafeArea(
          child: AsyncView(
            value: async,
            onRetry: () => ref.invalidate(personProvider(id)),
            data: (_) => const SizedBox.shrink(),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: OrbitColors.bg,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () => setState(() => _photo = (_photo + 1) % 4),
            child: Container(
              height: 260 + MediaQuery.paddingOf(context).top,
              decoration: const BoxDecoration(
                gradient: profileHeroGradient,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(32),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                bottom: false,
                child: Stack(
                  children: [
                    Positioned(
                      left: 130,
                      top: -40,
                      child: ExcludeSemantics(
                        child: Text(
                          p.initial,
                          style: OrbitText.display(
                            size: 300,
                            height: 1,
                            color: const Color(0x29FFFFFF),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      top: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _DarkCircle(
                            icon: Icons.arrow_back_ios_new_rounded,
                            label: 'Back',
                            onTap: () => goBack(context, Routes.discover),
                          ),
                          _DarkCircle(
                            icon: Icons.more_horiz_rounded,
                            label: 'More: report or block',
                            onTap: () => showSafetySheet(context, p.name),
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 5,
                        children: [
                          for (var i = 0; i < 4; i++)
                            Container(
                              width: 24,
                              height: 4,
                              decoration: BoxDecoration(
                                color: OrbitColors.white
                                    .withValues(alpha: i == _photo ? 1 : 0.4),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: SafeArea(
              top: false,
              child: CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                      child: _Details(person: p),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.person});
  final Person person;

  @override
  Widget build(BuildContext context) {
    final p = person;
    final facts = [
      ('Looking for', p.lookingFor),
      ('Nationality', p.nationality),
      ('Religion', p.religion),
      ('Languages', p.languages),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 6,
          children: [
            Row(
              spacing: 8,
              children: [
                ShimmerHeading(
                  [ShimmerSpan('${p.name}, ${p.age}')],
                  size: 26,
                  height: 1.1,
                ),
                const Icon(
                  Icons.verified_rounded,
                  color: OrbitColors.green,
                  size: 22,
                  semanticLabel: 'Verified',
                ),
              ],
            ),
            Text(
              '${p.job} · ${p.city} · ${p.distanceKm} km away',
              style: OrbitText.body(size: 13, color: OrbitColors.muted),
            ),
          ],
        ),
        Text(p.bio, style: OrbitText.body(size: 15, height: 1.5)),
        SimpleGrid(
          columns: 2,
          children: [
            for (final (label, value) in facts)
              NeonCard(
                radius: 14,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 2,
                  children: [
                    Text(
                      label,
                      style: OrbitText.body(size: 11, color: OrbitColors.muted),
                    ),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: OrbitText.body(weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
          ],
        ),
        Text(
          'Religion and nationality are shown because ${p.name} chose to '
          'share them.',
          style: OrbitText.body(size: 11, color: OrbitColors.muted),
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var i = 0; i < p.interests.length; i++)
              TagPill(
                p.interests[i],
                height: 28,
                fontSize: 12,
                weight: i < p.sharedCount ? FontWeight.w600 : FontWeight.w400,
                color: i < p.sharedCount ? OrbitColors.cyan : OrbitColors.white,
                background: i < p.sharedCount ? OrbitColors.tintCyan : null,
                borderColor: i < p.sharedCount ? null : OrbitColors.border2,
              ),
          ],
        ),
        const Spacer(),
        Row(
          spacing: 10,
          children: [
            Material(
              color: OrbitColors.surface1,
              shape: const CircleBorder(
                side: BorderSide(color: OrbitColors.border2),
              ),
              child: IconButton(
                tooltip: 'Pass',
                constraints: const BoxConstraints.tightFor(
                  width: 56,
                  height: 56,
                ),
                icon: const Icon(Icons.close_rounded, color: OrbitColors.white),
                onPressed: () => goBack(context, Routes.discover),
              ),
            ),
            Expanded(
              child: ConnectButton(
                label: 'Connect with ${p.name}',
                expand: true,
                onPressed: () =>
                    context.push('${Routes.connectConfirm}?id=${p.id}'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _DarkCircle extends StatelessWidget {
  const _DarkCircle({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: OrbitColors.bg,
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: label,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          icon: Icon(icon, size: 18, color: OrbitColors.white),
          onPressed: onTap,
        ),
      );
}

/// Safety menu used on Profile and Chat: report, block or unmatch.
void showSafetySheet(BuildContext context, String name) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: const Color(0x00000000),
    builder: (sheetContext) => SheetFrame(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 4,
          children: [
            for (final (icon, label, color) in [
              (Icons.flag_outlined, 'Report $name', OrbitColors.red),
              (Icons.block_rounded, 'Block $name', OrbitColors.red),
              (Icons.link_off_rounded, 'Unmatch', OrbitColors.white),
            ])
              ListTile(
                leading: Icon(icon, color: color),
                title: Text(label, style: OrbitText.body(color: color)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  context.push(Routes.report);
                },
              ),
          ],
        ),
      ),
    ),
  );
}
