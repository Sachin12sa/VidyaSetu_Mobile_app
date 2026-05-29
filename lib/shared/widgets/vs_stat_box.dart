import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';

/// Stats box — label + big value + optional sub-text
class VSStatBox extends StatelessWidget {
  const VSStatBox({
    Key? key,
    required this.label,
    required this.value,
    this.color = VSColors.teal,
    this.sub,
    this.icon,
  }) : super(key: key);

  final String label;
  final String value;
  final Color color;
  final String? sub;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: VSColors.border, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.outfit(
                      fontSize: 10, color: VSColors.sub,
                    ),
                  ),
                ),
                if (icon != null)
                  Icon(icon, size: 14, color: VSColors.sub),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.outfit(
                fontSize: 20, fontWeight: FontWeight.w800,
                color: color, height: 1,
              ),
            ),
            if (sub != null) ...[
              const SizedBox(height: 3),
              Text(
                sub!,
                style: GoogleFonts.outfit(
                  fontSize: 10, color: VSColors.muted,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
