import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../services/device_services.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/onboarding_header.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 29 · Selfie check (Selfie.dc.html). Fills the ring over about
/// 5 seconds, runs the stubbed check, then moves on to the location check.
class SelfieScreen extends ConsumerStatefulWidget {
  const SelfieScreen({super.key, this.autoAdvance = true});
  final bool autoAdvance;

  @override
  ConsumerState<SelfieScreen> createState() => _SelfieScreenState();
}

class _SelfieScreenState extends ConsumerState<SelfieScreen> {
  double _progress = 0.68;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.autoAdvance) {
      _progress = 0;
      _timer = Timer.periodic(const Duration(milliseconds: 50), (t) {
        setState(() => _progress = math.min(1, _progress + 0.01));
        if (_progress >= 1) {
          t.cancel();
          _finish();
        }
      });
    }
  }

  Future<void> _finish() async {
    final ok = await ref.read(selfieServiceProvider).verifySelfie();
    if (!mounted) return;
    if (ok) context.pushReplacement(Routes.verify);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pct = (_progress * 100).round();
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      gap: 16,
      children: [
        OnboardingTopBar(
          step: 4,
          onBack: () => goBack(context, Routes.photos),
        ),
        const StepProgress(step: 4),
        const ShimmerHeading(
          [ShimmerSpan('Quick selfie check')],
          size: 24,
          textAlign: TextAlign.center,
        ),
        Text(
          'Move your face into the circle and follow the light. It takes '
          'about 5 seconds.',
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 13, height: 1.5, color: OrbitColors.muted),
        ),
        SizedBox(
          height: 340,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: const Size.square(300),
                painter: _RingPainter(_progress),
              ),
              Container(
                width: 270,
                height: 270,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    center: Alignment(0, -0.2),
                    colors: [Color(0xFF3A3570), OrbitColors.surface1],
                  ),
                ),
                child: const Icon(
                  Icons.face_outlined,
                  size: 150,
                  color: Color(0x66A9A6C8),
                ),
              ),
              Positioned(
                bottom: 0,
                child: Semantics(
                  liveRegion: true,
                  child: Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: OrbitColors.tintCyan,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: OrbitColors.cyan),
                    ),
                    child: Text(
                      pct >= 100 ? 'Checking…' : 'Hold still… $pct%',
                      style: OrbitText.body(
                        size: 13,
                        weight: FontWeight.w600,
                        color: OrbitColors.cyan,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            for (final (icon, label) in const [
              (Icons.wb_sunny_outlined, 'Good light'),
              (Icons.visibility_outlined, 'Look straight'),
              (Icons.person_outline_rounded, 'Just you'),
            ])
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 6,
                children: [
                  Icon(icon, size: 14, color: OrbitColors.cyan),
                  Text(
                    label,
                    style: OrbitText.body(size: 12, color: OrbitColors.muted),
                  ),
                ],
              ),
          ],
        ),
        const Spacer(),
        Text(
          'The selfie is only compared with your photos and is never shown '
          'on your profile.',
          textAlign: TextAlign.center,
          style: OrbitText.body(size: 11, height: 1.5, color: OrbitColors.muted),
        ),
      ],
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.progress);
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(2.5);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..color = OrbitColors.border1;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    canvas.drawArc(
      rect,
      -math.pi / 2,
      math.pi * 2 * progress,
      false,
      base
        ..color = OrbitColors.cyan
        ..maskFilter = const MaskFilter.blur(BlurStyle.solid, 4),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}
