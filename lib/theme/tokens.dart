import 'dart:ui';

import 'css_gradient.dart';

/// Design tokens from ai-docs/README.md, plus the extra values the mockups use.
abstract final class OrbitColors {
  // README token table.
  static const bg = Color(0xFF0B0A1A);
  static const surface1 = Color(0xFF16142B);
  static const surface2 = Color(0xFF0E0D22);
  static const surface3 = Color(0xFF1E1C3A);
  static const border1 = Color(0xFF2E2A52);
  static const border2 = Color(0xFF3B3766);
  static const muted = Color(0xFFA9A6C8);
  static const cyan = Color(0xFF22E4FF);
  static const gold = Color(0xFFFFC83D);
  static const green = Color(0xFF5CF2A6);
  static const red = Color(0xFFFF5C7A);
  static const violet = Color(0xFF6A3DF5);
  static const magenta = Color(0xFFD61F73);
  static const white = Color(0xFFFFFFFF);

  /// Card, group and input border ("cards now use #3A2F6E").
  static const cardBorder = Color(0xFF3A2F6E);

  // Shimmer text stops.
  static const shimmerViolet = Color(0xFFB06BFF);
  static const shimmerPink = Color(0xFFFF4FA3);

  // Coins.
  static const coinRing = Color(0xFF8A5A00);
  static const goldPanel = Color(0xFF2A2210);

  // Tinted panels and icon circles.
  static const tintCyan = Color(0xFF12213A);
  static const tintGreen = Color(0xFF1E3B2E);
  static const tintViolet = Color(0xFF221A44);
  static const tintRed = Color(0xFF3A1424);
  static const tintIndigo = Color(0xFF2A1F5C);
  static const tintGoldDeep = Color(0xFF1F1A0C);

  // Avatar / photo card gradient end points.
  static const teal = Color(0xFF0FA3B8);
  static const orange = Color(0xFFFF8A3D);
}

/// Gradients used across the app.
abstract final class OrbitGradients {
  /// Active states (segments, toggles, badges, logo tile): the same deep
  /// plasma as the primary button, so every "on" thing reads as one family.
  static const action = CssLinearGradient(
    angle: 100,
    colors: plasma,
    stops: [0, 0.55, 1],
  );

  /// Shimmer heading: cyan to #B06BFF to #FF4FA3 and back to cyan.
  static const shimmerColors = [
    OrbitColors.cyan,
    OrbitColors.shimmerViolet,
    OrbitColors.shimmerPink,
    OrbitColors.cyan,
  ];

  /// 160deg avatar and photo-card gradients, in the order the mockups use them.
  static const violetMagenta = [OrbitColors.violet, OrbitColors.magenta];
  static const tealViolet = [OrbitColors.teal, OrbitColors.violet];
  static const magentaOrange = [OrbitColors.magenta, OrbitColors.orange];
  static const goldMagenta = [OrbitColors.gold, OrbitColors.magenta];
  static const muted = [OrbitColors.border2, OrbitColors.surface3];

  /// Avatar palettes indexed by a person's `palette` value.
  static const avatarPalettes = [
    violetMagenta,
    tealViolet,
    magentaOrange,
    goldMagenta,
  ];

  static CssLinearGradient card(List<Color> colors) =>
      CssLinearGradient(angle: 160, colors: colors);

  /// Primary button core: deep electric indigo through violet into a
  /// restrained magenta. Darker than [action] so the light edge reads.
  static const plasma = [
    Color(0xFF2A14B8),
    Color(0xFF5A32F0),
    Color(0xFF9B1F9E),
  ];

  /// Light that travels around primary buttons' edge.
  static const aurora = [
    OrbitColors.cyan,
    Color(0xFF7B5CFF),
    Color(0xFFFF3D9A),
    Color(0x0022E4FF),
    OrbitColors.cyan,
  ];
}

abstract final class OrbitRadii {
  static const button = 28.0; // 56 high

  /// Primary and secondary buttons: a crisp, engineered corner.
  static const buttonCore = 16.0;
  static const buttonSmall = 26.0; // 52 high
  static const card = 18.0;
  static const chip = 18.0; // 36 high
  static const pill = 11.0; // 22 high
  static const iconBox = 10.0;
  static const input = 14.0;
}

abstract final class OrbitSizes {
  static const buttonHeight = 56.0;
  static const buttonHeightSmall = 52.0;
  static const chipHeight = 36.0;
  static const pillHeight = 22.0;
  static const touchTarget = 44.0;
}

/// Filled segment colours of the 6-step onboarding progress bar, as drawn in
/// PhoneCode, BasicInfo, Interests and Selfie. The sixth step has no mockup
/// yet, so it repeats magenta.
const onboardingStepColors = [
  Color(0xFF6A3DF5),
  Color(0xFF7E37DA),
  Color(0xFF9C2FC0),
  Color(0xFFB827A0),
  Color(0xFFD61F73),
  Color(0xFFD61F73),
];
