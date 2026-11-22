import 'package:flutter/material.dart';

abstract final class Palette {
  static const forest = Color(0xFF154C3A),
      ink = Color(0xFF203C32),
      muted = Color(0xFF687970),
      canvas = Color(0xFFF6F8F3),
      mint = Color(0xFFE5F0DD),
      line = Color(0xFFE1E7DF);
}

ThemeData buildTheme({bool dark = false}) {
  final scheme = ColorScheme.fromSeed(
    seedColor: Palette.forest,
    brightness: dark ? Brightness.dark : Brightness.light,
    primary: dark ? const Color(0xFFABD69F) : Palette.forest,
    surface: dark ? const Color(0xFF18271F) : Colors.white,
    onSurface: dark ? const Color(0xFFE4EDE5) : Palette.ink,
    onSurfaceVariant: dark ? const Color(0xFFAFBFB3) : Palette.muted,
  );
  final canvas = dark ? const Color(0xFF101C16) : Palette.canvas;
  final line = dark ? const Color(0xFF344A3D) : Palette.line;
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    dividerColor: line,
    appBarTheme: AppBarTheme(
      backgroundColor: canvas,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surface,
      contentPadding: const EdgeInsets.all(18),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: line),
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
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      indicatorColor: scheme.secondaryContainer,
      elevation: 0,
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: canvas,
      indicatorColor: scheme.secondaryContainer,
    ),
    chipTheme: ChipThemeData(side: BorderSide(color: line)),
  );
}
