import 'package:flutter/material.dart';

abstract final class AppTheme {
  static const navy = Color(0xFF123B5D);
  static const blue = Color(0xFF2878B5);
  static const teal = Color(0xFF159A8C);
  static const background = Color(0xFFF5F8FC);
  static const border = Color(0xFFDCE5EE);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(seedColor: navy).copyWith(
      primary: navy,
      secondary: blue,
      tertiary: teal,
      onTertiary: const Color(0xFF082F2B),
      surface: Colors.white,
      onSurface: const Color(0xFF182B3C),
      onSurfaceVariant: const Color(0xFF4F6272),
      outline: const Color(0xFF748696),
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: navy,
        scrolledUnderElevation: 0,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: shape,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: shape,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: background,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        errorMaxLines: 3,
      ),
    );
  }
}
