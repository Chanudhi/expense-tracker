import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color background = Color(0xFF161622);
  static const Color cardColor = Color(0xFF232336);
  static const Color primary = Color(0xFF6B4EFF);
  static const Color accent = Color(0xFF00E096);
  static const Color expense = Color(0xFFFF5B5B);
  static const Color textMain = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0xFF9E9EAF);
  
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      primaryColor: primary,
      cardColor: cardColor,
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(color: textMain, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.outfit(color: textMain, fontWeight: FontWeight.w600),
        bodyLarge: GoogleFonts.outfit(color: textMain),
        bodyMedium: GoogleFonts.outfit(color: textSecondary),
      ),
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: accent,
        surface: cardColor,
        error: expense,
      ),
    );
  }
}
