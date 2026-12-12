import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/tokens.dart';

/// Stroke icons copied path-for-path from the mockups' inline SVGs
/// (24-unit viewBox), so they match exactly.
abstract final class OrbitIcons {
  static String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  static Widget _stroke(
    String body, {
    required double size,
    required Color color,
    double width = 1.8,
    bool round = true,
  }) {
    final caps =
        round ? ' stroke-linecap="round" stroke-linejoin="round"' : '';
    return ExcludeSemantics(
      child: SvgPicture.string(
        '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" '
        'fill="none" stroke="${_hex(color)}" stroke-width="$width"$caps>'
        '$body</svg>',
        width: size,
        height: size,
      ),
    );
  }

  /// Back chevron (`M15 5l-7 7 7 7`).
  static Widget back({double size = 18, Color color = OrbitColors.white}) =>
      _stroke('<path d="M15 5l-7 7 7 7"/>', size: size, color: color);

  /// Dropdown chevron (`M6 9l6 6 6-6`).
  static Widget chevronDown({
    double size = 14,
    Color color = OrbitColors.muted,
  }) =>
      _stroke('<path d="M6 9l6 6 6-6"/>', size: size, color: color);

  /// Search magnifier.
  static Widget search({double size = 18, Color color = OrbitColors.muted}) =>
      _stroke(
        '<circle cx="11" cy="11" r="6"/><path d="M20 20l-4.5-4.5"/>',
        size: size,
        color: color,
      );

  /// Check mark (`M5 12.5l4.5 4.5L19 7.5`), stroke 2.4 on Welcome.
  static Widget check({
    double size = 14,
    Color color = OrbitColors.cyan,
    double strokeWidth = 2.4,
  }) =>
      _stroke(
        '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
        size: size,
        color: color,
        width: strokeWidth,
      );

  /// ORBIT logo mark: a planet and its tilted ring.
  static Widget orbitMark({
    double size = 54,
    Color color = OrbitColors.white,
  }) =>
      _stroke(
        '<circle cx="12" cy="12" r="4"/>'
        '<ellipse cx="12" cy="12" rx="10" ry="4.5" '
        'transform="rotate(-25 12 12)"/>',
        size: size,
        color: color,
        round: false,
      );

  /// Apple logo (filled).
  static Widget apple({double size = 18, Color color = OrbitColors.bg}) =>
      ExcludeSemantics(
        child: SvgPicture.string(
          '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24">'
          '<path fill="${_hex(color)}" d="M16.4 12.6c0-2.4 2-3.5 2-3.6-1.1-1.6'
          '-2.8-1.8-3.4-1.8-1.4-.2-2.8.8-3.5.8s-1.9-.8-3.1-.8c-1.6 0-3 .9-3.8 '
          '2.3-1.6 2.8-.4 7 1.2 9.3.8 1.1 1.7 2.4 2.9 2.3 1.2 0 1.6-.7 3-.7s1'
          '.8.7 3.1.7c1.3 0 2.1-1.1 2.8-2.3.9-1.3 1.3-2.6 1.3-2.6s-2.5-1-2.5-'
          '3.6zM14.1 5.6c.6-.8 1.1-1.9 1-3-.9 0-2.1.6-2.7 1.4-.6.7-1.1 1.8-1 '
          '2.9 1 .1 2.1-.5 2.7-1.3z"/></svg>',
          width: size,
          height: size,
        ),
      );
}
