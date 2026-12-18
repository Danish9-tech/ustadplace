import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminThemeController extends ChangeNotifier {
  AdminThemeController._();
  static final AdminThemeController instance = AdminThemeController._();

  // Light content + dark navy sidebar is the default Operations Console theme.
  bool _isDark = false;
  bool get isDark => _isDark;

  void toggle() {
    _isDark = !_isDark;
    notifyListeners();
  }

  void setDark(bool value) {
    if (_isDark == value) return;
    _isDark = value;
    notifyListeners();
  }
}

class AdminPalette {
  static bool get isDark => AdminThemeController.instance.isDark;

  // Always-dark Navy Sidebar & Radar Map tokens
  static const Color sidebarBg = Color(0xFF0B1120);
  static const Color sidebarSurface = Color(0xFF162033);
  static const Color sidebarHairline = Color(0xFF1E293B);
  static const Color sidebarText = Color(0xFFCBD5E1);
  static const Color sidebarMuted = Color(0xFF64748B);
  static const Color mapCanvas = Color(0xFF090F1E);

  // Content Surfaces & Typography (Light warm off-white vs Dark obsidian)
  static Color get canvas =>
      isDark ? const Color(0xFF070C18) : const Color(0xFFF6F5F1);
  static Color get card =>
      isDark ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF);
  static Color get topbarBg =>
      isDark ? const Color(0xFF0B1120) : const Color(0xFFFFFFFF);
  static Color get subtleSurface =>
      isDark ? const Color(0xFF162033) : const Color(0xFFF1F5F9);
  static Color get hairline =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get hairlineStrong =>
      isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
  static Color get ink =>
      isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  static Color get mutedInk =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get obsidian =>
      isDark ? const Color(0xFF060B16) : const Color(0xFFF8FAFC);

  // Operations Console accents (constant brand tones)
  static const Color orange = Color(0xFFF97316);
  static const Color orangeDark = Color(0xFFEA580C);
  static const Color emerald = Color(0xFF10B981);
  static const Color teal = Color(0xFF14B8A6);
  static const Color amber = Color(0xFFF59E0B);
  static const Color sky = Color(0xFF3B82F6);
  static const Color indigo = Color(0xFF8B5CF6);
  static const Color rose = Color(0xFFEF4444);

  // Pill soft backgrounds & borders adapt cleanly between Light & Dark
  static Color get orangeSoft =>
      isDark ? const Color(0xFF2B170B) : const Color(0xFFFFF7ED);
  static Color get orangeBorder =>
      isDark ? const Color(0xFF9A3412) : const Color(0xFFFDBA74);

  static Color get emeraldSoft =>
      isDark ? const Color(0xFF062E24) : const Color(0xFFECFDF5);
  static Color get emeraldBorder =>
      isDark ? const Color(0xFF065F46) : const Color(0xFF6EE7B7);

  static Color get tealSoft =>
      isDark ? const Color(0xFF082F2E) : const Color(0xFFF0FDFA);
  static Color get tealBorder =>
      isDark ? const Color(0xFF115E59) : const Color(0xFF5EEAD4);

  static Color get amberSoft =>
      isDark ? const Color(0xFF291D07) : const Color(0xFFFFFBEB);
  static Color get amberBorder =>
      isDark ? const Color(0xFF92400E) : const Color(0xFFFCD34D);

  static Color get skySoft =>
      isDark ? const Color(0xFF0F2142) : const Color(0xFFEFF6FF);
  static Color get skyBorder =>
      isDark ? const Color(0xFF1D4ED8) : const Color(0xFF93C5FD);

  static Color get indigoSoft =>
      isDark ? const Color(0xFF1E173B) : const Color(0xFFF5F3FF);
  static Color get indigoBorder =>
      isDark ? const Color(0xFF5B21B6) : const Color(0xFFC4B5FD);

  static Color get roseSoft =>
      isDark ? const Color(0xFF2D1015) : const Color(0xFFFEF2F2);
  static Color get roseBorder =>
      isDark ? const Color(0xFF991B1B) : const Color(0xFFFCA5A5);
}

class AdminTheme {
  static ThemeData get current => AdminPalette.isDark ? dark() : light();

  static ThemeData light() => _build(darkMode: false);

  static ThemeData dark() => _build(darkMode: true);

  static ThemeData _build({required bool darkMode}) {
    final canvasColor =
        darkMode ? const Color(0xFF070C18) : const Color(0xFFF6F5F1);
    final cardColor =
        darkMode ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF);
    final topbarColor =
        darkMode ? const Color(0xFF0B1120) : const Color(0xFFFFFFFF);
    final subtleColor =
        darkMode ? const Color(0xFF162033) : const Color(0xFFF1F5F9);
    final inputFillColor =
        darkMode ? const Color(0xFF060B16) : const Color(0xFFF8FAFC);
    final hairlineColor =
        darkMode ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
    final hairlineStrongColor =
        darkMode ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
    final inkColor =
        darkMode ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
    final mutedColor =
        darkMode ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    final base = ThemeData(
      useMaterial3: true,
      brightness: darkMode ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: canvasColor,
      colorScheme: darkMode
          ? ColorScheme.dark(
              primary: AdminPalette.orange,
              onPrimary: Colors.white,
              secondary: AdminPalette.emerald,
              onSecondary: Colors.white,
              surface: cardColor,
              onSurface: inkColor,
              error: AdminPalette.rose,
              onError: Colors.white,
              outline: hairlineColor,
            )
          : ColorScheme.light(
              primary: AdminPalette.orange,
              onPrimary: Colors.white,
              secondary: AdminPalette.emerald,
              onSecondary: Colors.white,
              surface: cardColor,
              onSurface: inkColor,
              error: AdminPalette.rose,
              onError: Colors.white,
              outline: hairlineColor,
            ),
    );
    return base.copyWith(
      textTheme: GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
        bodyColor: inkColor,
        displayColor: inkColor,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: topbarColor,
        foregroundColor: inkColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: hairlineStrongColor),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: cardColor,
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: cardColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: hairlineColor, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: inputFillColor,
        hintStyle: const TextStyle(color: AdminPalette.sidebarMuted, fontSize: 12),
        labelStyle: TextStyle(color: mutedColor, fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: hairlineColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: hairlineColor),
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
          foregroundColor: inkColor,
          backgroundColor: subtleColor,
          side: BorderSide(color: hairlineStrongColor),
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
      dividerColor: hairlineColor,
    );
  }
}
