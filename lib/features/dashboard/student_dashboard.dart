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
import '../../shared/widgets/vs_stat_box.dart';
import '../notices/notice_detail_screen.dart';

class StudentDashboard extends StatelessWidget {
  const StudentDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning 👋';
    if (h < 17) return 'Good afternoon 👋';
    return 'Good evening 👋';
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 6,
      builder: (res) {
        final d      = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats  = (d['stats'] ?? {}) as Map<String, dynamic>;
        final attPct = stats['attendance_percentage'] ?? 0;
        final presentDays = stats['present_days'] ?? 0;
        final totalDays   = stats['total_days'] ?? 0;
        final pendingFee  = stats['pending_fee_total'] ?? 0;
        final notices = (d['recent_notices'] ?? []) as List;
        final events  = (d['upcoming_events']  ?? []) as List;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome GlowCard ─────────────────────────────────────
            VSGlowCard(
              color: VSColors.teal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_greeting, style: GoogleFonts.outfit(
                        fontSize: 13, color: VSColors.sub,
                      )),
                      const SizedBox(height: 2),
                      Text(user.name, style: GoogleFonts.outfit(
                        fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                      )),
                      const SizedBox(height: 8),
                      Row(children: [
                        if (stats['class_name'] != null)
                          VSPill(label: stats['class_name'].toString()),
                        if (stats['roll_number'] != null) ...[
                          const SizedBox(width: 6),
                          VSPill(label: 'Roll No. ${stats['roll_number']}', color: VSColors.blue),
                        ],
                      ]),
                    ]),
                  ),
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A3A5C), Color(0xFF2A6A9C)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(user.initials, style: GoogleFonts.outfit(
                      fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.teal,
                    )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: "Today's Overview"),
            Row(children: [
              VSStatBox(
                label: 'Attendance',
                value: '$attPct%',
                color: attPct >= 80 ? VSColors.green : (attPct >= 60 ? VSColors.orange : VSColors.red),
                sub: '$presentDays/$totalDays days',
              ),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Pending Fees',
                value: pendingFee == 0 ? 'Rs. 0' : 'Rs. $pendingFee',
                color: pendingFee == 0 ? VSColors.teal : VSColors.orange,
                sub: pendingFee == 0 ? 'All paid' : 'Overdue',
              ),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Homework',
                value: '${(d['pending_homework_count'] ?? stats['pending_homework'] ?? 0)}',
                color: VSColors.orange,
                sub: 'Pending',
              ),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: const [
                VSQuickAction(icon: Icons.checklist_outlined,            label: 'Attendance',  color: VSColors.teal),
                VSQuickAction(icon: Icons.account_balance_wallet_outlined,label: 'Fees',        color: VSColors.green),
                VSQuickAction(icon: Icons.calendar_month_outlined,        label: 'Timetable',   color: VSColors.blue),
                VSQuickAction(icon: Icons.description_outlined,           label: 'Homework',    color: VSColors.orange),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Upcoming Events ───────────────────────────────────────
            if (events.isNotEmpty) ...[
              const VSSectionLabel(label: 'Upcoming Events'),
              ...events.take(3).map((ev) {
                final title = ev['title'] ?? ev['name'] ?? '';
                final date  = ev['date'] ?? ev['event_date'] ?? '';
                final type  = ev['type'] ?? 'event';
                final isHoliday = type.toString().toLowerCase() == 'holiday';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    child: Row(children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: isHoliday ? VSColors.orangeBg : VSColors.tealBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(child: Text(isHoliday ? '🏖' : '📢',
                          style: const TextStyle(fontSize: 16))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title.toString(), style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        )),
                        Text(date.toString(), style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.sub,
                        )),
                      ])),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],

            // ── Recent Notices ────────────────────────────────────────
            const VSSectionLabel(label: 'Recent Notices', action: 'See all'),
            if (notices.isEmpty)
              const VSEmptyState(
                icon: Icons.notifications_none_outlined,
                title: 'No notices yet',
                subtitle: 'Notices from your school will appear here',
              )
            else
              ...notices.take(4).map((n) {
                final title    = n['title'] ?? '';
                final body     = n['body'] ?? n['content'] ?? n['description'] ?? '';
                final date     = n['date'] ?? n['created_at'] ?? '';
                final category = n['category'] ?? n['type'] ?? 'General';
                final urgent   = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                final id       = n['id'];
                return GestureDetector(
                  onTap: id != null ? () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => NoticeDetailScreen(noticeId: id as int, title: title.toString()),
                    ));
                  } : null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: VSCard(
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: urgent ? VSColors.orangeBg : VSColors.tealBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(child: Text(urgent ? '⚠️' : '📢',
                            style: const TextStyle(fontSize: 16))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title.toString(), style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                          )),
                          Text('$date · $category', style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.sub,
                          )),
                        ])),
                        if (urgent) const VSPill(label: 'Urgent', color: VSColors.red),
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
}
