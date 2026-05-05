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
        final tasks = (d['tasks'] ?? d['my_tasks'] ?? []) as List;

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
                  fontSize: 13, color: accent.withOpacity(0.53),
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

            // ── Tasks ─────────────────────────────────────────────────
            const VSSectionLabel(label: 'My Tasks'),
            if (tasks.isEmpty)
              // Fallback to static placeholder tasks
              ..._defaultTasks(isCooking).asMap().entries.map((e) =>
                _buildTaskCard(e.key, e.value['title'].toString(), e.value['time'].toString(), accent))
            else
              ...tasks.asMap().entries.map((e) {
                final i    = e.key;
                final task = e.value as Map;
                final title     = (task['title']       ?? task['description'] ?? 'Task').toString();
                final time      = (task['time']        ?? task['scheduled_at'] ?? '').toString();
                final completed = (task['is_completed']?? task['status'] == 'completed' ?? false) == true;
                return _buildTaskCard(i, title, time, accent, completed: completed);
              }),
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
          ]),
        );
      },
    );
  }

  Widget _buildTaskCard(int i, String title, String time, Color accent, {bool completed = false}) {
    final isDone = i == 0 || completed;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: VSCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            width: 24, height: 24,
            decoration: BoxDecoration(
              color: isDone ? VSColors.greenBg : VSColors.card,
              shape: BoxShape.circle,
              border: Border.all(color: isDone ? VSColors.green : VSColors.border, width: 2),
            ),
            alignment: Alignment.center,
            child: isDone ? const Text('✓', style: TextStyle(fontSize: 12, color: VSColors.green)) : null,
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w600,
              color: isDone ? VSColors.muted : VSColors.text,
              decoration: isDone ? TextDecoration.lineThrough : null,
            )),
            if (time.isNotEmpty)
              Text(time, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
          ])),
        ]),
      ),
    );
  }

  static List<Map<String, String>> _defaultTasks(bool isCooking) {
    if (isCooking) {
      return [
        {'title': 'Prepare mid-day meal (Grade 1–5)', 'time': '7:00 AM'},
        {'title': "Submit today's menu to principal",  'time': '9:00 AM'},
        {'title': 'Prepare afternoon snacks',          'time': '2:00 PM'},
      ];
    }
    return [
      {'title': 'Clean classrooms Block A',     'time': '7:00 AM'},
      {'title': 'Arrange chairs — Assembly Hall','time': '9:00 AM'},
      {'title': 'Water school garden',           'time': '2:00 PM'},
    ];
  }
}
