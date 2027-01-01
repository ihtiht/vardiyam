import 'package:flutter/material.dart';

class ShiftPalette {
  static const Color day = Color(0xFFF59E0B); // Amber (Gündüz nöbeti)
  static const Color night = Color(0xFF6366F1); // İndigo (Gece nöbeti)
  static const Color rest = Color(0xFF10B981); // Zümrüt yeşil (1. ve 2. istirahat tek renk)
  static const Color rest1 = rest;
  static const Color rest2 = rest;
  static const Color leave = Color(0xFF8B5CF6); // Mor (İzin)
  static const Color openVisit = Color(0xFF38BDF8); // Açık mavi (Açık görüş işareti)

  static const Color darkBg = Color(0xFF0B101B);
  static const Color darkCard = Color(0xFF131B2C);
  static const Color darkCardBorder = Color(0xFF22304A);

  static const Color lightBg = Color(0xFFF3F6FB);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightCardBorder = Color(0xFFE2E8F0);
}

class AppTheme {
  static ThemeData dark() {
    const scheme = ColorScheme.dark(
      primary: Color(0xFFF59E0B),
      secondary: Color(0xFF0EA5E9),
      surface: ShiftPalette.darkCard,
      onSurface: Color(0xFFF1F5F9),
      onPrimary: Color(0xFF0B101B),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: ShiftPalette.darkBg,
      cardTheme: CardThemeData(
        color: ShiftPalette.darkCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: ShiftPalette.darkCardBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ShiftPalette.darkBg,
        foregroundColor: Color(0xFFF8FAFC),
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: const Color(0xFF0F1625),
        indicatorColor: ShiftPalette.day.withOpacity(0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? ShiftPalette.day : const Color(0xFF94A3B8),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? ShiftPalette.day : const Color(0xFF94A3B8),
          );
        }),
      ),
      dividerColor: ShiftPalette.darkCardBorder,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1E293B),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  static ThemeData light() {
    const scheme = ColorScheme.light(
      primary: Color(0xFFD97706),
      secondary: Color(0xFF0284C7),
      surface: ShiftPalette.lightCard,
      onSurface: Color(0xFF0F172A),
      onPrimary: Colors.white,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: ShiftPalette.lightBg,
      cardTheme: CardThemeData(
        color: ShiftPalette.lightCard,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: ShiftPalette.lightCardBorder, width: 1),
        ),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: ShiftPalette.lightBg,
        foregroundColor: Color(0xFF0F172A),
        elevation: 0,
        centerTitle: false,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFD97706).withOpacity(0.14),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? const Color(0xFFB45309) : const Color(0xFF64748B),
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? const Color(0xFFB45309) : const Color(0xFF64748B),
          );
        }),
      ),
      dividerColor: ShiftPalette.lightCardBorder,
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
