import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../router/routes.dart';
import '../../services/device_services.dart';
import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import '../../widgets/common/kit.dart';
import '../../widgets/common/onboarding_header.dart';
import '../../widgets/common/orbit_screen.dart';
import '../../widgets/neon/neon.dart';

/// Screen 2 · Location check (Verify.dc.html).
class VerifyScreen extends ConsumerStatefulWidget {
  const VerifyScreen({super.key});

  @override
  ConsumerState<VerifyScreen> createState() => _VerifyScreenState();
}

class _VerifyScreenState extends ConsumerState<VerifyScreen> {
  bool _busy = false;
  String _city = 'Lekki, Lagos';

  Future<void> _verify() async {
    setState(() => _busy = true);
    final city = await ref.read(locationServiceProvider).verifyLocation();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _city = city;
    });
    context.go(Routes.verified);
  }

  @override
  Widget build(BuildContext context) {
    return OrbitScreen(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
      gap: 18,
      orbs: const [
        Orb(
          color: OrbitColors.teal,
          opacity: 0.25,
          diameter: 300,
          left: -120,
          top: 220,
        ),
      ],
      children: [
        OnboardingTopBar(
          step: 5,
          onBack: () => goBack(context, Routes.photos),
        ),
        const StepProgress(step: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            const ShimmerHeading(
              [
                ShimmerSpan('Real people. '),
                ShimmerSpan('Real places.', color: OrbitColors.cyan),
              ],
              size: 30,
              height: 1.12,
            ),
            Text(
              'Two quick checks keep the community honest. You get the '
              'verified badge when both pass.',
              style: OrbitText.body(height: 1.5, color: OrbitColors.muted),
            ),
          ],
        ),
        const NeonCard(
          padding: EdgeInsets.all(14),
          child: _CheckRow(
            icon: Icons.face_outlined,
            iconBg: OrbitColors.tintGreen,
            iconColor: OrbitColors.green,
            title: 'Selfie check',
            subtitle: 'Matched to your photos',
            status: 'DONE',
            statusColor: OrbitColors.green,
          ),
        ),
        NeonCard(
          padding: const EdgeInsets.all(14),
          borderColor: OrbitColors.violet,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 14,
            children: [
              const _CheckRow(
                icon: Icons.location_on_outlined,
                iconBg: OrbitColors.tintIndigo,
                iconColor: OrbitColors.cyan,
                title: 'Location check',
                subtitle: 'Confirms you are where you say',
                status: 'NEXT',
                statusColor: OrbitColors.cyan,
              ),
              Container(
                height: 150,
                decoration: BoxDecoration(
                  color: OrbitColors.surface2,
                  borderRadius: BorderRadius.circular(14),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    const Positioned.fill(
                      child: CustomPaint(painter: MapSketchPainter()),
                    ),
                    const Center(
                      child: Icon(
                        Icons.location_on_rounded,
                        size: 34,
                        color: OrbitColors.magenta,
                        shadows: [
                          Shadow(color: OrbitColors.magenta, blurRadius: 14),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 12,
                      bottom: 10,
                      child: Text(
                        _city,
                        style: OrbitText.display(
                          size: 14,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Positioned(
                      right: 12,
                      top: 10,
                      child: Text(
                        'Shown to others as your city',
                        style: OrbitText.body(
                          size: 11,
                          color: OrbitColors.muted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                'Your exact spot is never shown. Others see your city and a '
                'rounded distance, like “3 km away”.',
                style: OrbitText.body(
                  size: 12,
                  height: 1.5,
                  color: OrbitColors.muted,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        NeonButton(
          label: _busy ? 'Checking location…' : 'Allow location and verify',
          onPressed: _busy ? null : _verify,
        ),
      ],
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.statusColor,
  });

  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String subtitle;
  final String status;
  final Color statusColor;

  @override
  Widget build(BuildContext context) => Row(
        spacing: 14,
        children: [
          IconCircle(
            icon: icon,
            size: 44,
            background: iconBg,
            color: iconColor,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 3,
              children: [
                Text(
                  title,
                  style: OrbitText.body(size: 15, weight: FontWeight.w600),
                ),
                Text(
                  subtitle,
                  style: OrbitText.body(size: 12, color: OrbitColors.muted),
                ),
              ],
            ),
          ),
          TagPill(
            status,
            height: 26,
            color: statusColor,
            background: iconBg,
          ),
        ],
      );
}

/// Simple street-map sketch: a few roads and blocks.
class MapSketchPainter extends CustomPainter {
  const MapSketchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = OrbitColors.border1
      ..strokeWidth = 6
      ..style = PaintingStyle.stroke;
    final thin = Paint()
      ..color = const Color(0xFF1E1C3A)
      ..strokeWidth = 2;
    for (var x = 0.0; x < size.width; x += 38) {
      canvas.drawLine(Offset(x, 0), Offset(x + 30, size.height), thin);
    }
    for (var y = 12.0; y < size.height; y += 34) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 8), thin);
    }
    final path = Path()
      ..moveTo(0, size.height * 0.62)
      ..quadraticBezierTo(
        size.width * 0.5,
        size.height * 0.4,
        size.width,
        size.height * 0.55,
      );
    canvas.drawPath(path, road);
    canvas.drawCircle(
      size.center(Offset.zero),
      34,
      Paint()..color = const Color(0x2222E4FF),
    );
    canvas.drawCircle(
      size.center(Offset.zero),
      34,
      Paint()
        ..color = const Color(0x8022E4FF)
        ..style = PaintingStyle.stroke,
    );
  }

  @override
  bool shouldRepaint(MapSketchPainter old) => false;
}
