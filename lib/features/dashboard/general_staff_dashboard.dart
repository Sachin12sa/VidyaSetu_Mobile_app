import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../../shared/widgets/vs_stat_box.dart';
import '../notices/notice_detail_screen.dart';

class GeneralStaffDashboard extends StatelessWidget {
  const GeneralStaffDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning 👋';
    if (h < 17) return 'Good afternoon 👋';
    return 'Good evening 👋';
  }

  @override
  Widget build(BuildContext context) {
    final accent = user.accentColor;
    final isCooking = user.designation == 'cooking_staff';
    final client = VSScope.of(context).client;

    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 4,
      builder: (res) {
        final d     = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats = (d['stats'] ?? {}) as Map<String, dynamic>;
        final tasks   = (d['tasks'] ?? d['my_tasks'] ?? []) as List;
        final notices = (d['recent_notices'] ?? []) as List;

        final myAttendance = stats['my_attendance']  ?? 'Present';
        final tasksTotal   = stats['tasks_today']    ?? tasks.length;
        final tasksDone    = stats['tasks_completed'] ?? 0;
        final salary       = stats['salary_this_month'] ?? d['salary'] ?? 0;
        final salaryStatus = (stats['salary_status'] ?? 'Pending').toString();
        final payableBy    = (stats['payable_by'] ?? '').toString();
        final session      = stats['academic_session'] ?? d['academic_session'] ?? '';

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: accent,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting, style: GoogleFonts.outfit(
                  fontSize: 13, color: accent.withValues(alpha: 0.53),
                )),
                Text(user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  VSPill(label: '${isCooking ? "🍽" : "👷"} ${user.designationLabel ?? "Staff"}', color: accent),
                  const SizedBox(width: 6),
                  if (session.toString().isNotEmpty)
                    VSPill(label: session.toString(), color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: 'Today'),
            Row(children: [
              VSStatBox(
                label: 'My Attendance',
                value: myAttendance.toString().toLowerCase() == 'present' ? '✓' : '✗',
                color: myAttendance.toString().toLowerCase() == 'present' ? VSColors.green : VSColors.red,
                sub: myAttendance.toString(),
              ),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Tasks Today',
                value: tasksTotal.toString(),
                color: accent,
                sub: '$tasksDone completed',
              ),
            ]),
            const SizedBox(height: 20),

            // ── Tasks (timeline) ─────────────────────────────────────
            const VSSectionLabel(label: 'My Tasks Today'),
            if (tasks.isEmpty)
              const VSEmptyState(
                icon: Icons.task_outlined,
                title: 'No tasks assigned today',
                subtitle: 'Tasks assigned by admin will appear here',
              ),
            ...(() {
              final taskList = tasks;
              return taskList.asMap().entries.map((entry) {
                final i         = entry.key;
                final task      = entry.value as Map;
                final title     = (task['title']       ?? task['description'] ?? 'Task').toString();
                final time      = (task['time']        ?? task['scheduled_at'] ?? '').toString();
                final completed = (task['is_completed'] ?? task['status'] == 'completed' ?? false) == true;
                final isDone    = completed;
                final isNext    = !isDone && i == 0;
                final accentColor = isDone ? VSColors.muted : isNext ? accent : VSColors.blue;
                final statusLabel = isDone ? 'Done' : isNext ? 'Now' : '';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 44,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        const SizedBox(height: 12),
                        Text(
                          time.isNotEmpty ? time : '—',
                          style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700,
                            color: isNext ? accent : VSColors.muted),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: isNext ? accent.withValues(alpha: 0.08) : VSColors.card,
                          border: Border(
                            left: BorderSide(color: accentColor, width: 3),
                            top: BorderSide(color: VSColors.border, width: 1),
                            right: BorderSide(color: VSColors.border, width: 1),
                            bottom: BorderSide(color: VSColors.border, width: 1),
                          ),
                          borderRadius: const BorderRadius.only(
                            topRight: Radius.circular(12),
                            bottomRight: Radius.circular(12),
                          ),
                        ),
                        child: Row(children: [
                          Expanded(child: Text(title, style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w600,
                            color: isDone ? VSColors.muted : VSColors.text,
                            decoration: isDone ? TextDecoration.lineThrough : null,
                          ))),
                          if (statusLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: accentColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: accentColor.withValues(alpha: 0.3)),
                              ),
                              child: Text(statusLabel, style: GoogleFonts.outfit(
                                fontSize: 10, fontWeight: FontWeight.w700, color: accentColor,
                              )),
                            ),
                        ]),
                      ),
                    ),
                  ]),
                );
              });
            })(),
            const SizedBox(height: 20),

            // ── Salary Info ───────────────────────────────────────────
            VSCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text("This Month's Salary", style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                  )),
                  const Spacer(),
                  VSPill(
                    label: salaryStatus,
                    color: salaryStatus.toLowerCase() == 'paid' ? VSColors.green : VSColors.orange,
                  ),
                ]),
                const SizedBox(height: 12),
                Text(
                  salary == 0 ? '—' : 'Rs. $salary',
                  style: GoogleFonts.outfit(fontSize: 28, fontWeight: FontWeight.w900, color: VSColors.text),
                ),
                if (payableBy.isNotEmpty)
                  Text(payableBy, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Notices ───────────────────────────────────────────────
            VSSectionLabel(label: 'Notices', action: 'See all',
                onAction: () => VSScope.switchTab(context, 'notices')),
            if (notices.isEmpty)
              VSCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Text('No recent notices', style: GoogleFonts.outfit(
                  fontSize: 13, color: VSColors.muted,
                )),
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
