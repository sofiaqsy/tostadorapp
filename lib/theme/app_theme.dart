import 'package:flutter/material.dart';

/// Paleta idéntica a apartalo-app
class TColors {
  // Base (light theme — igual que apartalo-app)
  static const bg      = Colors.white;
  static const surface = Color(0xFFF3F4F6); // grey.shade100
  static const card    = Colors.white;
  static const border  = Color(0xFFE5E7EB); // grey.shade200

  // Primarios — tomados de apartalo-app
  static const blue    = Color(0xFF2563EB); // primary seed
  static const orange  = Color(0xFFE65100); // acento café / preventa
  static const green   = Color(0xFF4CAF50); // confirmado / completado
  static const red     = Color(0xFFF44336); // error

  // Texto
  static const textPrimary   = Color(0xFF111827); // grey.shade900
  static const textSecondary = Color(0xFF6B7280); // grey.shade500
  static const textMuted     = Color(0xFF9CA3AF); // grey.shade400

  // Warm coffee tones (usados en preventa de apartalo-app)
  static const cream   = Color(0xFFF5E6D3);
  static const brown   = Color(0xFF7B3F00);

  // Status colors — consistentes con apartalo-app
  static const planned    = Color(0xFFF59E0B); // amber
  static const inProgress = Color(0xFFE65100); // deep orange
  static const completed  = Color(0xFF4CAF50); // green
  static const discarded  = Color(0xFF9CA3AF); // grey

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
  return ThemeData(
    colorScheme: ColorScheme.fromSeed(
      seedColor: const Color(0xFF2563EB),
      brightness: Brightness.light,
    ),
    useMaterial3: true,
    scaffoldBackgroundColor: Colors.white,
    fontFamily: 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: TColors.textPrimary,
      elevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: TColors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF2563EB),
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        elevation: 0,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.grey.shade100,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Color(0xFF2563EB), width: 2),
      ),
      hintStyle: TextStyle(color: Colors.grey.shade400),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    cardTheme: CardThemeData(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      color: Colors.white,
    ),
  );
}
