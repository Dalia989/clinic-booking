import 'package:flutter/material.dart';

/// The clinic's own look: a deep teal taken from the signage, a warm amber for
/// anything that needs attention, and a near-white background so printed
/// patient lists stay readable on a bright reception desk.
///
/// The brief asks for a layout, style and colour scheme of my own, so none of
/// the Material default colour seeds are used.
class ClinicTheme {
  const ClinicTheme._();

  static const Color teal = Color(0xFF0E6E66);
  static const Color tealDark = Color(0xFF0A514B);
  static const Color amber = Color(0xFFE4A11B);
  static const Color surface = Color(0xFFF5F7F6);
  static const Color ink = Color(0xFF1C2B2A);
  static const Color danger = Color(0xFFA4262C);

  /// Spacing is kept to one scale so screens line up with each other.
  static const double gapSmall = 8;
  static const double gap = 16;
  static const double gapLarge = 24;

  /// Forms are limited to this width. On a phone it has no effect; on a wide
  /// window it stops a text field stretching to 1200 pixels, which Unit 3
  /// flagged as a readability problem.
  static const double formMaxWidth = 460;

  static ThemeData build() {
    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: teal,
      primary: teal,
      secondary: amber,
      surface: surface,
      error: danger,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: surface,
      appBarTheme: const AppBarTheme(
        backgroundColor: teal,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD3DBDA)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFD3DBDA)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: teal, width: 2),
        ),
        // A disabled field has to look disabled: the UPDATE screen opens with
        // every field locked, and the grey fill is what tells the user why
        // typing does nothing.
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: Color(0xFFE1E5E4)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tealDark,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          side: const BorderSide(color: teal),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 1,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w700,
          color: ink,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: ink,
        ),
        bodyMedium: TextStyle(fontSize: 14, color: ink),
      ),
    );
  }
}
