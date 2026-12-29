import 'package:flutter/material.dart';

class AppTheme {
  static const Color background = Color(0xFFF8F9FA);
  static const Color foreground = Color(0xFF212529);
  static const Color card = Color(0xFFFFFFFF);
  static const Color primaryColor = Color(0xFF1976D2);
  static const Color secondaryColor = Color(0xFFE3F2FD);
  static const Color muted = Color(0xFFF5F5F5);
  static const Color borderColor = Color.fromRGBO(0, 0, 0, 0.12);
  static const Color destructive = Color(0xFFDC3545);
  static const double radius = 24.0;

  static final ThemeData theme = ThemeData(
    useMaterial3: true,
    colorScheme: const ColorScheme(
      brightness: Brightness.light,
      primary: primaryColor,
      onPrimary: Colors.white,
      secondary: secondaryColor,
      onSecondary: primaryColor,
      error: destructive,
      onError: Colors.white,
      background: background,
      onBackground: foreground,
      surface: card,
      onSurface: foreground,
    ),
    scaffoldBackgroundColor: background,
    appBarTheme: const AppBarTheme(
      backgroundColor: card,
      foregroundColor: foreground,
      elevation: 0,
      surfaceTintColor: card,
      titleTextStyle: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: foreground,
      ),
      iconTheme: IconThemeData(color: foreground),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radius),
        ),
        minimumSize: const Size.fromHeight(50),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primaryColor,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: borderColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: const BorderSide(color: primaryColor, width: 1.8),
      ),
      labelStyle: const TextStyle(color: foreground, fontWeight: FontWeight.w500),
      hintStyle: TextStyle(color: foreground.withOpacity(0.6)),
    ),
    cardTheme: CardThemeData(
      color: card,
      elevation: 4,
      shadowColor: Colors.black.withOpacity(0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(32),
      ),
    ),
    textTheme: TextTheme(
      titleLarge: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: foreground),
      titleMedium: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: foreground),
      bodyMedium: const TextStyle(fontSize: 15, color: foreground),
      bodySmall: TextStyle(fontSize: 14, color: foreground.withOpacity(0.7)),
    ),
  );
}
