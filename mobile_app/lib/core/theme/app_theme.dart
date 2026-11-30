import 'package:flutter/material.dart';

/// Material 3 theme and semantic flood-risk color palette.
class AppTheme {
  AppTheme._();

  static const Color normalGreen = Color(0xFF1B8A4B);
  static const Color normalGreenBg = Color(0xFFE8F5EE);
  static const Color warningRed = Color(0xFFC62828);
  static const Color warningRedBg = Color(0xFFFDECEC);
  static const Color cautionAmber = Color(0xFFD97706);
  static const Color cautionAmberBg = Color(0xFFFEF3C7);
  static const Color primaryNavy = Color(0xFF0F3D5E);
  static const Color surfaceSlate = Color(0xFFF4F7FA);

  static ThemeData get lightTheme {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryNavy,
      brightness: Brightness.light,
      surface: surfaceSlate,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: surfaceSlate,
      appBarTheme: const AppBarTheme(
        backgroundColor: primaryNavy,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1.5,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: primaryNavy.withValues(alpha: 0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 12,
              color: primaryNavy,
            );
          }
          return const TextStyle(fontWeight: FontWeight.w500, fontSize: 12);
        }),
      ),
    );
  }
}
