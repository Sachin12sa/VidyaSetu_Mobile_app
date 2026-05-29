import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';

/// Sticky app header — Shikshara logo + school name + Nepali date + notif bell + avatar
class AppHeader extends StatelessWidget {
  const AppHeader({
    Key? key,
    required this.schoolName,
    required this.initials,
    this.notifCount = 0,
    this.nepaliDate = '१७ बैशाख २०८३',
    this.onNotif,
    this.onProfile,
  }) : super(key: key);

  final String schoolName;
  final String initials;
  final int notifCount;
  final String nepaliDate;
  final VoidCallback? onNotif;
  final VoidCallback? onProfile;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        top: MediaQuery.of(context).padding.top + 10,
        left: 16, right: 16, bottom: 10,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [VSColors.surface, VSColors.surface.withValues(alpha: 0)],
        ),
      ),
      child: Row(
        children: [
          // Shikshara Logo
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0E5C4A), VSColors.teal],
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text('S', style: GoogleFonts.outfit(
              fontSize: 16, fontWeight: FontWeight.w900, color: Colors.white,
            )),
          ),
          const SizedBox(width: 10),
          // School name + date
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(schoolName, style: GoogleFonts.outfit(
                  fontSize: 14, fontWeight: FontWeight.w700,
                  color: VSColors.text, height: 1.1,
                )),
                Text('$nepaliDate · Session 2083',
                  style: GoogleFonts.outfit(
                    fontSize: 10, color: VSColors.sub,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Notification bell
          GestureDetector(
            onTap: onNotif,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: VSColors.tealBg,
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: VSColors.border, width: 1),
                  ),
                  child: const Icon(
                    Icons.notifications_outlined,
                    color: VSColors.teal, size: 18,
                  ),
                ),
                if (notifCount > 0)
                  Positioned(
                    top: -3, right: -3,
                    child: Container(
                      width: 16, height: 16,
                      decoration: BoxDecoration(
                        color: VSColors.red,
                        shape: BoxShape.circle,
                        border: Border.all(color: VSColors.surface, width: 2),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$notifCount',
                        style: const TextStyle(
                          fontSize: 9, fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          // Avatar
          GestureDetector(
            onTap: onProfile,
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1A3A5C), Color(0xFF2A5A8C)],
                ),
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: VSColors.teal.withValues(alpha: 0.27), width: 1,
                ),
              ),
              alignment: Alignment.center,
              child: Text(initials.length > 2 ? initials.substring(0, 2) : initials,
                style: GoogleFonts.outfit(
                  fontSize: 12, fontWeight: FontWeight.w800,
                  color: VSColors.teal,
                )),
            ),
          ),
        ],
      ),
    );
  }
}
