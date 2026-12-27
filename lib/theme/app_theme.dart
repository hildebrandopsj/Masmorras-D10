import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color background = Color(0xFF101418); // Slate Charcoal escuro
  static const Color surface = Color(0xFF1B222A); // Card Surface
  static const Color surfaceLight = Color(0xFF26303B); // Card Elevated
  static const Color primaryGold = Color(0xFFFFC107); // Amber/Gold accent
  static const Color goldDark = Color(0xFFC68A00);

  static const Color pjColor = Color(0xFF2979FF); // Electric Blue
  static const Color pdmColor = Color(0xFFFF9100); // Amber Orange
  static const Color monstroColor = Color(0xFFFF3D00); // Crimson Red

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primaryGold,
      colorScheme: const ColorScheme.dark(
        primary: primaryGold,
        onPrimary: Colors.black,
        secondary: Color(0xFF00E676),
        surface: surface,
        onSurface: Colors.white,
        error: Color(0xFFFF5252),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 4,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: Color(0xFF2E3B4E), width: 1),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: surface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.cinzel(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: primaryGold,
          letterSpacing: 1.2,
        ),
        iconTheme: const IconThemeData(color: primaryGold),
      ),
      textTheme: TextTheme(
        displayLarge: GoogleFonts.cinzel(fontSize: 32, fontWeight: FontWeight.bold, color: primaryGold),
        displayMedium: GoogleFonts.cinzel(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
        titleLarge: GoogleFonts.cinzel(fontSize: 20, fontWeight: FontWeight.w700, color: primaryGold),
        titleMedium: GoogleFonts.cinzel(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white),
        bodyLarge: GoogleFonts.inter(fontSize: 16, color: Colors.white),
        bodyMedium: GoogleFonts.inter(fontSize: 14, color: const Color(0xFFCFD8DC)),
        bodySmall: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF90A4AE)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: primaryGold,
        foregroundColor: Colors.black,
        elevation: 6,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGold,
          foregroundColor: Colors.black,
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGold,
          side: const BorderSide(color: primaryGold, width: 1.5),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 14),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: primaryGold, width: 1),
        ),
        titleTextStyle: GoogleFonts.cinzel(fontSize: 20, fontWeight: FontWeight.bold, color: primaryGold),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceLight,
        labelStyle: GoogleFonts.inter(fontSize: 12, color: Colors.white),
        secondarySelectedColor: primaryGold,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }
}