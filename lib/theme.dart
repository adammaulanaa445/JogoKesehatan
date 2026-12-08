import 'package:flutter/material.dart';

/// Warna mengikuti web (Tailwind teal/slate).
class AppColors {
  static const teal = Color(0xFF0D9488); // teal-600
  static const tealDark = Color(0xFF0F766E); // teal-700
  static const tealSoft = Color(0xFFF0FDFA); // teal-50
  static const sidebar = Color(0xFF0B4D49);
  static const bg = Color(0xFFF8FAFC);
  static const authBg = Color(0xFFE6F4F2);
  static const ink = Color(0xFF0F172A);
  static const muted = Color(0xFF64748B);
  static const faint = Color(0xFF94A3B8);
  static const line = Color(0xFFE2E8F0);
}

ThemeData buildAppTheme() {
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: AppColors.teal)
        .copyWith(primary: AppColors.teal),
    scaffoldBackgroundColor: AppColors.bg,
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.teal,
        foregroundColor: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
      ),
    ),
  );
}

InputDecoration appInput({String? hint, IconData? icon, Widget? suffix}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.faint, fontSize: 14),
    prefixIcon: icon == null ? null : Icon(icon, size: 20, color: AppColors.faint),
    suffixIcon: suffix,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: b(AppColors.line),
    enabledBorder: b(AppColors.line),
    focusedBorder: b(AppColors.teal, 1.6),
  );
}

class StatusStyle {
  final String label;
  final Color bg;
  final Color fg;
  const StatusStyle(this.label, this.bg, this.fg);
}

/// Sama dengan statusLabel / statusColor di web.
StatusStyle statusStyle(String s) {
  switch (s) {
    case 'menunggu':
      return const StatusStyle('Menunggu', Color(0xFFFEF3C7), Color(0xFFB45309));
    case 'dipanggil':
      return const StatusStyle('Dipanggil', Color(0xFFDBEAFE), Color(0xFF1D4ED8));
    case 'diproses':
    case 'diperiksa':
      return const StatusStyle('Diperiksa', Color(0xFFCCFBF1), Color(0xFF0F766E));
    case 'selesai':
      return const StatusStyle('Selesai', Color(0xFFD1FAE5), Color(0xFF047857));
    case 'booked':
      return const StatusStyle('Terjadwal', Color(0xFFE0F2FE), Color(0xFF0369A1));
    case 'batal':
      return const StatusStyle('Batal', Color(0xFFFEE2E2), Color(0xFFB91C1C));
    default:
      return StatusStyle(s, const Color(0xFFF1F5F9), const Color(0xFF475569));
    
  }
}