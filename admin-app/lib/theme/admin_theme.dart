import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminPalette {
  static const Color canvas = Color(0xFFF8FAFC);
  static const Color card = Color(0xFFFFFFFF);
  static const Color subtleSurface = Color(0xFFF1F5F9);
  static const Color hairline = Color(0xFFE2E8F0);
  static const Color ink = Color(0xFF0F172A);
  static const Color mutedInk = Color(0xFF64748B);

  // Dark sidebar & obsidian radar tokens
  static const Color sidebarBg = Color(0xFF0F172A);
  static const Color sidebarSurface = Color(0xFF1E293B);
  static const Color sidebarText = Color(0xFFCBD5E1);
  static const Color sidebarMuted = Color(0xFF64748B);
  static const Color obsidian = Color(0xFF0B1120);

  // Operations Console accents
  static const Color orange = Color(0xFFF97316);
  static const Color orangeDark = Color(0xFFEA580C);
  static const Color orangeSoft = Color(0xFFFFF7ED);
  static const Color orangeBorder = Color(0xFFFDBA74);

  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFFECFDF5);
  static const Color emeraldBorder = Color(0xFFA7F3D0);

  static const Color teal = Color(0xFF0D9488);
  static const Color tealSoft = Color(0xFFF0FDFA);
  static const Color tealBorder = Color(0xFF99F6E4);

  static const Color amber = Color(0xFFD97706);
  static const Color amberSoft = Color(0xFFFFFBEB);

  static const Color sky = Color(0xFF3B82F6);
  static const Color skySoft = Color(0xFFEFF6FF);

  static const Color indigo = Color(0xFF6366F1);
  static const Color indigoSoft = Color(0xFFEEF2FF);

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
        primary: AdminPalette.orange,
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
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AdminPalette.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AdminPalette.canvas,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AdminPalette.hairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AdminPalette.hairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AdminPalette.orange, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AdminPalette.ink,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 42),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AdminPalette.ink,
          backgroundColor: AdminPalette.card,
          side: const BorderSide(color: AdminPalette.hairline),
          minimumSize: const Size(0, 38),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
    );
  }
}
