import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'vs_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get light {
    final base = ThemeData.light();
    return base.copyWith(
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFFF1F5F9),
      colorScheme: const ColorScheme.light(
        primary:    Color(0xFF0891B2), // teal
        secondary:  Color(0xFF3B82F6), // blue
        surface:    Color(0xFFFFFFFF),
        background: Color(0xFFF1F5F9),
        error:      Color(0xFFEF4444),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
        ),
      ),
      textTheme: GoogleFonts.outfitTextTheme(base.textTheme).apply(
        bodyColor:    Color(0xFF0F172A),
        displayColor: Color(0xFF0F172A),
      ),
      cardColor: const Color(0xFFFFFFFF),
      dividerColor: const Color(0xFFE2E8F0),
    );
  }

  static ThemeData get dark {
    final base = ThemeData.dark();
    return base.copyWith(
      useMaterial3: true,
      scaffoldBackgroundColor: VSColors.bg,
      colorScheme: const ColorScheme.dark(
        primary:   VSColors.teal,
        secondary: VSColors.blue,
        surface:   VSColors.surface,
        background: VSColors.bg,
        error:     VSColors.red,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
        ),
      ),
      textTheme: GoogleFonts.outfitTextTheme(base.textTheme).apply(
        bodyColor: VSColors.text,
        displayColor: VSColors.text,
      ),
      cardColor: VSColors.card,
      dividerColor: VSColors.border,
    );
  }
}
