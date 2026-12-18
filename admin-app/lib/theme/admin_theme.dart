import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminPalette {
  // Deep Obsidian / Dark Navy Console surfaces (1:1 with admin-web screenshot)
  static const Color canvas = Color(0xFF070C18);
  static const Color card = Color(0xFF0F172A);
  static const Color subtleSurface = Color(0xFF162033);
  static const Color hairline = Color(0xFF1E293B);
  static const Color hairlineStrong = Color(0xFF334155);
  static const Color ink = Color(0xFFF8FAFC);
  static const Color mutedInk = Color(0xFF94A3B8);

  // Sidebar & Radar Map tokens
  static const Color sidebarBg = Color(0xFF0B1120);
  static const Color sidebarSurface = Color(0xFF162033);
  static const Color sidebarText = Color(0xFFCBD5E1);
  static const Color sidebarMuted = Color(0xFF64748B);
  static const Color obsidian = Color(0xFF060B16);

  // Operations Console accents & translucent dark pill fills
  static const Color orange = Color(0xFFF97316);
  static const Color orangeDark = Color(0xFFEA580C);
  static const Color orangeSoft = Color(0xFF2B170B);
  static const Color orangeBorder = Color(0xFF9A3412);

  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0xFF062E24);
  static const Color emeraldBorder = Color(0xFF065F46);

  static const Color teal = Color(0xFF14B8A6);
  static const Color tealSoft = Color(0xFF082F2E);
  static const Color tealBorder = Color(0xFF115E59);

  static const Color amber = Color(0xFFF59E0B);
  static const Color amberSoft = Color(0xFF291D07);
  static const Color amberBorder = Color(0xFF92400E);

  static const Color sky = Color(0xFF3B82F6);
  static const Color skySoft = Color(0xFF0F2142);
  static const Color skyBorder = Color(0xFF1D4ED8);

  static const Color indigo = Color(0xFF8B5CF6);
  static const Color indigoSoft = Color(0xFF1E173B);
  static const Color indigoBorder = Color(0xFF5B21B6);

  static const Color rose = Color(0xFFEF4444);
  static const Color roseSoft = Color(0xFF2D1015);
  static const Color roseBorder = Color(0xFF991B1B);
}

class AdminTheme {
  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AdminPalette.canvas,
      colorScheme: const ColorScheme.dark(
        primary: AdminPalette.orange,
        onPrimary: Colors.white,
        secondary: AdminPalette.emerald,
        onSecondary: Colors.white,
        surface: AdminPalette.card,
        onSurface: AdminPalette.ink,
        error: AdminPalette.rose,
        onError: Colors.white,
        outline: AdminPalette.hairline,
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: AdminPalette.ink,
        displayColor: AdminPalette.ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AdminPalette.sidebarBg,
        foregroundColor: AdminPalette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AdminPalette.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AdminPalette.hairlineStrong),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AdminPalette.card,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: AdminPalette.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AdminPalette.hairline, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AdminPalette.obsidian,
        hintStyle: const TextStyle(color: AdminPalette.sidebarMuted, fontSize: 12),
        labelStyle: const TextStyle(color: AdminPalette.mutedInk, fontSize: 12),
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
          backgroundColor: AdminPalette.orangeDark,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 40),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AdminPalette.ink,
          backgroundColor: AdminPalette.subtleSurface,
          side: const BorderSide(color: AdminPalette.hairlineStrong),
          minimumSize: const Size(0, 38),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AdminPalette.orange,
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
        ),
      ),
      dividerColor: AdminPalette.hairline,
    );
  }
}
