import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../router/routes.dart';
import '../../state/session.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 8 · Splash (Splash.dc.html).
///
/// App entry. Restores the session while the bar fills, then moves on:
/// signed out to Welcome, mid sign-up to Basic info, set up to Discover.
/// If the session can't be checked (offline) it offers a retry.
/// Opened from the gallery ([autoAdvance] false) it holds at 60%.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key, this.autoAdvance = true});

  final bool autoAdvance;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
    value: widget.autoAdvance ? 0 : 0.6,
  );
  bool _barDone = false;

  @override
  void initState() {
    super.initState();
    if (widget.autoAdvance) {
      _progress.forward().whenCompleteOrCancel(() {
        _barDone = true;
        _maybeLeave();
      });
    }
  }

  void _maybeLeave() {
    if (!mounted || !_barDone || !widget.autoAdvance) return;
    final session = ref.read(sessionProvider).value;
    if (session == null) return;
    context.go(switch (session.status) {
      SessionStatus.signedOut => Routes.welcome,
      SessionStatus.onboarding => Routes.basicInfo,
      SessionStatus.active => Routes.discover,
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(sessionProvider, (_, _) => _maybeLeave());
    final failed = widget.autoAdvance && ref.watch(sessionProvider).hasError;
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
      gap: 16,
      background: const [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(painter: _SplashOrbitPainter()),
          ),
        ),
      ],
      children: [
        const Spacer(),
        Padding(
          padding: const EdgeInsets.only(bottom: 60),
          child: Column(
            spacing: 18,
            children: [
              NeonGlow(
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  width: 96,
                  height: 96,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: OrbitGradients.action,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: OrbitIcons.orbitMark(size: 54),
                ),
              ),
              // letter-spacing 0.2em with margin-right -0.2em: shift right by
              // half the trailing space so the letters sit centred.
              Transform.translate(
                offset: const Offset(34 * 0.2 / 2, 0),
                child: Text(
                  'ORBIT',
                  style: OrbitText.display(size: 34, letterSpacing: 34 * 0.2),
                ),
              ),
              Text(
                'Real people. Right nearby.',
                style: OrbitText.body(size: 15, color: OrbitColors.muted),
              ),
            ],
          ),
        ),
        const Spacer(),
        Column(
          spacing: 10,
          children: [
            if (failed) ...[
              Text(
                "Can't reach ORBIT right now.",
                style: OrbitText.body(size: 13, color: OrbitColors.muted),
              ),
              SizedBox(
                width: 180,
                child: NeonButton(
                  label: 'Try again',
                  height: 48,
                  onPressed: () =>
                      ref.read(sessionProvider.notifier).retry(),
                ),
              ),
            ] else ...[
              Semantics(
                label: 'Loading',
                child: AnimatedBuilder(
                  animation: _progress,
                  builder: (context, _) =>
                      _ProgressBar(value: _progress.value),
                ),
              ),
              Text(
                'Every profile photo and location verified',
                style: OrbitText.body(size: 11, color: OrbitColors.muted),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Container(
        width: 120,
        height: 4,
        color: OrbitColors.border1,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: value,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              gradient: OrbitGradients.action,
              boxShadow: [BoxShadow(color: Color(0x805A32F0), blurRadius: 12)],
            ),
            child: SizedBox(height: 4),
          ),
        ),
      ),
    );
  }
}

/// Three orbit rings and three glowing dots, placed from the screen centre
/// exactly as the mockup's `left: 50%; top: 50%` margins put them.
class _SplashOrbitPainter extends CustomPainter {
  const _SplashOrbitPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final ringCenter = c.translate(0, -40);

    void ring(double diameter, double stroke, Color color) {
      canvas.drawCircle(
        ringCenter,
        diameter / 2 - stroke / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..color = color,
      );
    }

    ring(520, 1, OrbitColors.border1);
    ring(360, 1, OrbitColors.border2);
    ring(220, 1.5, OrbitColors.cyan.withValues(alpha: 0.6));

    void dot(Offset topLeft, double d, Color color, double glow) {
      final center = c + topLeft + Offset(d / 2, d / 2);
      canvas.drawCircle(
        center,
        d / 2,
        Paint()
          ..color = color
          ..maskFilter = MaskFilter.blur(
            BlurStyle.normal,
            Shadow.convertRadiusToSigma(glow),
          ),
      );
      canvas.drawCircle(center, d / 2, Paint()..color = color);
    }

    dot(const Offset(60, -154), 14, OrbitColors.cyan, 18);
    dot(const Offset(-190, 30), 10, OrbitColors.gold, 14);
    dot(const Offset(-120, -260), 12, OrbitColors.magenta, 16);
  }

  @override
  bool shouldRepaint(_SplashOrbitPainter old) => false;
}
