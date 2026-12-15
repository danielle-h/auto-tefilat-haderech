import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

class AppTheme {
  static const Color _pastelGreen = Color.fromARGB(255, 212, 250, 247);
  static const Color _navyBlue = Color(0xFF003E75);
  static const Color _deepAqua = Color(0xFF00838F);
  static const Color _darkTeal = Color(0xFF00474F);
  static const Color _darkGray = Color(0xFF1B1B1B);

  // Transparent status and navigation bars. The AppBar's default style
  // paints the navigation bar black, which Android 15+ ignores but older
  // versions show.
  static const _lightBars = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarContrastEnforced: false,
  );
  static const _darkBars = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarContrastEnforced: false,
  );

  // Built once: the app tells the themes apart with ==, and a new ThemeData
  // with button styles is never equal to another one built the same way.
  static final ThemeData _light = ThemeData(
    colorScheme: ColorScheme.fromSeed(
        seedColor: _deepAqua, surface: _pastelGreen, tertiary: _navyBlue),
    scaffoldBackgroundColor: Colors.white,
    appBarTheme: const AppBarTheme(systemOverlayStyle: _lightBars),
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
        systemOverlayStyle: _darkBars,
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
