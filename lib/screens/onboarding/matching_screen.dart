import 'dart:async';
import 'dart:math' as math;

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 35 · Matching loader (Matching.dc.html). Opens Discover after a
/// short wait when [autoAdvance] is true.
class MatchingScreen extends StatefulWidget {
  const MatchingScreen({super.key, this.autoAdvance = true});
  final bool autoAdvance;

  @override
  State<MatchingScreen> createState() => _MatchingScreenState();
}

class _MatchingScreenState extends State<MatchingScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.autoAdvance) {
      _timer = Timer(const Duration(milliseconds: 2800), () {
        if (mounted) context.go(Routes.discover);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const orbiters = [
      ('A', OrbitGradients.violetMagenta),
      ('T', OrbitGradients.tealViolet),
      ('Z', OrbitGradients.magentaOrange),
      ('M', OrbitGradients.goldMagenta),
    ];
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 32),
      gap: 16,
      children: [
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 28,
            children: [
              SizedBox(
                width: 300,
                height: 300,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 260,
                      height: 260,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0x5922E4FF)),
                      ),
                    ),
                    const OrbitSpinner(
                      size: 300,
                      strokeWidth: 3,
                      top: OrbitColors.cyan,
                      right: OrbitColors.violet,
                      bottom: OrbitColors.magenta,
                      period: Duration(milliseconds: 2400),
                      glowColor: OrbitColors.cyan,
                    ),
                    NeonLoop(
                      duration: const Duration(seconds: 9),
                      builder: (context, t, _) {
                        final a = t * 2 * math.pi;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            for (var i = 0; i < orbiters.length; i++)
                              Transform.translate(
                                offset: Offset.fromDirection(
                                  a + i * math.pi / 2,
                                  130,
                                ),
                                child: Avatar(
                                  orbiters[i].$1,
                                  size: 40,
                                  colors: orbiters[i].$2,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                    NeonGlow(
                      borderRadius: BorderRadius.circular(48),
                      child: const GlowAvatar(
                        initial: 'K',
                        size: 96,
                        glow: false,
                        fontSize: 40,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                spacing: 8,
                children: [
                  const ShimmerHeading(
                    [ShimmerSpan('Finding your people')],
                    size: 24,
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    'Matching on your interests, age range and distance',
                    textAlign: TextAlign.center,
                    style: OrbitText.body(color: OrbitColors.muted),
                  ),
                ],
              ),
              const _BouncingDots(),
            ],
          ),
        ),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            InterestPill('Music'),
            InterestPill('Tech'),
            InterestPill('Food'),
            InterestPill('22 to 32', shared: false),
            InterestPill('Within 10 km', shared: false),
          ],
        ),
      ],
    );
  }
}

class _BouncingDots extends StatelessWidget {
  const _BouncingDots();

  @override
  Widget build(BuildContext context) {
    const colors = [
      OrbitColors.cyan,
      OrbitColors.shimmerViolet,
      OrbitColors.shimmerPink,
    ];
    return Semantics(
      label: 'Loading',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          for (var i = 0; i < 3; i++)
            NeonLoop(
              duration: const Duration(milliseconds: 600),
              reverse: true,
              curve: Curves.easeInOut,
              delay: Duration(milliseconds: 150 * i),
              builder: (context, t, child) => Transform.translate(
                offset: Offset(0, -6 * t),
                child: child,
              ),
              child: StatusDot(color: colors[i]),
            ),
        ],
      ),
    );
  }
}
