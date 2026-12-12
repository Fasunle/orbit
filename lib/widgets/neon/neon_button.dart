import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../theme/text_styles.dart';
import '../../theme/tokens.dart';
import 'motion.dart';
import 'pressable.dart';

/// Primary action. A deep plasma core with a glass top highlight, a light
/// that slowly travels around the edge, and a beam that sweeps across now
/// and then. The glow is steady and soft: no colour pulsing.
class NeonButton extends StatefulWidget {
  const NeonButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.height = OrbitSizes.buttonHeight,
    this.radius,
    this.fontSize = 15,
    this.leading,
    this.trailing,
    this.gap = 10,
    this.expand = true,
    this.horizontalPadding = 0,
    this.glow = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;

  /// Defaults to [OrbitRadii.buttonCore]: crisp, not a bubbly pill.
  final double? radius;
  final double fontSize;
  final Widget? leading;
  final Widget? trailing;
  final double gap;

  /// Fill the available width.
  final bool expand;
  final double horizontalPadding;

  /// Off for buttons that sit on busy backgrounds: no halo, no motion.
  final bool glow;

  @override
  State<NeonButton> createState() => _NeonButtonState();
}

class _NeonButtonState extends State<NeonButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 5200),
  );

  bool get _enabled => widget.onPressed != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncLoop();
  }

  @override
  void didUpdateWidget(NeonButton old) {
    super.didUpdateWidget(old);
    _syncLoop();
  }

  void _syncLoop() {
    final animate = _enabled && widget.glow && !reduceMotion(context);
    if (animate && !_loop.isAnimating) {
      _loop.repeat();
    } else if (!animate && _loop.isAnimating) {
      _loop.stop();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.radius ?? OrbitRadii.buttonCore;
    final r = BorderRadius.circular(radius);
    final enabled = _enabled;

    final content = SizedBox(
      height: widget.height,
      width: widget.expand ? double.infinity : null,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: widget.horizontalPadding),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: widget.gap,
          children: [
            ?widget.leading,
            Text(
              widget.label,
              style: OrbitText.body(
                size: widget.fontSize,
                weight: FontWeight.w600,
                letterSpacing: 0.4,
                color: enabled ? OrbitColors.white : OrbitColors.muted,
              ).copyWith(
                shadows: enabled
                    ? const [Shadow(color: Color(0x6622E4FF), blurRadius: 10)]
                    : null,
              ),
            ),
            ?widget.trailing,
          ],
        ),
      ),
    );

    return Semantics(
      button: true,
      enabled: enabled,
      child: Pressable(
        onTap: widget.onPressed,
        builder: (context, pressed, child) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: r,
            boxShadow: enabled && widget.glow
                ? [
                    BoxShadow(
                      color: const Color(0xFF5A32F0)
                          .withValues(alpha: pressed ? 0.30 : 0.45),
                      blurRadius: pressed ? 14 : 26,
                      spreadRadius: -6,
                      offset: const Offset(0, 10),
                    ),
                    const BoxShadow(
                      color: Color(0x2622E4FF),
                      blurRadius: 18,
                      spreadRadius: -4,
                    ),
                  ]
                : null,
          ),
          child: AnimatedBuilder(
            animation: _loop,
            builder: (context, child) => CustomPaint(
              painter: _PlasmaPainter(
                t: _loop.value,
                radius: radius,
                enabled: enabled,
                pressed: pressed,
                animated: widget.glow,
              ),
              child: child,
            ),
            child: child,
          ),
        ),
        child: content,
      ),
    );
  }
}

class _PlasmaPainter extends CustomPainter {
  const _PlasmaPainter({
    required this.t,
    required this.radius,
    required this.enabled,
    required this.pressed,
    required this.animated,
  });

  final double t;
  final double radius;
  final bool enabled;
  final bool pressed;
  final bool animated;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    if (!enabled) {
      canvas.drawRRect(rrect, Paint()..color = OrbitColors.surface3);
      canvas.drawRRect(
        rrect.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = OrbitColors.border2,
      );
      return;
    }

    // Core.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment(-1, -0.4),
          end: Alignment(1, 0.4),
          colors: OrbitGradients.plasma,
          stops: [0, 0.55, 1],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipRRect(rrect);

    // Glass: bright top half fading out, plus a faint floor reflection.
    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.55),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x38FFFFFF), Color(0x00FFFFFF)],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.55)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, size.height * 0.7, size.width, size.height * 0.3),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Color(0x2622E4FF), Color(0x0022E4FF)],
        ).createShader(
          Rect.fromLTWH(0, size.height * 0.7, size.width, size.height * 0.3),
        ),
    );

    // Beam: crosses during the first 30% of each loop, then rests.
    const beamShare = 0.3;
    if (animated && t < beamShare) {
      final p = Curves.easeInOutCubic.transform(t / beamShare);
      final bandW = size.height * 1.1;
      final x = -bandW + (size.width + bandW * 2) * p;
      canvas.save();
      canvas.translate(x, 0);
      canvas.skew(-0.45, 0);
      final band = Rect.fromLTWH(-bandW / 2, 0, bandW, size.height);
      canvas.drawRect(
        band,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = const LinearGradient(
            colors: [Color(0x00FFFFFF), Color(0x40FFFFFF), Color(0x00FFFFFF)],
          ).createShader(band),
      );
      canvas.restore();
    }

    if (pressed) {
      canvas.drawRect(rect, Paint()..color = const Color(0x1F000000));
    }
    canvas.restore();

    // Edge: a dim base line plus a travelling arc of aurora light.
    final edge = rrect.deflate(0.75);
    canvas.drawRRect(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0x40FFFFFF),
    );
    canvas.drawRRect(
      edge,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..shader = SweepGradient(
          colors: OrbitGradients.aurora,
          stops: const [0, 0.18, 0.36, 0.62, 1],
          transform: GradientRotation(t * 2 * math.pi),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_PlasmaPainter old) =>
      old.t != t ||
      old.radius != radius ||
      old.enabled != enabled ||
      old.pressed != pressed ||
      old.animated != animated;
}
