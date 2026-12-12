import 'package:flutter/painting.dart';
import 'package:google_fonts/google_fonts.dart';

import 'tokens.dart';

/// Type: Unbounded for display and headings, Inter for everything else.
abstract final class OrbitText {
  /// Unbounded. Page headings use 800 at 22 to 30; header titles 600 at 16.
  static TextStyle display({
    required double size,
    FontWeight weight = FontWeight.w800,
    Color color = OrbitColors.white,
    double? height,
    double? letterSpacing,
    List<Shadow>? shadows,
  }) =>
      GoogleFonts.unbounded(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        shadows: shadows,
      );

  /// Inter. Body is 14 with line height 1.5; captions 12 to 13.
  static TextStyle body({
    double size = 14,
    FontWeight weight = FontWeight.w400,
    Color color = OrbitColors.white,
    double? height,
    double? letterSpacing,
    TextDecoration? decoration,
    Color? decorationColor,
  }) =>
      GoogleFonts.inter(
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
        letterSpacing: letterSpacing,
        decoration: decoration,
        decorationColor: decorationColor,
      );

  /// Section labels: Inter 600 11, uppercase, letter spacing 0.12em, cyan.
  static TextStyle sectionLabel() => body(
        size: 11,
        weight: FontWeight.w600,
        color: OrbitColors.cyan,
        letterSpacing: 11 * 0.12,
      );
}
