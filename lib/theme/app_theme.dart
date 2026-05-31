import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  AppColors._();

  static const bg = Color(0xFF000000);
  static const bg2 = Color(0xFF0F0F0F);
  static const bg3 = Color(0xFF1A1A1A);
  static const bg4 = Color(0xFF242424);

  static const white = Color(0xFFFFFFFF);
  static const white60 = Color(0x99FFFFFF);
  static const white30 = Color(0x4DFFFFFF);
  static const white12 = Color(0x1FFFFFFF);
  static const white06 = Color(0x0FFFFFFF);

  static const green = Color(0xFF30D158);
  static const amber = Color(0xFFFFD60A);
  static const red = Color(0xFFFF453A);
  static const blue = Color(0xFF0A84FF);

  static const greenBg = Color(0x1F30D158);
  static const amberBg = Color(0x1FFFD60A);
  static const redBg = Color(0x1FFF453A);
  static const blueBg = Color(0x1F0A84FF);

  static const greenBorder = Color(0x3330D158);
  static const amberBorder = Color(0x33FFD60A);
  static const redBorder = Color(0x33FF453A);
}

class AppTheme {
  AppTheme._();

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: AppColors.bg,
        colorScheme: const ColorScheme.dark(
          surface: AppColors.bg,
          primary: AppColors.white,
          secondary: AppColors.white60,
        ),
        textTheme: GoogleFonts.dmSansTextTheme(
          const TextTheme(
            displayLarge: TextStyle(color: AppColors.white),
            displayMedium: TextStyle(color: AppColors.white),
            bodyLarge: TextStyle(color: AppColors.white),
            bodyMedium: TextStyle(color: AppColors.white60),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.bg,
          foregroundColor: AppColors.white,
          elevation: 0,
          systemOverlayStyle: SystemUiOverlayStyle.light,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          backgroundColor: AppColors.bg2,
          selectedItemColor: AppColors.white,
          unselectedItemColor: AppColors.white30,
          type: BottomNavigationBarType.fixed,
          elevation: 0,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.bg3,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.white12, width: 0.5),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.white12, width: 0.5),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.white30, width: 0.5),
          ),
          hintStyle: const TextStyle(color: AppColors.white30, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
      );
}

// Text style helpers
TextStyle get titleLg => GoogleFonts.dmSans(
      fontSize: 28,
      fontWeight: FontWeight.w600,
      color: AppColors.white,
      letterSpacing: -0.5,
    );

TextStyle get titleMd => GoogleFonts.dmSans(
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: AppColors.white,
      letterSpacing: -0.3,
    );

TextStyle get titleSm => GoogleFonts.dmSans(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: AppColors.white,
    );

TextStyle get bodyText => GoogleFonts.dmSans(
      fontSize: 14,
      fontWeight: FontWeight.w400,
      color: AppColors.white60,
      height: 1.5,
    );

TextStyle get captionText => GoogleFonts.dmSans(
      fontSize: 12,
      fontWeight: FontWeight.w400,
      color: AppColors.white30,
    );

TextStyle monoLg({Color color = AppColors.white}) => GoogleFonts.dmMono(
      fontSize: 22,
      fontWeight: FontWeight.w600,
      color: color,
    );

TextStyle monoMd({Color color = AppColors.white}) => GoogleFonts.dmMono(
      fontSize: 16,
      fontWeight: FontWeight.w500,
      color: color,
    );
