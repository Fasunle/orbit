import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/profile_mapping.dart';
import '../../data/repositories/profile_repository.dart';
import '../../models/models.dart';
import '../../router/routes.dart';
import '../../state/app_state.dart';
import '../../state/auth_flow.dart';
import '../../state/data_providers.dart';
import '../../state/onboarding_state.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/select_chip.dart';
import '../../widgets/neon/neon.dart';
import '../onboarding/photos_screen.dart' show PhotoTile;

/// Screen 11 · Edit profile (EditProfile.dc.html).
class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  late final _bio = TextEditingController(
    text: ref.read(sessionProvider).value?.user?.bio ?? '',
  );
  bool _saving = false;
  bool _adding = false;

  @override
  void dispose() {
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final ok = await runGuarded(context, () async {
      await ref
          .read(profileRepositoryProvider)
          .updateProfile(bio: _bio.text.trim());
      await ref.read(sessionProvider.notifier).reloadUser();
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      showOrbitToast(context, 'Profile saved');
      goBack(context, Routes.settings);
    }
  }

  Future<void> _addPhoto() async {
    setState(() => _adding = true);
    await runGuarded(context, () => ref.read(myPhotosProvider.notifier).add());
    if (mounted) setState(() => _adding = false);
  }

  Future<void> _toggle(String key) async {
    final ok = await ref.read(settingsProvider.notifier).toggle(key);
    if (!ok && mounted) {
      showOrbitToast(context, "Couldn't save that. Try again.", error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(sessionProvider).value?.user;
    final interests =
        user?.interests ?? ref.watch(onboardingProvider).interests.toList();
    final photos = ref.watch(myPhotosProvider).value ?? const <ProfilePhoto>[];
    final prefs = ref.watch(settingsProvider);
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
            onPressed: _saving ? null : _save,
          ),
        ),
        SizedBox(
          height: 128,
          child: ReorderableListView(
            scrollDirection: Axis.horizontal,
            buildDefaultDragHandles: false,
            onReorderItem: (from, to) => runGuarded(
              context,
              () => ref.read(myPhotosProvider.notifier).move(from, to),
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
                    onTap: _adding || photos.length >= 6 ? null : _addPhoto,
                    child: _adding
                        ? const Center(child: OrbitSpinner(size: 24))
                        : const Icon(
                            Icons.add_rounded,
                            color: OrbitColors.cyan,
                            semanticLabel: 'Add photo',
                          ),
                  ),
                ),
              ),
            ),
            children: [
              for (var i = 0; i < photos.length; i++)
                ReorderableDelayedDragStartListener(
                  key: ValueKey(photos[i].id),
                  index: i,
                  child: Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : 8),
                    child: SizedBox(
                      width: 96,
                      child: PhotoTile(photo: photos[i], index: i),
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
                'Hold and drag to reorder. You need at least '
                '$requiredPhotoCount photos.',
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
            hintText: 'A line or two about you',
            hintStyle: OrbitText.body(color: OrbitColors.muted),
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
              title: 'Nationality: '
                  '${ProfileMapping.nationalityLabel(user?.nationality)}',
              trailing: NeonToggle(
                value: prefs['showNationality'] ?? false,
                semanticLabel: 'Show nationality',
                onChanged: (_) => _toggle('showNationality'),
              ),
            ),
            GroupRow(
              icon: Icons.church_outlined,
              title: 'Religion: '
                  '${ProfileMapping.religionLabel(user?.religion)}',
              trailing: NeonToggle(
                value: prefs['showReligion'] ?? false,
                semanticLabel: 'Show religion',
                onChanged: (_) => _toggle('showReligion'),
              ),
            ),
          ],
        ),
        NeonButton(
          label: _saving ? 'Saving…' : 'Save',
          onPressed: _saving ? null : _save,
        ),
      ],
    );
  }
}
