import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider with ChangeNotifier {
  ThemeProvider(this._prefs) : _isDarkMode = _prefs.getBool(_key) ?? true;

  static const _key = 'dark_mode';
  final SharedPreferences _prefs;
  bool _isDarkMode;

  bool get isDarkMode => _isDarkMode;

  void toggleTheme() {
    _isDarkMode = !_isDarkMode;
    _prefs.setBool(_key, _isDarkMode);
    notifyListeners();
  }

  ThemeData get currentTheme => _isDarkMode ? AppTheme.darkTheme : AppTheme.lightTheme;
}

class AppTheme {
  // Common Colors
  static const Color primary = Color(0xFF6B4EFF);
  static const Color accent = Color(0xFF00E096);
  static const Color expense = Color(0xFFFF5B5B);
  static const Color warning = Color(0xFFFFC107);

  // Dark Theme Colors
  static const Color backgroundDark = Color(0xFF161622);
  static const Color cardColorDark = Color(0xFF232336);
  static const Color textMainDark = Color(0xFFFFFFFF);
  static const Color textSecondaryDark = Color(0xFF9E9EAF);

  // Light Theme Colors
  static const Color backgroundLight = Color(0xFFF8F9FA);
  static const Color cardColorLight = Color(0xFFFFFFFF);
  static const Color textMainLight = Color(0xFF1F1F2C);
  static const Color textSecondaryLight = Color(0xFF8B8B97);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: backgroundDark,
      primaryColor: primary,
      cardColor: cardColorDark,
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.dark().textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(color: textMainDark, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.outfit(color: textMainDark, fontWeight: FontWeight.w600),
        bodyLarge: GoogleFonts.outfit(color: textMainDark),
        bodyMedium: GoogleFonts.outfit(color: textSecondaryDark),
      ),
      colorScheme: const ColorScheme.dark(
        primary: primary,
        secondary: accent,
        surface: cardColorDark,
        error: expense,
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      brightness: Brightness.light,
      scaffoldBackgroundColor: backgroundLight,
      primaryColor: primary,
      cardColor: cardColorLight,
      textTheme: GoogleFonts.outfitTextTheme(ThemeData.light().textTheme).copyWith(
        displayLarge: GoogleFonts.outfit(color: textMainLight, fontWeight: FontWeight.bold),
        titleLarge: GoogleFonts.outfit(color: textMainLight, fontWeight: FontWeight.w600),
        bodyLarge: GoogleFonts.outfit(color: textMainLight),
        bodyMedium: GoogleFonts.outfit(color: textSecondaryLight),
      ),
      colorScheme: const ColorScheme.light(
        primary: primary,
        secondary: accent,
        surface: cardColorLight,
        error: expense,
      ),
    );
  }
}
