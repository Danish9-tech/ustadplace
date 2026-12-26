import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UstadTheme {
  // Legacy / Yango splash aliases preserved for backwards compatibility
  static const Color yangoRed = Color(0xFFFF1E1E);
  static const Color yangoRedDark = Color(0xFFD91414);

  // Doc 07 Modern Design System Tokens
  static const Color brandInk = Color(0xFF0F172A);
  static const Color brandTeal = Color(0xFF0D9488);
  static const Color brandTealSoft = Color(0xFFCCFBF1);
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color onlineSoftBg = Color(0xFFECFDF5);
  static const Color obsidian = Color(0xFF0F172A);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberSoftBg = Color(0xFFFFFBEB);
  static const Color amberInk = Color(0xFF92400E);
  static const Color slateMuted = Color(0xFF64748B);
  static const Color crimson = Color(0xFFEF4444);
  static const Color crimsonSoftBg = Color(0xFFFEF2F2);
  static const Color surfaceBg = Color(0xFFF6F8FB);
  static const Color surfaceCard = Color(0xFFFFFFFF);
  static const Color borderHairline = Color(0xFFE5E9F0);

  // Geometry constants
  static const double cardRadius = 22;
  static const double buttonRadius = 14;
  static const double pillRadius = 999;
  static const double sheetRadius = 28;
  static const double minTapHeight = 48;

  // Tabular numerals for aligned PKR prices, timers, and ratings
  static const List<FontFeature> tabular = [FontFeature.tabularFigures()];

  static BoxDecoration cardDecoration({
    Color color = surfaceCard,
    Color borderColor = borderHairline,
    double radius = cardRadius,
    bool elevated = true,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: elevated
          ? const [
              BoxShadow(
                color: Color(0x0F0F172A),
                blurRadius: 20,
                offset: Offset(0, 8),
              ),
            ]
          : null,
    );
  }

  static ThemeData daylight() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: brandTeal,
        brightness: Brightness.light,
        primary: brandInk,
        secondary: brandTeal,
        surface: surfaceCard,
        error: crimson,
      ),
      scaffoldBackgroundColor: surfaceBg,
    );
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: brandInk,
      displayColor: brandInk,
    );
    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: surfaceCard,
        foregroundColor: brandInk,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        surfaceTintColor: Colors.transparent,
        centerTitle: false,
        titleTextStyle: textTheme.titleMedium?.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w800,
          color: brandInk,
          letterSpacing: -0.3,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: borderHairline, width: 1),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brandInk,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, minTapHeight),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brandInk,
          minimumSize: const Size(0, minTapHeight),
          side: const BorderSide(color: borderHairline, width: 1.2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(buttonRadius),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceBg,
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
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(pillRadius),
        ),
        side: const BorderSide(color: borderHairline),
      ),
    );
  }

  static ThemeData darkObsidian() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF14B8A6),
        brightness: Brightness.dark,
        primary: const Color(0xFF14B8A6),
        secondary: brandTeal,
        surface: const Color(0xFF131A26),
        onSurface: const Color(0xFFF1F5F9),
        error: crimson,
      ),
      scaffoldBackgroundColor: const Color(0xFF0B0F17),
      cardColor: const Color(0xFF131A26),
      dividerColor: const Color(0xFF232D3F),
    );
    final textTheme = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: const Color(0xFFF1F5F9),
      displayColor: const Color(0xFFFFFFFF),
    );
    return base.copyWith(
      textTheme: textTheme,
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
          side: const BorderSide(color: Color(0xFF232D3F), width: 1),
        ),
      ),
    );
  }
}
