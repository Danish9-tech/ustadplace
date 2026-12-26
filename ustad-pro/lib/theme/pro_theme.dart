import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProTheme {
  // Doc 07 Modern Design System Tokens (field-ready high contrast)
  static const Color brandInk = Color(0xFF0F172A);
  static const Color brandTeal = Color(0xFF0D9488);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color onlineSoftBg = Color(0xFFECFDF5);
  static const Color obsidian = Color(0xFF0F172A);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberSoftBg = Color(0xFFFFFBEB);
  static const Color crimson = Color(0xFFEF4444);
  static const Color crimsonSoftBg = Color(0xFFFEF2F2);
  static const Color canvas = Color(0xFFF6F8FB);
  static const Color cardSurface = Colors.white;
  static const Color mutedSurface = Color(0xFFEEF2F6);
  static const Color borderHairline = Color(0xFFE5E9F0);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color offlineSlate = Color(0xFF475569);
  static const Color actionBlue = Color(0xFF2563EB);

  // Geometry & Tabular Numerals
  static const double cardRadius = 22;
  static const double buttonRadius = 14;
  static const double pillRadius = 999;
  static const double minTapHeight = 48;
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static BoxDecoration cardDecoration({
    Color color = cardSurface,
    Color borderColor = borderHairline,
    double radius = cardRadius,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: const [
        BoxShadow(
          color: Color(0x0D0F172A),
          blurRadius: 18,
          offset: Offset(0, 6),
        ),
      ],
    );
  }

  static ThemeData light() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brandTeal,
        brightness: Brightness.light,
        primary: brandInk,
        secondary: emeraldDark,
        surface: cardSurface,
      ),
      scaffoldBackgroundColor: canvas,
      appBarTheme: const AppBarTheme(
        backgroundColor: cardSurface,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        foregroundColor: inkPrimary,
      ),
      cardTheme: CardThemeData(
        color: cardSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: borderHairline, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, minTapHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, minTapHeight),
          side: const BorderSide(color: borderHairline, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: canvas,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: borderHairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: borderHairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(buttonRadius),
          borderSide: const BorderSide(color: brandTeal, width: 1.6),
        ),
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
    );
  }

  static ThemeData dark() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF14B8A6),
        brightness: Brightness.dark,
        primary: const Color(0xFF14B8A6),
        secondary: emeraldDark,
        surface: const Color(0xFF131A26),
        onSurface: const Color(0xFFF1F5F9),
      ),
      scaffoldBackgroundColor: const Color(0xFF0B0F17),
      cardColor: const Color(0xFF131A26),
      dividerColor: const Color(0xFF232D3F),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xFF0B0F17),
        foregroundColor: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: const Color(0xFF131A26),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: Color(0xFF232D3F)),
        ),
      ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: const Color(0xFFF1F5F9),
        displayColor: const Color(0xFFFFFFFF),
      ),
    );
  }
}
