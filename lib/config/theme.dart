import 'package:flutter/material.dart';

class AppTheme {
  // Dark mode colors
  static const bg       = Color(0xFF0A0E1A);
  static const surface  = Color(0xFF111827);
  static const border   = Color(0xFF1E2D3D);
  static const text     = Color(0xFFE2E8F0);
  static const muted    = Color(0xFF64748B);

  // Light mode colors
  static const lightBg      = Color(0xFFF8FAFC);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightBorder  = Color(0xFFE2E8F0);
  static const lightText    = Color(0xFF0F172A);
  static const lightMuted   = Color(0xFF64748B);

  // Shared accent colors
  static const green  = Color(0xFF00D084);
  static const red    = Color(0xFFFF4C60);
  static const blue   = Color(0xFF3B82F6);
  static const gold   = Color(0xFFFFC107);
  static const purple = Color(0xFF8B5CF6);

  static ThemeData dark() => ThemeData(
    brightness: Brightness.dark,
    scaffoldBackgroundColor: bg,
    primaryColor: blue,
    colorScheme: const ColorScheme.dark(
      primary: blue, secondary: green, surface: surface, error: red),
    appBarTheme: const AppBarTheme(
      backgroundColor: bg,
      foregroundColor: text,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: text, fontSize: 13,
        fontWeight: FontWeight.w900, letterSpacing: 2),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: blue, unselectedLabelColor: muted,
      indicatorColor: blue,
      labelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5),
      unselectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: blue, foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
      ),
    ),
    dividerColor: border,
    cardColor: surface,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: InputBorder.none,
    ),
  );

  static ThemeData light() => ThemeData(
    brightness: Brightness.light,
    scaffoldBackgroundColor: lightBg,
    primaryColor: blue,
    colorScheme: const ColorScheme.light(
      primary: blue, secondary: green, surface: lightSurface, error: red),
    appBarTheme: const AppBarTheme(
      backgroundColor: lightBg,
      foregroundColor: lightText,
      elevation: 0,
      titleTextStyle: TextStyle(
        color: lightText, fontSize: 13,
        fontWeight: FontWeight.w900, letterSpacing: 2),
    ),
    tabBarTheme: const TabBarThemeData(
      labelColor: blue, unselectedLabelColor: lightMuted,
      indicatorColor: blue,
      labelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5),
      unselectedLabelStyle: TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: blue, foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1),
      ),
    ),
    dividerColor: lightBorder,
    cardColor: lightSurface,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: lightSurface,
      border: InputBorder.none,
    ),
  );
}
