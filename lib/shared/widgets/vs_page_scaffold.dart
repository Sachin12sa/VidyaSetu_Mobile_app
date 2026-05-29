import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';

/// Standard scaffold for screens pushed as routes (not shown as HomeShell tabs).
///
/// Provides a consistent header — dark surface background, Outfit font title,
/// back-arrow that pops the route — matching the app's design language.
/// Content is placed inside a [SingleChildScrollView] by default so it never
/// overflows.
///
/// Usage:
///   VSScope.pushPage(context, 'Attendance', AttendanceScreen(role: 'student'));
///   // or manually:
///   VSPageScaffold(title: 'Library', child: LibraryScreen())
class VSPageScaffold extends StatelessWidget {
  const VSPageScaffold({
    Key? key,
    required this.title,
    required this.child,
    /// Set to false when the child manages its own scroll (e.g. ChatListScreen).
    this.scrollable = true,
    /// Optional trailing widgets placed in the header row (right side).
    this.trailing = const [],
  }) : super(key: key);

  final String title;
  final Widget child;
  final bool scrollable;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: VSColors.bg,
      body: Column(
        children: [
          // ── Header (same surface + font style as AppHeader) ──────────
          Container(
            color: VSColors.surface,
            padding: EdgeInsets.only(
              top: topPad + 10,
              left: 12,
              right: 16,
              bottom: 10,
            ),
            child: Row(
              children: [
                // Back button
                GestureDetector(
                  onTap: () => Navigator.of(context).maybePop(),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: VSColors.tealBg,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(color: VSColors.border),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 16,
                      color: VSColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Title
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: VSColors.text,
                    ),
                  ),
                ),
                ...trailing,
              ],
            ),
          ),
          // ── Content ──────────────────────────────────────────────────
          Expanded(
            child: scrollable
                ? SingleChildScrollView(child: child)
                : child,
          ),
        ],
      ),
    );
  }
}
