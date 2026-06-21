import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  // Nền chủ đạo
  static const Color darkBg = Color(0xFF0B101D);
  static const Color darkCardBg = Color(0xFF121A2E);
  
  static const Color lightBg = Color(0xFFF4F6F9);
  static const Color lightCardBg = Color(0xFFFFFFFF);

  // Chỉ báo trạng thái
  static const Color onlineNeon = Color(0xFF00E676);
  static const Color offlineGray = Color(0xFF78909C);
  static const Color alertCrimson = Color(0xFFFF1744);
  static const Color amberGold = Color(0xFFFFD600);

  // Điểm nhấn và Cảm biến
  static const Color cyberCyan = Color(0xFF0D9488); // Màu Ocean Teal / Aqua Emerald cao cấp thay cho xanh nước
  static const Color royalBlue = Color(0xFF2979FF);

  // Màu chữ
  static const Color darkTextPrimary = Colors.white;
  static const Color darkTextSecondary = Color(0xFF94A3B8);
  static const Color lightTextPrimary = Color(0xFF1E293B);
  static const Color lightTextSecondary = Color(0xFF64748B);
}

class AppTheme {
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBg,
      cardColor: AppColors.darkCardBg,
      primaryColor: AppColors.royalBlue,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.royalBlue,
        secondary: AppColors.cyberCyan,
        error: AppColors.alertCrimson,
        surface: AppColors.darkCardBg,
      ),
      textTheme: TextTheme(
        // Cấp 1: Hero Sensor dùng Outfit
        displayLarge: GoogleFonts.outfit(
          fontSize: 40,
          fontWeight: FontWeight.w800,
          color: AppColors.darkTextPrimary,
        ),
        // Cấp 2: Large Title dùng Outfit
        titleLarge: GoogleFonts.outfit(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.darkTextPrimary,
        ),
        // Cấp 3: Card Header dùng Inter
        titleMedium: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.darkTextPrimary,
        ),
        // Cấp 4: Body Copy dùng Inter
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.darkTextSecondary,
        ),
        // Cấp 5: Micro Text dùng Inter
        bodySmall: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.darkTextSecondary,
        ),
      ),
    );
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBg,
      cardColor: AppColors.lightCardBg,
      primaryColor: AppColors.royalBlue,
      colorScheme: const ColorScheme.light(
        primary: AppColors.royalBlue,
        secondary: AppColors.cyberCyan,
        error: AppColors.alertCrimson,
        surface: AppColors.lightCardBg,
      ),
      textTheme: TextTheme(
        // Cấp 1: Hero Sensor dùng Outfit
        displayLarge: GoogleFonts.outfit(
          fontSize: 40,
          fontWeight: FontWeight.w800,
          color: AppColors.lightTextPrimary,
        ),
        // Cấp 2: Large Title dùng Outfit
        titleLarge: GoogleFonts.outfit(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          color: AppColors.lightTextPrimary,
        ),
        // Cấp 3: Card Header dùng Inter
        titleMedium: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.lightTextPrimary,
        ),
        // Cấp 4: Body Copy dùng Inter
        bodyMedium: GoogleFonts.inter(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: AppColors.lightTextSecondary,
        ),
        // Cấp 5: Micro Text dùng Inter
        bodySmall: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w500,
          color: AppColors.lightTextSecondary,
        ),
      ),
    );
  }
}
