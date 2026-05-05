import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';

/// Section label — 12px UPPERCASE bold + optional "See all" action
class VSSectionLabel extends StatelessWidget {
  const VSSectionLabel({
    Key? key,
    required this.label,
    this.action,
    this.onAction,
  }) : super(key: key);

  final String label;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.outfit(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: VSColors.sub,
              letterSpacing: 0.8,
            ),
          ),
          const Spacer(),
          if (action != null)
            GestureDetector(
              onTap: onAction,
              child: Text(
                action!,
                style: GoogleFonts.outfit(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: VSColors.teal,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
