import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/onboarding_state.dart';
import '../../theme/css_gradient.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/select_chip.dart';
import '../../widgets/neon/neon.dart';

/// Screen 11 · Edit profile (EditProfile.dc.html).
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _bio = TextEditingController(
    text: 'Product designer who cooks too much jollof for one. Looking for '
        'people to try new spots with.',
  );
  final _photos = [
    ('K', OrbitGradients.violetMagenta),
    ('k', OrbitGradients.tealViolet),
    ('k', OrbitGradients.magentaOrange),
  ];

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  void _save() {
    showOrbitToast(context, 'Profile saved');
    goBack(context, Routes.settings);
  }

  @override
  Widget build(BuildContext context) {
    final interests = ref.watch(onboardingProvider).interests;
    final prefs = ref.watch(settingsProvider);
    final settings = ref.read(settingsProvider.notifier);
    return OrbitScreen(
      gap: 14,
      children: [
        OrbitTopBar(
          title: 'Edit profile',
          onBack: () => goBack(context, Routes.settings),
          trailing: LinkButton(
            'Save',
            color: OrbitColors.cyan,
            size: 14,
            weight: FontWeight.w600,
            onPressed: _save,
          ),
        ),
        SizedBox(
          height: 128,
          child: ReorderableListView(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) => setState(
              () => _photos.insert(to, _photos.removeAt(from)),
            ),
            footer: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: SizedBox(
                width: 96,
                child: Material(
                  color: OrbitColors.tintCyan,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(OrbitRadii.card),
                    side: const BorderSide(color: OrbitColors.cyan, width: 1.5),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(OrbitRadii.card),
                    onTap: () => setState(
                      () => _photos.add(('k', OrbitGradients.goldMagenta)),
                    ),
                    child: const Icon(
                      Icons.add_rounded,
                      color: OrbitColors.cyan,
                      semanticLabel: 'Add photo',
                    ),
                  ),
                ),
              ),
            ),
            children: [
              for (var i = 0; i < _photos.length; i++)
                ReorderableDelayedDragStartListener(
                  key: ValueKey('${_photos[i].$1}$i${_photos[i].$2.first}'),
                  index: i,
                  child: Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                    child: Container(
                      width: 96,
                      decoration: BoxDecoration(
                        gradient: CssLinearGradient(
                          angle: 160,
                          colors: _photos[i].$2,
                        ),
                        borderRadius: BorderRadius.circular(OrbitRadii.card),
                      ),
                      child: Stack(
                        children: [
                          Center(
                            child: Text(
                              _photos[i].$1,
                              style: OrbitText.display(size: 32),
                            ),
                          ),
                          if (i == 0)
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
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Row(
          spacing: 6,
          children: [
            const Icon(Icons.pan_tool_alt_outlined, size: 14, color: OrbitColors.muted),
            Expanded(
              child: Text(
                'Hold and drag to reorder. You need at least 3 photos.',
                style: OrbitText.body(size: 12, color: OrbitColors.muted),
              ),
            ),
          ],
        ),
        const SectionLabel('About you'),
        TextField(
          controller: _bio,
          minLines: 3,
          maxLines: 5,
          maxLength: 300,
          style: OrbitText.body(height: 1.5),
          cursorColor: OrbitColors.cyan,
          decoration: InputDecoration(
            filled: true,
            fillColor: OrbitColors.surface1,
            counterStyle: OrbitText.body(size: 11, color: OrbitColors.muted),
            contentPadding: const EdgeInsets.all(14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(OrbitRadii.input),
              borderSide: const BorderSide(color: OrbitColors.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(OrbitRadii.input),
              borderSide: const BorderSide(color: OrbitColors.cyan),
            ),
          ),
        ),
        GroupCard(
          indent: 14,
          children: [
            GroupRow(
              title: 'Looking for',
              subtitle: 'Friendship and dating',
              onTap: () => context.push(Routes.basicInfo),
            ),
          ],
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SectionLabel('Interests · ${interests.length} of 10'),
            LinkButton(
              'Edit',
              size: 12,
              color: OrbitColors.cyan,
              onPressed: () => context.push(Routes.interests),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final i in interests)
              SelectChip(label: i, selected: true, onTap: null),
            SelectChip(
              label: '+ Add',
              selected: false,
              onTap: () => context.push(Routes.interests),
            ),
          ],
        ),
        const SectionLabel('Shown only if you turn it on'),
        GroupCard(
          children: [
            GroupRow(
              icon: Icons.flag_outlined,
              title: 'Nationality: Nigerian',
              trailing: NeonToggle(
                value: prefs['showNationality'] ?? false,
                semanticLabel: 'Show nationality',
                onChanged: (_) => settings.toggle('showNationality'),
              ),
            ),
            GroupRow(
              icon: Icons.church_outlined,
              title: 'Religion: Christian',
              trailing: NeonToggle(
                value: prefs['showReligion'] ?? false,
                semanticLabel: 'Show religion',
                onChanged: (_) => settings.toggle('showReligion'),
              ),
            ),
          ],
        ),
        NeonButton(label: 'Save', onPressed: _save),
      ],
    );
  }
}
