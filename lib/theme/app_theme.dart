import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color bgDeep = Color(0xFF0B1120);
  static const Color bgSurface = Color(0xFF162032);
  static const Color bgCard = Color(0xFF1E293B);
  static const Color borderSubtle = Color(0xFF334155);

  static const Color gold = Color(0xFFF59E0B);
  static const Color goldLight = Color(0xFFFDE68A);
  static const Color emerald = Color(0xFF10B981);
  static const Color crimson = Color(0xFFEF4444);

  // Proximity heat colors
  static const Color heatHot = Color(0xFFEA580C); // distance 1
  static const Color heatWarm = Color(0xFFD97706); // distance 2
  static const Color heatCool = Color(0xFF334155); // distance 3+

  static Color tileLight = const Color(0xFF263348);
  static Color tileDark = const Color(0xFF1A2538);

  static ThemeData darkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: bgDeep,
      colorScheme: const ColorScheme.dark(
        primary: gold,
        secondary: emerald,
        surface: bgSurface,
        error: crimson,
      ),
      textTheme: base.textTheme.apply(
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        bodyColor: Colors.white,
        displayColor: Colors.white,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: borderSubtle),
        ),
      ),
    );
  }

  static TextStyle displayTitle({double size = 36, Color color = gold}) {
    return GoogleFonts.cinzel(
      fontSize: size,
      fontWeight: FontWeight.w800,
      letterSpacing: 1.6,
      color: color,
    );
  }
}
