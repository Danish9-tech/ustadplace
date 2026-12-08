import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UstadTheme {
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldDark = Color(0xFF059669);
  static const Color obsidian = Color(0xFF09090B);
  static const Color amber = Color(0xFFF59E0B);

  static ThemeData daylight() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: emerald,
        brightness: Brightness.light,
        primary: obsidian,
        secondary: emeraldDark,
      ),
      scaffoldBackgroundColor: const Color(0xFFF3F4F6),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
    );
  }

  static ThemeData darkObsidian() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: emerald,
        brightness: Brightness.dark,
        primary: emerald,
        secondary: emerald,
        surface: const Color(0xFF111827),
      ),
      scaffoldBackgroundColor: obsidian,
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme),
    );
  }
}
