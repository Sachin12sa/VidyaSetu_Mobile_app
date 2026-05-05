import 'package:flutter/material.dart';

/// VidyaSetu Design Tokens
/// Source: vs-screens.jsx const VS = { ... }
class VSColors {
  VSColors._();

  // ── Backgrounds ──────────────────────────────────────────────
  static const Color bg      = Color(0xFF07111C); // Main background
  static const Color surface = Color(0xFF0C1B2E); // Surface / tab bar
  static const Color card    = Color(0xFF0F2340); // Card background

  // ── Border ───────────────────────────────────────────────────
  static const Color border  = Color(0x2100C8A8); // rgba(0,200,168,0.13)

  // ── Brand Teal ───────────────────────────────────────────────
  static const Color teal    = Color(0xFF00C8A8);
  static const Color tealBg  = Color(0x1C00C8A8); // 11%
  static const Color tealGlow= Color(0x0F00C8A8); // 6%

  // ── Semantic colours ─────────────────────────────────────────
  static const Color green   = Color(0xFF34D399);
  static const Color greenBg = Color(0x1F34D399); // 12%
  static const Color blue    = Color(0xFF60A5FA);
  static const Color blueBg  = Color(0x1F60A5FA);
  static const Color orange  = Color(0xFFFB923C);
  static const Color orangeBg= Color(0x1FFB923C);
  static const Color red     = Color(0xFFF87171);
  static const Color redBg   = Color(0x1FF87171);
  static const Color yellow  = Color(0xFFFCD34D);

  // ── Employee accent colours ──────────────────────────────────
  static const Color amber   = Color(0xFFF59E0B); // Librarian
  static const Color purple  = Color(0xFFA855F7); // Super Admin
  static const Color violet  = Color(0xFFC084FC); // Receptionist

  // ── Text ─────────────────────────────────────────────────────
  static const Color text    = Color(0xFFDCF0EC); // Primary text
  static const Color sub     = Color(0xFF7AAEC0); // Secondary text
  static const Color muted   = Color(0xFF3D6680); // Muted / disabled

  // ── Helpers ──────────────────────────────────────────────────
  static Color withAlpha(Color c, double opacity) =>
      c.withOpacity(opacity);
}

/// Role → accent colour mapping
Color roleAccent(String designation) {
  switch (designation) {
    case 'principal':
    case 'vice_principal':
      return VSColors.red;
    case 'teacher':
      return VSColors.blue;
    case 'librarian':
      return VSColors.amber;
    case 'accountant':
      return VSColors.green;
    case 'receptionist':
      return VSColors.violet;
    case 'cooking_staff':
    case 'other_staff':
      return VSColors.sub;
    default:
      return VSColors.teal;
  }
}

/// Role label for designation
String designationLabel(String designation) {
  switch (designation) {
    case 'principal':      return 'Principal';
    case 'vice_principal': return 'Vice Principal';
    case 'teacher':        return 'Teacher';
    case 'librarian':      return 'Librarian';
    case 'accountant':     return 'Accountant';
    case 'receptionist':   return 'Receptionist';
    case 'cooking_staff':  return 'Cooking Staff';
    case 'other_staff':    return 'Staff';
    default:               return 'Employee';
  }
}
