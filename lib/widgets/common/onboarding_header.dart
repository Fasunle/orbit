import 'package:flutter/widgets.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import 'neon_icon_button.dart';
import 'orbit_icons.dart';

/// Onboarding top bar: back button, the ORBIT wordmark and "n / 6".
class OnboardingTopBar extends StatelessWidget {
  const OnboardingTopBar({
    super.key,
    required this.step,
    required this.onBack,
    this.total = 6,
  });

  final int step;
  final int total;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          NeonIconButton(
            icon: OrbitIcons.back(),
            semanticLabel: 'Back',
            onPressed: onBack,
          ),
          Text(
            'ORBIT',
            style: OrbitText.display(size: 15, letterSpacing: 15 * 0.18),
          ),
          SizedBox(
            width: 44,
            child: Text(
              '$step / $total',
              textAlign: TextAlign.right,
              style: OrbitText.body(size: 12, color: OrbitColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

/// Six 4 px segments with a 4 px gap. Filled segments use the colour each
/// mockup draws for that step.
class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.step, this.total = 6});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Step $step of $total',
      excludeSemantics: true,
      child: Row(
        spacing: 4,
        children: [
          for (var i = 0; i < total; i++)
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i < step
                      ? onboardingStepColors[i]
                      : OrbitColors.border1,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
