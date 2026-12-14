import 'package:flutter/material.dart';

class AppTheme {
  // Primary brand colors
  static const Color primaryGreen = Color(0xFF245548);
  static const Color darkGreen = Color(0xFF173F32);
  static const Color gold = Color(0xFFD4AF78);

  // Background colors
  static const Color ivory = Color(0xFFF8F4EB);
  static const Color white = Color(0xFFFFFFFF);
  static const Color surfaceOlive = Color(0xFFE9ECD9);

  // Text colors
  static const Color textDark = Color(0xFF242820);
  static const Color textMuted = Color(0xFF77766E);

  // Label colors
  static const Color labelPrimary = Color(0xFF245548);
  static const Color labelSecondary = Color(0xFF77766E);
  static const Color labelHint = Color(0xFF77766E);
  static const Color labelDisabled = Color(0xFF999999);
  static const Color labelSelected = Color(0xFFFFFFFF);

  // Borders
  static const Color border = Color(0xFFE3DED2);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,

      scaffoldBackgroundColor: ivory,

      colorScheme: ColorScheme.fromSeed(
        seedColor: primaryGreen,
        primary: primaryGreen,
        secondary: gold,
        surface: white,
      ),

      cardTheme: const CardThemeData(
        color: surfaceOlive,
        elevation: 1,
        margin: EdgeInsets.zero,
      ),

      appBarTheme: const AppBarTheme(
        backgroundColor: ivory,
        foregroundColor: textDark,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: textDark,
          fontSize: 21,
          fontWeight: FontWeight.bold,
        ),
      ),

      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: white,
        labelStyle: TextStyle(
          color: labelPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        floatingLabelStyle: TextStyle(
          color: primaryGreen,
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
        hintStyle: TextStyle(
          color: labelHint,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),

      textTheme: const TextTheme(
        bodyLarge: TextStyle(
          color: textDark,
          fontSize: 16,
        ),
        bodyMedium: TextStyle(
          color: textDark,
          fontSize: 15,
        ),
        bodySmall: TextStyle(
          color: labelSecondary,
          fontSize: 14,
        ),
        titleMedium: TextStyle(
          color: textDark,
          fontSize: 18,
          fontWeight: FontWeight.w600,
        ),
      ),

      fontFamily: 'Roboto',
    );
  }
}