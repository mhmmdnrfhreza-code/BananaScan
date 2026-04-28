import 'package:flutter/material.dart';

class AppTheme {
  // === Warna Utama ===
  static const Color background   = Color(0xFF0D1110);
  static const Color surface      = Color(0xFF151C18);
  static const Color surfaceCard  = Color(0xFF1A2420);
  static const Color surfaceBorder= Color(0xFF243028);

  static const Color primary      = Color(0xFF3A8C5C);
  static const Color primaryLight = Color(0xFF4DAB70);
  static const Color primaryDark  = Color(0xFF2A6B44);

  static const Color accent       = Color(0xFFC8F564);
  static const Color accentWarm   = Color(0xFFF4C542);
  static const Color danger       = Color(0xFFE05A3A);

  static const Color textPrimary  = Color(0xFFF0F4F1);
  static const Color textSecondary= Color(0xFF8BA394);
  static const Color textHint     = Color(0xFF4A6459);

  static ThemeData get dark {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary:   primary,
        secondary: accent,
        surface:   surface,
        error:     danger,
        onPrimary: Colors.white,
        onSecondary: background,
        onSurface: textPrimary,
      ),
      fontFamily: 'SF Pro Display',
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: textPrimary),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(color: textPrimary, fontWeight: FontWeight.w700),
        headlineMedium: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
        bodyLarge: TextStyle(color: textPrimary),
        bodyMedium: TextStyle(color: textSecondary),
        labelSmall: TextStyle(color: textHint, letterSpacing: 1.2),
      ),
    );
  }
}
