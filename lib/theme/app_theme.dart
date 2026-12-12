import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';

import 'tokens.dart';

abstract final class AppTheme {
  static ThemeData dark() {
    final base = ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: OrbitColors.bg,
      colorScheme: const ColorScheme.dark(
        surface: OrbitColors.bg,
        primary: OrbitColors.violet,
        secondary: OrbitColors.magenta,
        tertiary: OrbitColors.cyan,
        error: OrbitColors.red,
        onSurface: OrbitColors.white,
        onPrimary: OrbitColors.white,
      ),
      splashFactory: InkRipple.splashFactory,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: OrbitColors.cyan,
        selectionColor: Color(0x5522E4FF),
        selectionHandleColor: OrbitColors.cyan,
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
        bodyColor: OrbitColors.white,
        displayColor: OrbitColors.white,
      ),
    );
  }
}
