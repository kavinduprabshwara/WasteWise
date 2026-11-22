import 'package:flutter/material.dart';

abstract final class Palette {
  static const forest = Color(0xFF154C3A);
  static const ink = Color(0xFF203C32);
  static const muted = Color(0xFF687970);
  static const canvas = Color(0xFFF6F8F3);
  static const mint = Color(0xFFE5F0DD);
  static const line = Color(0xFFE1E7DF);
}

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(
    seedColor: Palette.forest,
    primary: Palette.forest,
    surface: Colors.white,
    onSurface: Palette.ink,
  ),
  scaffoldBackgroundColor: Palette.canvas,
  appBarTheme: const AppBarTheme(
    backgroundColor: Palette.canvas,
    foregroundColor: Palette.ink,
    surfaceTintColor: Colors.transparent,
    centerTitle: false,
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.all(18),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: const BorderSide(color: Palette.line),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 54),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
  ),
  navigationBarTheme: const NavigationBarThemeData(
    backgroundColor: Colors.white,
    indicatorColor: Palette.mint,
    elevation: 0,
  ),
  dividerColor: Palette.line,
);
