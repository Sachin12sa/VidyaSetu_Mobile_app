import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';

class AttendanceScreen extends StatefulWidget {
  final String role;
  const AttendanceScreen({Key? key, this.role = 'student'}) : super(key: key);

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  // Teacher-side: local mark map (persisted until submit)
  final Map<int, bool?> _studentMarks = {};

  bool get _isTeacher => widget.role == 'teacher' || widget.role == 'admin';

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.attendance(),
      skeletonRows: 5,
      builder: (res) {
        final data = (res['data'] ?? res) as Map<String, dynamic>;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const VSSectionLabel(label: 'Attendance'),
            if (!_isTeacher) _buildStudentView(data),
            if (_isTeacher)  _buildTeacherView(context, data, client),
          ]),
        );
      },
    );
  }

  // ── Student view ────────────────────────────────────────────────────────
  Widget _buildStudentView(Map<String, dynamic> data) {
    final summary = (data['summary'] ?? data) as Map<String, dynamic>;
    final rawPct  = summary['attendance_percentage'] ?? summary['percentage'] ?? 0;
    final pct     = (rawPct is num) ? rawPct.toInt() : int.tryParse(rawPct.toString()) ?? 0;
    final present = summary['present_days']   ?? summary['present'] ?? 0;
    final absent  = summary['absent_days']    ?? summary['absent']  ?? 0;
    final total   = summary['total_days']     ?? summary['total']   ?? 0;
    final month   = summary['month']          ?? summary['period']  ?? 'This Month';

    // Calendar: array of day records [ {day: 1, status: 'present'|'absent'|null} ]
    final calDays = (data['calendar'] ?? data['days'] ?? []) as List;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      VSCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$pct%', style: GoogleFonts.outfit(
                fontSize: 38, fontWeight: FontWeight.w900, color: _pctColor(pct),
              )),
              Text('Attendance — $month', style: GoogleFonts.outfit(
                fontSize: 12, color: VSColors.sub,
              )),
            ])),
            _CircleStat('Present', present is int ? present : int.tryParse(present.toString()) ?? 0, VSColors.green),
            const SizedBox(width: 12),
            _CircleStat('Absent',  absent  is int ? absent  : int.tryParse(absent.toString())  ?? 0, VSColors.red),
          ]),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : (present is num ? present.toDouble() : double.tryParse(present.toString()) ?? 0) /
                  (total is num ? total.toDouble() : double.tryParse(total.toString()) ?? 1),
              backgroundColor: VSColors.red.withOpacity(0.15),
              valueColor: AlwaysStoppedAnimation(_pctColor(pct)),
              minHeight: 7,
            ),
          ),
        ]),
      ),
      const SizedBox(height: 20),
      const VSSectionLabel(label: 'Monthly Calendar'),
      VSCard(
        padding: const EdgeInsets.all(14),
        child: calDays.isEmpty
            ? Center(child: Text('No calendar data', style: GoogleFonts.outfit(
                fontSize: 12, color: VSColors.muted)))
            : Wrap(
                spacing: 5, runSpacing: 5,
                children: calDays.map((d) {
                  final day    = d['day'] ?? d['date'] ?? '?';
                  final status = (d['status'] ?? '').toString().toLowerCase();

                  Color bg, fg;
                  if (status == 'present' || status == 'p') {
                    bg = VSColors.green.withOpacity(0.15);
                    fg = VSColors.green;
                  } else if (status == 'absent' || status == 'a') {
                    bg = VSColors.red.withOpacity(0.15);
                    fg = VSColors.red;
                  } else if (status == 'holiday' || status == 'h') {
                    bg = VSColors.blue.withOpacity(0.15);
                    fg = VSColors.blue;
                  } else {
                    bg = VSColors.muted.withOpacity(0.1);
                    fg = VSColors.muted;
                  }

                  return Container(
                    width: 34, height: 34,
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8)),
                    alignment: Alignment.center,
                    child: Text(day.toString(), style: GoogleFonts.outfit(
                      fontSize: 11, fontWeight: FontWeight.w700, color: fg,
                    )),
                  );
                }).toList(),
              ),
      ),
      const SizedBox(height: 16),
      Row(children: [
        _LegendDot(VSColors.green, 'Present'),
        const SizedBox(width: 12),
        _LegendDot(VSColors.red, 'Absent'),
        const SizedBox(width: 12),
        _LegendDot(VSColors.blue, 'Holiday'),
        const SizedBox(width: 12),
        _LegendDot(VSColors.muted, 'Not recorded'),
      ]),
    ]);
  }

  // ── Teacher view ─────────────────────────────────────────────────────────
  Widget _buildTeacherView(BuildContext context, Map<String, dynamic> data, dynamic client) {
    final students = (data['students'] ?? data['class_students'] ?? []) as List;
    final className = (data['class_name'] ?? data['class'] ?? 'My Class').toString();
    final subject   = (data['subject']   ?? '').toString();

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Class info
      VSCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          const Icon(Icons.class_outlined, color: VSColors.teal, size: 18),
          const SizedBox(width: 10),
          Text(
            [className, if (subject.isNotEmpty) subject].join(' · '),
            style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w600, color: VSColors.text),
          ),
          const Spacer(),
          const Icon(Icons.keyboard_arrow_down_rounded, color: VSColors.muted, size: 18),
        ]),
      ),
      const SizedBox(height: 16),
      const VSSectionLabel(label: 'Mark Attendance'),
      if (students.isEmpty)
        const VSEmptyState(
          icon: Icons.people_outline,
          title: 'No students',
          subtitle: 'Student list will appear here',
        )
      else
        ...students.asMap().entries.map((e) {
          final i  = e.key;
          final s  = e.value as Map;
          final name   = (s['name'] ?? s['student_name'] ?? 'Student').toString();
          final rollNo = (s['roll_number'] ?? s['roll_no'] ?? '').toString();
          final mark   = _studentMarks[i];
          final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: VSCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: VSColors.teal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(initials, style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w800, color: VSColors.teal,
                  )),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                  )),
                  if (rollNo.isNotEmpty)
                    Text('Roll No. $rollNo', style: GoogleFonts.outfit(
                      fontSize: 11, color: VSColors.sub,
                    )),
                ])),
                Row(children: [
                  _MarkBtn(Icons.check, VSColors.green, mark == true, () {
                    setState(() => _studentMarks[i] = true);
                  }),
                  const SizedBox(width: 6),
                  _MarkBtn(Icons.close, VSColors.red, mark == false, () {
                    setState(() => _studentMarks[i] = false);
                  }),
                ]),
              ]),
            ),
          );
        }),
      const SizedBox(height: 12),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: () => _submitAttendance(context, students, client),
          style: ElevatedButton.styleFrom(
            backgroundColor: VSColors.teal,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: Text('Submit Attendance', style: GoogleFonts.outfit(
            fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black,
          )),
        ),
      ),
    ]);
  }

  Future<void> _submitAttendance(BuildContext context, List students, dynamic client) async {
    final records = _studentMarks.entries.map((e) {
      final student = students[e.key] as Map;
      return {
        'student_id': student['id'] ?? student['student_id'],
        'status': e.value == true ? 'present' : 'absent',
      };
    }).toList();

    if (records.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please mark attendance for at least one student')),
      );
      return;
    }

    try {
      await client.markAttendance({'attendance': records});
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Attendance submitted!'),
            backgroundColor: VSColors.green,
          ),
        );
        setState(() => _studentMarks.clear());
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit: $e')),
        );
      }
    }
  }

  Color _pctColor(int pct) {
    if (pct >= 80) return VSColors.green;
    if (pct >= 60) return VSColors.orange;
    return VSColors.red;
  }
}

class _CircleStat extends StatelessWidget {
  const _CircleStat(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(children: [
    Text('$value', style: GoogleFonts.outfit(
      fontSize: 22, fontWeight: FontWeight.w900, color: color,
    )),
    Text(label, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
  ]);
}

class _LegendDot extends StatelessWidget {
  const _LegendDot(this.color, this.label);
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
    const SizedBox(width: 5),
    Text(label, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
  ]);
}

class _MarkBtn extends StatelessWidget {
  const _MarkBtn(this.icon, this.color, this.active, this.onTap);
  final IconData icon;
  final Color color;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 32, height: 32,
      decoration: BoxDecoration(
        color: active ? color.withOpacity(0.2) : VSColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? color.withOpacity(0.5) : VSColors.border),
      ),
      child: Icon(icon, size: 16, color: active ? color : VSColors.muted),
    ),
  );
}
