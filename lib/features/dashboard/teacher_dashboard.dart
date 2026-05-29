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
import '../timetable/timetable_screen.dart';
import '../qr_scanner/qr_scanner_screen.dart';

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
        final absentToday      = stats['absent_today']      ?? stats['absent_count'] ?? 0;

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
                  VSPill(
                    label: (user.designationLabel != null &&
                            user.designationLabel!.isNotEmpty &&
                            user.designationLabel != 'Staff')
                        ? user.designationLabel!
                        : 'Teacher',
                    color: VSColors.blue,
                  ),
                  const SizedBox(width: 6),
                  VSPill(label: '$assignedSections Section(s)', color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: 'Today'),
            Row(children: [
              VSStatBox(
                label: 'Classes Today', value: classesToday.toString(),
                color: VSColors.blue,
                sub: timetable.isNotEmpty ? 'Next at ${(timetable.first['start_time'] ?? '')}' : 'Today',
              ),
              const SizedBox(width: 10),
              VSStatBox(label: 'Pending HW', value: pendingHw.toString(), color: VSColors.orange, sub: 'To review'),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Absent Today', value: absentToday.toString(),
                color: absentToday > 0 ? VSColors.red : VSColors.green,
                sub: 'Out of $totalStudents',
              ),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                VSQuickAction(
                  icon: Icons.checklist_outlined, label: 'Mark Attend.', color: VSColors.teal,
                  onTap: () => VSScope.switchTab(context, 'attendance'),
                ),
                VSQuickAction(
                  icon: Icons.description_outlined, label: 'Assign HW', color: VSColors.orange,
                  onTap: () => VSScope.switchTab(context, 'homework'),
                ),
                VSQuickAction(
                  icon: Icons.calendar_month_outlined, label: 'Timetable', color: VSColors.blue,
                  onTap: () => VSScope.pushPage(
                    context, 'Timetable', const TimetableScreen()),
                ),
                VSQuickAction(
                  icon: Icons.qr_code_scanner, label: 'QR Check-in', color: VSColors.red,
                  onTap: () => VSScope.pushPage(
                    context, 'QR Check-in', const QRScannerScreen()),
                ),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Today's Classes (timeline design) ────────────────────
            if (timetable.isNotEmpty) ...[
              const VSSectionLabel(label: "My Classes Today"),
              ...timetable.asMap().entries.map((entry) {
                final i = entry.key;
                final p = entry.value as Map;
                final subject  = (p['subject_name'] ?? p['subject'] ?? 'Class').toString();
                final cls      = (p['class_name']   ?? p['class']   ?? '').toString();
                final section  = (p['section_name'] ?? p['section'] ?? '').toString();
                final start    = (p['start_time']   ?? p['time']    ?? '').toString();
                final end      = (p['end_time']     ?? '').toString();
                final room     = (p['room']         ?? p['room_number'] ?? '').toString();
                final students = p['student_count'] ?? p['students'] ?? 0;
                final apiStatus = (p['status'] ?? '').toString();
                final classLabel = [cls, if (section.isNotEmpty) section].join('-');

                // Status logic
                final isLive = apiStatus == 'now' || apiStatus == 'live';
                final isDone = apiStatus == 'done';
                final isNext = !isLive && !isDone && i == 0;

                final accentColor = isDone ? VSColors.muted
                    : isLive ? VSColors.green
                    : VSColors.blue;

                return GestureDetector(
                  onTap: () => VSScope.pushPage(context, 'Timetable', const TimetableScreen()),
                  child: Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      // Class badge box
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: isLive ? VSColors.green.withValues(alpha: 0.12)
                              : isDone ? VSColors.muted.withValues(alpha: 0.1)
                              : VSColors.blueBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: accentColor.withValues(alpha: 0.27)),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          classLabel.isNotEmpty ? (classLabel.length > 5
                              ? classLabel.substring(0, 5) : classLabel) : '?',
                          style: GoogleFonts.outfit(
                            fontSize: 10, fontWeight: FontWeight.w800,
                            color: isDone ? VSColors.muted : accentColor,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                          '$subject — $classLabel',
                          style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w700,
                            color: isDone ? VSColors.muted : VSColors.text,
                          ),
                        ),
                        Text(
                          [
                            if (start.isNotEmpty) (end.isNotEmpty ? '$start–$end' : start),
                            if (room.isNotEmpty) room,
                            if (students != 0) '$students students',
                          ].join(' · '),
                          style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                        ),
                      ])),
                      // Status pill
                      if (isLive)
                        _StatusPill('Live', VSColors.green)
                      else if (isNext)
                        _StatusPill('Next', VSColors.blue)
                      else if (isDone)
                        _StatusPill('Done', VSColors.muted),
                    ]),
                  ),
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
                    VSScope.push(context, NoticeDetailScreen(noticeId: id as int, title: title.toString()));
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

class _StatusPill extends StatelessWidget {
  const _StatusPill(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(label, style: GoogleFonts.outfit(
      fontSize: 10, fontWeight: FontWeight.w700, color: color,
    )),
  );
}
