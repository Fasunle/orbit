import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

/// A linear gradient that follows CSS `linear-gradient(<angle>deg, ...)`
/// exactly: 0deg points up, 90deg points right, and the gradient line is long
/// enough that the first and last colours touch the box's corners.
///
/// Flutter's [LinearGradient] maps begin and end to the box edges instead, so
/// a 160deg gradient on a tall card would look different from the mockup.
class CssLinearGradient extends Gradient {
  const CssLinearGradient({
    required this.angle,
    required super.colors,
    super.stops,
  });

  /// Angle in degrees, as written in CSS.
  final double angle;

  /// Start and end points of the gradient line for [rect].
  static (Offset, Offset) endpoints(double angle, Rect rect) {
    final rad = angle * math.pi / 180;
    final dx = math.sin(rad);
    final dy = -math.cos(rad);
    final length = (rect.width * dx).abs() + (rect.height * dy).abs();
    final half = Offset(dx, dy) * (length / 2);
    return (rect.center - half, rect.center + half);
  }

  List<double> get _resolvedStops {
    if (stops != null) return stops!;
    final n = colors.length;
    return [for (var i = 0; i < n; i++) n == 1 ? 0.0 : i / (n - 1)];
  }

  @override
  Shader createShader(Rect rect, {TextDirection? textDirection}) {
    final (start, end) = endpoints(angle, rect);
    return ui.Gradient.linear(start, end, colors, _resolvedStops);
  }

  @override
  CssLinearGradient withOpacity(double opacity) => CssLinearGradient(
        angle: angle,
        colors: [for (final c in colors) c.withValues(alpha: opacity)],
        stops: stops,
      );

  @override
  Gradient scale(double factor) => CssLinearGradient(
        angle: angle,
        colors: [for (final c in colors) Color.lerp(null, c, factor)!],
        stops: stops,
      );
}
