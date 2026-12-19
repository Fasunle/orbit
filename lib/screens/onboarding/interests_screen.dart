import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_constants.dart';
import '../../data/repositories/profile_repository.dart';
import '../../router/routes.dart';
import '../../state/auth_flow.dart';
import '../../state/data_providers.dart';
import '../../state/onboarding_state.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/async_view.dart';
import '../../widgets/common/onboarding_header.dart';
import '../../widgets/common/orbit_field.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/common/select_chip.dart';
import '../../widgets/neon/neon.dart';

/// Screen 28 · Interests (Interests.dc.html). Step 3 of 6.
class InterestsScreen extends ConsumerStatefulWidget {
  const InterestsScreen({super.key});

  @override
  ConsumerState<InterestsScreen> createState() => _InterestsScreenState();
}

class _InterestsScreenState extends ConsumerState<InterestsScreen> {
  final _search = TextEditingController();
  String _query = '';
  bool _saving = false;

  Future<void> _continue() async {
    final catalog = ref.read(interestCatalogProvider).value;
    if (catalog == null) return;
    setState(() => _saving = true);
    final ok = await runGuarded(context, () async {
      await ref
          .read(profileRepositoryProvider)
          .saveInterests(ref.read(onboardingProvider).interests, catalog);
      await ref.read(sessionProvider.notifier).reloadUser(keepOnboarding: true);
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) context.push(Routes.photos);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final picked = ref.watch(onboardingProvider).interests;
    final ctrl = ref.read(onboardingProvider.notifier);
    final catalog = ref.watch(interestCatalogProvider);
    final q = _query.trim().toLowerCase();
    final count = picked.length;
    final valid =
        count >= AppConstants.minInterests && count <= AppConstants.maxInterests;

    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      gap: 16,
      children: [
        OnboardingTopBar(
          step: 3,
          onBack: () => goBack(context, Routes.basicInfo),
        ),
        const StepProgress(step: 3),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            const ShimmerHeading(
              [
                ShimmerSpan('What are you '),
                ShimmerSpan('into', color: OrbitColors.cyan),
                ShimmerSpan('?'),
              ],
              size: 30,
            ),
            Text(
              "Pick 3 to 10. We use them to show you people you'll click "
              'with.',
              style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
            ),
          ],
        ),
        OrbitTextField(
          controller: _search,
          hint: 'Search interests',
          semanticLabel: 'Search interests',
          fontSize: 14,
          height: 44,
          radius: 22,
          prefix: OrbitIcons.search(),
          textInputAction: TextInputAction.search,
          onChanged: (v) => setState(() => _query = v),
        ),
        AsyncView(
          value: catalog,
          expand: false,
          onRetry: () => ref.invalidate(interestCatalogProvider),
          data: (all) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in all)
                if (q.isEmpty || i.name.toLowerCase().contains(q))
                  SelectChip(
                    label: i.emoji == null ? i.name : '${i.emoji} ${i.name}',
                    selected: picked.contains(i.name),
                    onTap: () => ctrl.toggleInterest(i.name),
                  ),
            ],
          ),
        ),
        const Spacer(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$count',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: OrbitColors.white,
                    ),
                  ),
                  const TextSpan(text: ' of 10 picked'),
                ],
              ),
              style: OrbitText.body(size: 13, color: OrbitColors.muted),
            ),
            if (valid)
              Text(
                'Looks good',
                style: OrbitText.body(size: 13, color: OrbitColors.green),
              ),
          ],
        ),
        NeonButton(
          label: _saving ? 'Saving…' : 'Continue',
          onPressed: valid && catalog.hasValue && !_saving ? _continue : null,
        ),
      ],
    );
  }
}
