import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../state/auth_flow.dart';
import '../../state/onboarding_state.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 38 · You're verified (Verified.dc.html). The last sign-up step:
/// continuing saves the profile and unlocks the app.
class VerifiedScreen extends ConsumerWidget {
  const VerifiedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingProvider);
    final age = ageOn(draft.birthday, DateTime.now());
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 32),
      gap: 16,
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 24,
            children: [
              SizedBox(
                width: 200,
                height: 200,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const RadarPing(
                      size: 150,
                      color: OrbitColors.green,
                      period: Duration(milliseconds: 2600),
                    ),
                    const RadarPing(
                      size: 150,
                      color: OrbitColors.cyan,
                      period: Duration(milliseconds: 2600),
                      delay: Duration(milliseconds: 1300),
                    ),
                    NeonLoop(
                      duration: const Duration(seconds: 6),
                      builder: (context, t, child) => Transform.rotate(
                        angle: t * 2 * math.pi,
                        child: child,
                      ),
                      child: ImageFiltered(
                        imageFilter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                        child: Opacity(
                          opacity: 0.7,
                          child: Container(
                            width: 160,
                            height: 160,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: SweepGradient(
                                colors: [
                                  OrbitColors.green,
                                  OrbitColors.cyan,
                                  OrbitColors.violet,
                                  OrbitColors.green,
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 140,
                      height: 140,
                      decoration: BoxDecoration(
                        color: OrbitColors.surface2,
                        shape: BoxShape.circle,
                        border: Border.all(color: OrbitColors.green, width: 2),
                        boxShadow: const [
                          BoxShadow(color: Color(0x995CF2A6), blurRadius: 24),
                        ],
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        size: 64,
                        color: OrbitColors.green,
                      ),
                    ),
                  ],
                ),
              ),
              const ShimmerHeading(
                [ShimmerSpan("You're verified")],
                size: 28,
                textAlign: TextAlign.center,
              ),
              Text(
                'Your selfie matches your photos and your location checks '
                'out. Your profile now shows the verified badge.',
                textAlign: TextAlign.center,
                style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
              ),
              NeonGlow(
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
                  decoration: BoxDecoration(
                    color: OrbitColors.surface1,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: OrbitColors.border1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: [
                      Avatar(
                        draft.firstName.isEmpty
                            ? '?'
                            : draft.firstName.characters.first,
                        size: 36,
                      ),
                      Text(
                        '${draft.firstName}, $age',
                        style: OrbitText.body(weight: FontWeight.w600),
                      ),
                      const VerifiedBadge(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        NeonButton(
          label: "See who's nearby",
          onPressed: () async {
            final ok = await runGuarded(
              context,
              () => ref.read(sessionProvider.notifier).completeOnboarding(),
            );
            if (ok && context.mounted) context.go(Routes.nearby);
          },
        ),
      ],
    );
  }
}
