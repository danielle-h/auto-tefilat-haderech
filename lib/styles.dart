import 'package:flutter/material.dart';

class AppTheme {
  static const Color _pastelGreen = Color.fromARGB(255, 212, 250, 247);
  static const Color _navyBlue = Color(0xFF003E75);
  static const Color _deepAqua = Color(0xFF00838F);
  static const Color _darkTeal = Color(0xFF00474F);
  static const Color _darkGray = Color(0xFF1B1B1B);

  // Built once: the app tells the themes apart with ==, and a new ThemeData
  // with button styles is never equal to another one built the same way.
  static final ThemeData _light = ThemeData(
    colorScheme: ColorScheme.fromSeed(
        seedColor: _deepAqua, surface: _pastelGreen, tertiary: _navyBlue),
    scaffoldBackgroundColor: Colors.white,
  );

  static final ThemeData _dark = _buildDark();

  static ThemeData _buildDark() {
    final colorScheme = ColorScheme.fromSeed(
            surface: _deepAqua,
            seedColor: _pastelGreen,
            secondary: _deepAqua,
            brightness: Brightness.dark)
        .copyWith(surface: _darkGray);
    return ThemeData(
      colorScheme: colorScheme,
      // Dark teal instead of black, so dark mode isn't so somber.
      appBarTheme: const AppBarTheme(
        backgroundColor: _darkTeal,
        foregroundColor: Colors.white,
      ),
      // Buttons were hard to see on the dark background: give them a
      // lighter fill and a teal border.
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF2C2C2C),
          side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.6)),
        ),
      ),
    );
  }

  static ThemeData lightTheme() => _light;

  static ThemeData darkTheme() => _dark;
}
