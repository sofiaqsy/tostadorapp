import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TColors {
  // Dark espresso palette
  static const bg      = Color(0xFF1A0F0A);
  static const surface = Color(0xFF2A1A10);
  static const card    = Color(0xFF2E1A0E);
  static const border  = Color(0xFF3D2515);

  // Accents
  static const orange  = Color(0xFFFF6B00);
  static const golden  = Color(0xFFE8C547);
  static const cream   = Color(0xFFF5E6D3);
  static const muted   = Color(0xFF9B7D6A);

  // Status
  static const planned    = Color(0xFFE8C547);
  static const inProgress = Color(0xFFFF6B00);
  static const completed  = Color(0xFF4CAF50);
  static const discarded  = Color(0xFF666666);

  static Color statusColor(String status) {
    switch (status) {
      case 'in_progress': return inProgress;
      case 'planned':     return planned;
      case 'completed':   return completed;
      default:            return discarded;
    }
  }

  static String statusLabel(String status) {
    switch (status) {
      case 'in_progress': return 'EN CURSO';
      case 'planned':     return 'PROGRAMADO';
      case 'completed':   return 'COMPLETADO';
      case 'discarded':   return 'DESCARTADO';
      default:            return status.toUpperCase();
    }
  }
}

ThemeData buildTheme() {
  final base = ThemeData.dark();
  return base.copyWith(
    scaffoldBackgroundColor: TColors.bg,
    colorScheme: ColorScheme.dark(
      surface: TColors.surface,
      primary: TColors.orange,
      secondary: TColors.golden,
      onSurface: TColors.cream,
    ),
    textTheme: GoogleFonts.interTextTheme(base.textTheme).apply(
      bodyColor: TColors.cream,
      displayColor: TColors.cream,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: TColors.bg,
      foregroundColor: TColors.cream,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(
        color: TColors.cream,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TColors.orange,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        textStyle: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: TColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: TColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: TColors.orange, width: 2),
      ),
      hintStyle: TextStyle(color: TColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
  );
}
