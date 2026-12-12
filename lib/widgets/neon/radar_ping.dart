import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import 'motion.dart';

/// Radar ping (`nPulse`): a ring that grows from scale 0.55 to 1.7 while
/// fading from 85% to 0, ease-out, 2.4 s. Stack two with half-period delays
/// for the double ping used on NearbyRadar and Verified.
class RadarPing extends StatelessWidget {
  const RadarPing({
    super.key,
    required this.size,
    required this.color,
    this.strokeWidth = 1.5,
    this.period = const Duration(milliseconds: 2400),
    this.delay = Duration.zero,
  });

  final double size;
  final Color color;
  final double strokeWidth;
  final Duration period;
  final Duration delay;

  /// Still state: the ring at its natural size (scale 1).
  static const _still = (1 - 0.55) / (1.7 - 0.55);

  @override
  Widget build(BuildContext context) {
    final ring = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: color, width: strokeWidth),
      ),
    );
    return IgnorePointer(
      child: NeonLoop(
        duration: period,
        curve: Curves.easeOut,
        delay: delay,
        stillValue: _still,
        child: ring,
        builder: (context, t, child) => Opacity(
          opacity: 0.85 * (1 - t),
          child: Transform.scale(
            scale: lerpDouble(0.55, 1.7, t)!,
            child: child,
          ),
        ),
      ),
    );
  }
}
