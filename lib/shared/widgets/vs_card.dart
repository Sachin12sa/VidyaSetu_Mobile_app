import 'package:flutter/material.dart';
import '../../core/theme/vs_colors.dart';

/// Standard card — bg:#0F2340, border: rgba(0,200,168,0.13), r=16
class VSCard extends StatelessWidget {
  const VSCard({
    Key? key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    this.style,
  }) : super(key: key);

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BoxDecoration? style;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: style ??
          BoxDecoration(
            color: VSColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: VSColors.border, width: 1),
          ),
      child: child,
    );
  }
}

/// Glow card — gradient tinted with a colour
class VSGlowCard extends StatelessWidget {
  const VSGlowCard({
    Key? key,
    required this.child,
    this.color = VSColors.teal,
    this.customBackground,
    this.padding = const EdgeInsets.all(16),
  }) : super(key: key);

  final Widget child;
  final Color color;
  final Gradient? customBackground;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        gradient: customBackground ??
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [VSColors.card, color.withValues(alpha: 0.03)],
            ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.13), width: 1),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.04),
            blurRadius: 24,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }
}
