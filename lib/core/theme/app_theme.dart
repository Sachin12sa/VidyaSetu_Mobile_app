import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'vs_colors.dart';

class AppTheme {
  AppTheme._();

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
