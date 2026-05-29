import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_quick_action.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../notices/notice_detail_screen.dart';

class PrincipalDashboard extends StatelessWidget {
  const PrincipalDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  Color get accentColor => user.accentColor;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 5,
      builder: (res) {
        final d     = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats = (d['stats'] ?? {}) as Map<String, dynamic>;
        final staff   = (d['staff_today'] ?? d['staff_on_duty'] ?? d['recent_staff'] ?? []) as List;
        final notices = (d['recent_notices'] ?? []) as List;

        final totalStudents   = stats['total_students']        ?? 0;
        final totalEmployees  = stats['total_teachers']        ?? stats['total_employees'] ?? 0;
        final todayAttendance = stats['today_attendance_pct']  ?? stats['attendance_today'] ?? 0;
        final monthlyCol      = stats['monthly_collection']    ?? 0;
        final session         = stats['academic_session']      ?? d['academic_session'] ?? '';

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: accentColor,
              customBackground: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF150A00), Color(0xFF2A1000)],
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Good ${_timeGreeting()} 👋', style: GoogleFonts.outfit(
                    fontSize: 13, color: accentColor.withValues(alpha: 0.53),
                  )),
                  Text(user.name, style: GoogleFonts.outfit(
                    fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                  )),
                  const SizedBox(height: 8),
                  Row(children: [
                    VSPill(label: '🏫 ${user.designationLabel ?? 'Principal'}', color: accentColor),
                    const SizedBox(width: 6),
                    if (session.toString().isNotEmpty)
                      VSPill(label: session.toString(), color: VSColors.teal),
                  ]),
                ])),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Text('VIEW ONLY', style: GoogleFonts.outfit(
                    fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.muted,
                  )),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: 'School Overview'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.2,
              children: [
                _PrincipalStat(label: 'Students',         value: totalStudents.toString(),   icon: '👤', color: VSColors.teal),
                _PrincipalStat(label: 'Employees',        value: totalEmployees.toString(),  icon: '👥', color: VSColors.blue),
                _PrincipalStat(label: "Today's Attend.",  value: '$todayAttendance%',        icon: '✓',  color: VSColors.green),
                _PrincipalStat(label: 'Fee Collection',   value: 'Rs. $monthlyCol',          icon: '💰', color: accentColor),
              ],
            ),
            const SizedBox(height: 20),

            // ── Quick View ────────────────────────────────────────────
            const VSSectionLabel(label: 'Quick View'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: const [
                VSQuickAction(icon: Icons.checklist_outlined,               label: 'Attendance', color: VSColors.teal),
                VSQuickAction(icon: Icons.account_balance_wallet_outlined,  label: 'Fee Status', color: VSColors.orange),
                VSQuickAction(icon: Icons.calendar_month_outlined,          label: 'Timetable',  color: VSColors.blue),
                VSQuickAction(icon: Icons.chat_bubble_outline,              label: 'Notices',    color: VSColors.green),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Staff on duty ─────────────────────────────────────────
            const VSSectionLabel(label: 'Staff on Duty Today'),
            if (staff.isEmpty)
              const VSEmptyState(
                icon: Icons.people_outline,
                title: 'No staff data',
                subtitle: 'Staff attendance will appear here',
              )
            else
              ...staff.map((s) {
                final name    = (s['name'] ?? s['staff_name'] ?? 'Staff').toString();
                final role    = (s['role'] ?? s['designation'] ?? '').toString();
                final dept    = (s['department'] ?? s['dept'] ?? '').toString();
                final present = (s['status'] ?? s['present'] ?? 'present').toString().toLowerCase() == 'present' ||
                                (s['is_present'] ?? s['present'] ?? false) == true;
                final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: present ? VSColors.greenBg : VSColors.redBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        alignment: Alignment.center,
                        child: Text(initials, style: GoogleFonts.outfit(
                          fontSize: 12, fontWeight: FontWeight.w800,
                          color: present ? VSColors.green : VSColors.red,
                        )),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        )),
                        Text(
                          [if (role.isNotEmpty) role, if (dept.isNotEmpty) dept].join(' · '),
                          style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                        ),
                      ])),
                      VSPill(
                        label: present ? '● Present' : '○ Absent',
                        color: present ? VSColors.green : VSColors.red,
                      ),
                    ]),
                  ),
                );
              }),
            const SizedBox(height: 20),

            // ── Recent Notices ────────────────────────────────────────
            const VSSectionLabel(label: 'Recent Notices'),
            if (notices.isEmpty)
              const VSEmptyState(
                icon: Icons.campaign_outlined,
                title: 'No notices',
                subtitle: 'School notices will appear here',
              )
            else
              ...notices.take(3).map((n) {
                final title  = (n['title'] ?? '').toString();
                final date   = (n['date'] ?? n['created_at'] ?? '').toString();
                final urgent = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                final id     = n['id'];
                return GestureDetector(
                  onTap: id != null ? () => VSScope.push(
                    context, NoticeDetailScreen(noticeId: id as int, title: title),
                  ) : null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: VSCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: urgent ? VSColors.orangeBg : VSColors.tealBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(child: Text(urgent ? '⚠️' : '📢',
                            style: const TextStyle(fontSize: 14))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title, style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                          )),
                          if (date.isNotEmpty)
                            Text(date, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                        ])),
                        if (urgent) VSPill(label: 'Urgent', color: VSColors.red),
                        const Icon(Icons.chevron_right, color: VSColors.muted, size: 16),
                      ]),
                    ),
                  ),
                );
              }),
          ]),
        );
      },
    );
  }

  String _timeGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}

class _PrincipalStat extends StatelessWidget {
  const _PrincipalStat({required this.label, required this.value, required this.icon, required this.color});
  final String label, value, icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: VSColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: VSColors.border),
    ),
    child: Row(children: [
      Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.09),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
      ),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: GoogleFonts.outfit(
          fontSize: 18, fontWeight: FontWeight.w800, color: color,
        )),
        Text(label, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
      ]),
    ]),
  );
}
