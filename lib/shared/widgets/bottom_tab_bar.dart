import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/vs_colors.dart';

class VSTabItem {
  const VSTabItem({
    required this.id,
    required this.label,
    required this.icon,
  });
  final String id;
  final String label;
  final IconData icon;
}

/// Role → tab configuration
List<VSTabItem> tabsForRole(String role) {
  switch (role) {
    case 'student':
      return const [
        VSTabItem(id: 'home',       label: 'Home',     icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Attend.',  icon: Icons.checklist_outlined),
        VSTabItem(id: 'fees',       label: 'Fees',     icon: Icons.account_balance_wallet_outlined),
        VSTabItem(id: 'results',    label: 'Results',  icon: Icons.military_tech_outlined),
        VSTabItem(id: 'notices',    label: 'Notices',  icon: Icons.chat_bubble_outline),
      ];
    case 'parent':
      return const [
        VSTabItem(id: 'home',       label: 'Home',     icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Attend.',  icon: Icons.checklist_outlined),
        VSTabItem(id: 'fees',       label: 'Fees',     icon: Icons.account_balance_wallet_outlined),
        VSTabItem(id: 'notices',    label: 'Notices',  icon: Icons.chat_bubble_outline),
        VSTabItem(id: 'profile',    label: 'Profile',  icon: Icons.person_outline),
      ];
    case 'teacher':
      return const [
        VSTabItem(id: 'home',       label: 'Home',     icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Attend.',  icon: Icons.checklist_outlined),
        VSTabItem(id: 'timetable',  label: 'Timetable',icon: Icons.calendar_month_outlined),
        VSTabItem(id: 'homework',   label: 'Homework', icon: Icons.description_outlined),
        VSTabItem(id: 'profile',    label: 'Profile',  icon: Icons.person_outline),
      ];
    case 'admin':
      return const [
        VSTabItem(id: 'home',       label: 'Home',     icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Students', icon: Icons.people_outline),
        VSTabItem(id: 'fees',       label: 'Finance',  icon: Icons.receipt_long_outlined),
        VSTabItem(id: 'notices',    label: 'Reports',  icon: Icons.bar_chart_outlined),
        VSTabItem(id: 'profile',    label: 'Settings', icon: Icons.settings_outlined),
      ];
    case 'principal':
      return const [
        VSTabItem(id: 'home',       label: 'Overview', icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Attend.',  icon: Icons.checklist_outlined),
        VSTabItem(id: 'fees',       label: 'Fees',     icon: Icons.account_balance_wallet_outlined),
        VSTabItem(id: 'notices',    label: 'Notices',  icon: Icons.chat_bubble_outline),
        VSTabItem(id: 'profile',    label: 'Profile',  icon: Icons.person_outline),
      ];
    case 'librarian':
      return const [
        VSTabItem(id: 'home',       label: 'Home',    icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Issue',   icon: Icons.menu_book_outlined),
        VSTabItem(id: 'timetable',  label: 'Catalog', icon: Icons.search_outlined),
        VSTabItem(id: 'notices',    label: 'Overdue', icon: Icons.warning_amber_outlined),
        VSTabItem(id: 'profile',    label: 'Profile', icon: Icons.person_outline),
      ];
    case 'accountant':
      return const [
        VSTabItem(id: 'home',      label: 'Home',    icon: Icons.home_outlined),
        VSTabItem(id: 'fees',      label: 'Fees',    icon: Icons.account_balance_wallet_outlined),
        VSTabItem(id: 'notices',   label: 'Expenses',icon: Icons.receipt_outlined),
        VSTabItem(id: 'timetable', label: 'Payroll', icon: Icons.people_outline),
        VSTabItem(id: 'profile',   label: 'Reports', icon: Icons.bar_chart_outlined),
      ];
    case 'receptionist':
      return const [
        VSTabItem(id: 'home',       label: 'Front Desk', icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Visitors',   icon: Icons.person_add_outlined),
        VSTabItem(id: 'timetable',  label: 'Timetable',  icon: Icons.calendar_month_outlined),
        VSTabItem(id: 'notices',    label: 'Notices',    icon: Icons.chat_bubble_outline),
        VSTabItem(id: 'profile',    label: 'Profile',    icon: Icons.person_outline),
      ];
    case 'general_staff':
      return const [
        VSTabItem(id: 'home',      label: 'Home',    icon: Icons.home_outlined),
        VSTabItem(id: 'notices',   label: 'Notices', icon: Icons.chat_bubble_outline),
        VSTabItem(id: 'timetable', label: 'Schedule',icon: Icons.calendar_month_outlined),
        VSTabItem(id: 'profile',   label: 'Profile', icon: Icons.person_outline),
      ];
    case 'superadmin':
      return const [
        VSTabItem(id: 'home',       label: 'Platform',  icon: Icons.home_outlined),
        VSTabItem(id: 'attendance', label: 'Schools',   icon: Icons.school_outlined),
        VSTabItem(id: 'fees',       label: 'Revenue',   icon: Icons.account_balance_outlined),
        VSTabItem(id: 'notices',    label: 'Broadcast', icon: Icons.campaign_outlined),
        VSTabItem(id: 'profile',    label: 'System',    icon: Icons.settings_outlined),
      ];
    default:
      return tabsForRole('student');
  }
}

/// Bottom tab bar — 56px height + safeArea bottom
class VSBottomTabBar extends StatelessWidget {
  const VSBottomTabBar({
    Key? key,
    required this.tabs,
    required this.activeIndex,
    required this.onTap,
    this.accentColor = VSColors.teal,
  }) : super(key: key);

  final List<VSTabItem> tabs;
  final int activeIndex;
  final ValueChanged<int> onTap;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    return Container(
      decoration: BoxDecoration(
        color: VSColors.surface,
        border: Border(top: BorderSide(color: VSColors.border, width: 1)),
      ),
      padding: EdgeInsets.only(bottom: bottom, top: 6),
      child: Row(
        children: tabs.asMap().entries.map((e) {
          final i = e.key;
          final tab = e.value;
          final isActive = i == activeIndex;
          return Expanded(
            child: GestureDetector(
              onTap: () => onTap(i),
              behavior: HitTestBehavior.opaque,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34, height: 26,
                    decoration: BoxDecoration(
                      color: isActive
                          ? accentColor.withOpacity(0.11)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      tab.icon,
                      color: isActive ? accentColor : VSColors.muted,
                      size: 18,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tab.label,
                    style: GoogleFonts.outfit(
                      fontSize: 9.5,
                      fontWeight: isActive
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: isActive ? accentColor : VSColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
