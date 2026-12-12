import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../router/routes.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/orbit_icons.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 8 · Splash (Splash.dc.html).
///
/// On app start the bar fills and the app moves on to Welcome. Opened from
/// the gallery ([autoAdvance] false) it holds at 60%, as in the mockup.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.autoAdvance = true});

  final bool autoAdvance;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
    value: widget.autoAdvance ? 0 : 0.6,
  );

  @override
  void initState() {
    super.initState();
    if (widget.autoAdvance) {
      _progress.forward().whenCompleteOrCancel(() {
        if (mounted) context.go(Routes.welcome);
      });
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
            Semantics(
              label: 'Loading',
              child: AnimatedBuilder(
                animation: _progress,
                builder: (context, _) => _ProgressBar(value: _progress.value),
              ),
            ),
            Text(
              'Every profile photo and location verified',
              style: OrbitText.body(size: 11, color: OrbitColors.muted),
            ),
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
              boxShadow: [BoxShadow(color: Color(0x80D61F73), blurRadius: 12)],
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
