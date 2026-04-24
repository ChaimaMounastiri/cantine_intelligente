// lib/theme/app_theme.dart

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  static const Color primaryGreen = Color(0xFF1D9E75);
  static const Color darkGreen = Color(0xFF085041);
  static const Color lightGreen = Color(0xFFE1F5EE);
  static const Color primaryRed = Color(0xFFE24B4A);
  static const Color lightRed = Color(0xFFFCEBEB);
  static const Color primaryBlue = Color(0xFF378ADD);
  static const Color lightBlue = Color(0xFFE6F1FB);
  static const Color primaryAmber = Color(0xFFBA7517);
  static const Color lightAmber = Color(0xFFFAEEDA);
  static const Color bgColor = Color(0xFFF5F7FA);

  static ThemeData get lightTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryGreen,
          primary: primaryGreen,
          secondary: primaryBlue,
          error: primaryRed,
          surface: Colors.white,
        ),
        textTheme: GoogleFonts.nunitoTextTheme(),
        scaffoldBackgroundColor: bgColor,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF1a1a1a),
          elevation: 0,
          centerTitle: true,
          surfaceTintColor: Colors.transparent,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: Colors.black.withOpacity(0.07), width: 0.5),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryGreen,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            elevation: 0,
          ),
        ),
      );

  static ThemeData get darkTheme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryGreen,
          brightness: Brightness.dark,
          primary: primaryGreen,
          secondary: primaryBlue,
          error: primaryRed,
          surface: const Color(0xFF1A2535),
        ),
        textTheme: GoogleFonts.nunitoTextTheme(ThemeData.dark().textTheme),
        scaffoldBackgroundColor: const Color(0xFF0F1923),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A2535),
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
        ),
      );
}
