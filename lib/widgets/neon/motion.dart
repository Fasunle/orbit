import 'package:flutter/widgets.dart';
import 'package:flutter_animate/flutter_animate.dart';

/// True when the phone asks for reduced motion. Every neon animation reads
/// this and shows its still state instead of moving.
bool reduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context);

typedef NeonLoopBuilder = Widget Function(
  BuildContext context,
  double t,
  Widget? child,
);

/// Drives a 0 to 1 value in a loop with flutter_animate, the way the CSS
/// `@keyframes` in the mockups do.
///
/// * `reverse: true` matches `0%,100% {A} 50% {B}` keyframes: pass half the
///   CSS duration and the curve plays forward then back.
/// * [delay] matches `animation-delay`: it applies once, before the first loop.
/// * With reduce motion on, [builder] gets [stillValue] and nothing moves.
class NeonLoop extends StatelessWidget {
  const NeonLoop({
    super.key,
    required this.duration,
    required this.builder,
    this.curve = Curves.linear,
    this.reverse = false,
    this.repeat = true,
    this.delay = Duration.zero,
    this.stillValue = 0,
    this.child,
  });

  final Duration duration;
  final NeonLoopBuilder builder;
  final Curve curve;
  final bool reverse;
  final bool repeat;
  final Duration delay;
  final double stillValue;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return builder(context, stillValue, child);
    return Animate(
      delay: delay,
      onPlay: repeat ? (c) => c.repeat(reverse: reverse) : null,
      effects: [
        CustomEffect(
          duration: duration,
          curve: curve,
          builder: (context, value, _) => builder(context, value, child),
        ),
      ],
      child: child ?? const SizedBox.shrink(),
    );
  }
}
