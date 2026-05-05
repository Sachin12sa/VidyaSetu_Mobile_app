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

class TeacherDashboard extends StatelessWidget {
  const TeacherDashboard({Key? key, required this.user}) : super(key: key);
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
      skeletonRows: 5,
      builder: (res) {
        final d       = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats   = (d['stats'] ?? {}) as Map<String, dynamic>;
        final notices = (d['recent_notices'] ?? []) as List;
        final timetable = (d['today_timetable'] ?? d['timetable'] ?? []) as List;

        final totalStudents    = stats['total_students']    ?? 0;
        final assignedSections = stats['assigned_sections'] ?? stats['total_sections'] ?? 0;
        final classesToday     = stats['classes_today']     ?? timetable.length;
        final pendingHw        = stats['pending_homework']  ?? stats['pending_hw'] ?? 0;
        final absentToday      = stats['absent_today']      ?? 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: VSColors.blue,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting, style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub)),
                Text(user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  if (user.designation != null)
                    VSPill(label: user.designationLabel ?? 'Teacher', color: VSColors.blue),
                  const SizedBox(width: 6),
                  VSPill(label: '$assignedSections Section(s)', color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: 'Today'),
            Row(children: [
              VSStatBox(label: 'Classes', value: classesToday.toString(), color: VSColors.blue, sub: 'Today'),
              const SizedBox(width: 10),
              VSStatBox(label: 'Pending HW', value: pendingHw.toString(), color: VSColors.orange, sub: 'To review'),
              const SizedBox(width: 10),
              VSStatBox(label: 'Students', value: totalStudents.toString(), color: VSColors.teal, sub: 'My classes'),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: const [
                VSQuickAction(icon: Icons.checklist_outlined,    label: 'Mark Attend.', color: VSColors.teal),
                VSQuickAction(icon: Icons.description_outlined,  label: 'Assign HW',    color: VSColors.orange),
                VSQuickAction(icon: Icons.calendar_month_outlined,label: 'Timetable',   color: VSColors.blue),
                VSQuickAction(icon: Icons.qr_code_scanner,        label: 'QR Check-in', color: VSColors.red),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Today's Classes from API ──────────────────────────────
            if (timetable.isNotEmpty) ...[
              const VSSectionLabel(label: "Today's Classes"),
              ...timetable.map((p) {
                final subject = p['subject_name'] ?? p['subject'] ?? 'Class';
                final cls     = p['class_name']   ?? p['class']   ?? '';
                final section = p['section_name'] ?? p['section'] ?? '';
                final timeStr = p['start_time']   ?? p['time']    ?? '';
                final endStr  = p['end_time']      ?? '';
                final room    = p['room']          ?? p['room_number'] ?? '';
                final students= p['student_count'] ?? p['students'] ?? 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: VSColors.blueBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: VSColors.blue.withOpacity(0.27)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          cls.toString().isNotEmpty ? cls.toString().length > 4
                              ? cls.toString().substring(0, 4) : cls.toString() : '?',
                          style: GoogleFonts.outfit(
                            fontSize: 11, fontWeight: FontWeight.w800, color: VSColors.blue,
                          )),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('$subject — $cls${section.toString().isNotEmpty ? '-$section' : ''}',
                          style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                          )),
                        Text(
                          [if (timeStr.toString().isNotEmpty) timeStr, if (room.toString().isNotEmpty) room, if (students != 0) '$students students']
                              .join(' · '),
                          style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                        ),
                      ])),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],

            // ── Recent Notices ────────────────────────────────────────
            if (notices.isNotEmpty) ...[
              const VSSectionLabel(label: 'Recent Notices'),
              ...notices.take(3).map((n) {
                final title  = n['title']      ?? '';
                final date   = n['date']       ?? n['created_at'] ?? '';
                final urgent = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                final id     = n['id'];
                return GestureDetector(
                  onTap: id != null ? () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => NoticeDetailScreen(noticeId: id as int, title: title.toString()),
                    ));
                  } : null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: VSCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        Container(
                          width: 32, height: 32,
                          decoration: BoxDecoration(
                            color: urgent ? VSColors.orangeBg : VSColors.tealBg,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Center(child: Text(urgent ? '⚠️' : '📢',
                            style: const TextStyle(fontSize: 14))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(title.toString(), style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        ))),
                        Text(date.toString(), style: GoogleFonts.outfit(
                          fontSize: 10, color: VSColors.muted,
                        )),
                      ]),
                    ),
                  ),
                );
              }),
            ],
          ]),
        );
      },
    );
  }
}
