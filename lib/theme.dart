import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The app's name. Change it here and in the Android/web labels.
const String kAppName = 'Pennyfox';
const String kTagline = 'your cosy little money buddy';

class ThemeProvider with ChangeNotifier {
  ThemeProvider(this._prefs) : _isDarkMode = _prefs.getBool(_key) ?? false;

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
  // Brand colours (fox orange, mint, coral, lilac)
  static const Color primary = Color(0xFFFF8A3D);
  static const Color accent = Color(0xFF2ED8A3);
  static const Color expense = Color(0xFFFF6B81);
  static const Color warning = Color(0xFFFFC24B);
  static const Color savings = Color(0xFF9B8CFF);

  // Dark
  static const Color backgroundDark = Color(0xFF1D1727);
  static const Color cardColorDark = Color(0xFF2B2438);
  static const Color textMainDark = Color(0xFFFFF3E8);
  static const Color textSecondaryDark = Color(0xFFB5A8C2);

  // Light
  static const Color backgroundLight = Color(0xFFFFF6EC);
  static const Color cardColorLight = Color(0xFFFFFFFF);
  static const Color textMainLight = Color(0xFF3B2A25);
  static const Color textSecondaryLight = Color(0xFF8C766B);

  static LinearGradient backgroundGradient(bool dark) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: dark
            ? const [Color(0xFF1D1727), Color(0xFF2A1F3A)]
            : const [Color(0xFFFFF8EE), Color(0xFFFFEBD9), Color(0xFFE9F5E3)],
      );

  /// A rounded card with a soft shadow (shadow only in light mode).
  static BoxDecoration soft(BuildContext context, double radius, {Color? color}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return BoxDecoration(
      color: color ?? Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: dark
          ? null
          : [BoxShadow(color: const Color(0xFF8C5A3C).withAlpha(26), blurRadius: 18, offset: const Offset(0, 6))],
    );
  }

  static FontWeight _fw(double w) => FontWeight.values[((w / 100).round() - 1).clamp(0, 8)];

  /// Fredoka: round, friendly headings.
  static TextStyle heading(Color c, double size, [double weight = 600]) => TextStyle(
        fontFamily: 'Fredoka',
        color: c,
        fontSize: size,
        fontWeight: _fw(weight),
        fontVariations: [FontVariation('wght', weight)],
      );

  /// Nunito: soft, readable body text.
  static TextStyle body(Color c, double size, [double weight = 600]) => TextStyle(
        fontFamily: 'Nunito',
        color: c,
        fontSize: size,
        fontWeight: _fw(weight),
        fontVariations: [FontVariation('wght', weight)],
      );

  static ThemeData _build(bool dark) {
    final main = dark ? textMainDark : textMainLight;
    final secondary = dark ? textSecondaryDark : textSecondaryLight;
    final card = dark ? cardColorDark : cardColorLight;
    final scheme = dark
        ? const ColorScheme.dark(primary: primary, secondary: accent, surface: cardColorDark, error: expense)
        : const ColorScheme.light(primary: primary, secondary: accent, surface: cardColorLight, error: expense);

    return ThemeData(
      brightness: dark ? Brightness.dark : Brightness.light,
      fontFamily: 'Nunito',
      scaffoldBackgroundColor: dark ? backgroundDark : backgroundLight,
      primaryColor: primary,
      cardColor: card,
      colorScheme: scheme,
      textTheme: TextTheme(
        displayLarge: heading(main, 32, 700),
        titleLarge: heading(main, 20, 600),
        titleMedium: heading(main, 16, 600),
        bodyLarge: body(main, 16, 600),
        bodyMedium: body(secondary, 14, 600),
        bodySmall: body(secondary, 12, 600),
        labelLarge: body(main, 14, 700),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: heading(main, 24, 600),
        iconTheme: IconThemeData(color: main),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: primary),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.all(Colors.white),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? primary : secondary.withAlpha(90)),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          shape: const StadiumBorder(),
          textStyle: heading(Colors.white, 18, 600),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary, textStyle: heading(primary, 15, 600)),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide.none,
        backgroundColor: card,
        labelStyle: body(main, 14, 700),
      ),
    );
  }

  static ThemeData get darkTheme => _build(true);
  static ThemeData get lightTheme => _build(false);
}
