import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminPalette {
  static const Color canvas = Color(0xFFF9FAFB);
  static const Color card = Color(0xFFFFFFFF);
  static const Color subtleSurface = Color(0xFFF3F4F6);
  static const Color hairline = Color(0xFFE5E7EB);
  static const Color ink = Color(0xFF09090B);
  static const Color mutedInk = Color(0xFF6B7280);
  static const Color emerald = Color(0xFF059669);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color emeraldBorder = Color(0xFFA7F3D0);
  static const Color amber = Color(0xFFD97706);
  static const Color amberSoft = Color(0xFFFFFBEB);
  static const Color sky = Color(0xFF2563EB);
  static const Color skySoft = Color(0xFFEFF6FF);
  static const Color rose = Color(0xFFDC2626);
  static const Color roseSoft = Color(0xFFFEF2F2);
}

class AdminTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AdminPalette.canvas,
      colorScheme: const ColorScheme.light(
        primary: AdminPalette.ink,
        onPrimary: Colors.white,
        secondary: AdminPalette.emerald,
        onSecondary: Colors.white,
        surface: AdminPalette.card,
        onSurface: AdminPalette.ink,
        error: AdminPalette.rose,
        outline: AdminPalette.hairline,
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: AdminPalette.ink,
        displayColor: AdminPalette.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AdminPalette.card,
        foregroundColor: AdminPalette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AdminPalette.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AdminPalette.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AdminPalette.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AdminPalette.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AdminPalette.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AdminPalette.ink, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminPalette.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AdminPalette.ink,
          backgroundColor: AdminPalette.card,
          side: const BorderSide(color: AdminPalette.hairline),
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
    );
  }
}
