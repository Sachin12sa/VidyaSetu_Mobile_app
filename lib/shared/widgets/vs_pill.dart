import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';

/// Pill / badge — 10px bold, letterSpacing 0.4, radius 999
class VSPill extends StatelessWidget {
  const VSPill({
    Key? key,
    required this.label,
    this.color = VSColors.teal,
    this.background,
  }) : super(key: key);

  final String label;
  final Color color;
  final Color? background;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: BoxDecoration(
        color: background ?? color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 0.4,
          height: 1.6,
        ),
      ),
    );
  }
}
