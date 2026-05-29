import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/api/api_client.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';

class AttendanceScreen extends StatefulWidget {
  final String role;
  final int? studentId; // parent: pass child's student ID
  const AttendanceScreen({Key? key, this.role = 'student', this.studentId}) : super(key: key);

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> {
  // Teacher-side: local mark map (persisted until submit)
  final Map<int, bool?> _studentMarks = {};
  // Class context needed for mark request
  int? _classId;
  int? _sectionId;
  String _markDate = '';

  // Only actual teaching staff see the mark-attendance view
  bool get _isTeacher => widget.role == 'teacher';
  // Admin/principal see overview only (no marking)
  bool get _isAdminView => widget.role == 'admin' || widget.role == 'principal' ||
      widget.role == 'vice_principal' || widget.role == 'accountant' ||
      widget.role == 'receptionist' || widget.role == 'librarian' ||
      widget.role == 'general_staff';

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    // Admin/principal: use the dedicated overview endpoint (no class_id required)
    if (_isAdminView) {
      return VSFutureScreen<Map<String, dynamic>>(
        future: () => client.attendanceOverview(),
        skeletonRows: 5,
        builder: (res) {
          // Dio maps come back as _Map<dynamic,dynamic> — must use Map.from() not `as`
          final raw = res['data'] ?? res;
          final data = raw is Map
              ? Map<String, dynamic>.from(raw)
              : <String, dynamic>{};
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const VSSectionLabel(label: 'Attendance Overview'),
              _buildAdminOverview(data),
            ]),
          );
        },
      );
    }

    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.attendance(studentId: widget.studentId),
      skeletonRows: 5,
      builder: (res) {
        final data = (res['data'] ?? res) as Map<String, dynamic>;
        // Extract class context for teacher mark requests
        if (_isTeacher) {
          _classId   = (data['class_id']   as num?)?.toInt();
          _sectionId = (data['section_id'] as num?)?.toInt();
          _markDate  = (data['date'] ?? '').toString();
          if (_markDate.isEmpty) {
            _markDate = DateTime.now().toIso8601String().substring(0, 10);
          }
        }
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
              backgroundColor: VSColors.red.withValues(alpha: 0.15),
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
                    bg = VSColors.green.withValues(alpha: 0.15);
                    fg = VSColors.green;
                  } else if (status == 'absent' || status == 'a') {
                    bg = VSColors.red.withValues(alpha: 0.15);
                    fg = VSColors.red;
                  } else if (status == 'holiday' || status == 'h') {
                    bg = VSColors.blue.withValues(alpha: 0.15);
                    fg = VSColors.blue;
                  } else {
                    bg = VSColors.muted.withValues(alpha: 0.1);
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
  Widget _buildTeacherView(BuildContext context, Map<String, dynamic> data, ApiClient client) {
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
                    color: VSColors.teal.withValues(alpha: 0.1),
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

  Future<void> _submitAttendance(BuildContext context, List students, ApiClient client) async {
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
      await client.markAttendance({
        if (_classId   != null) 'class_id':   _classId,
        if (_sectionId != null) 'section_id': _sectionId,
        if (_markDate.isNotEmpty) 'date':      _markDate,
        'attendance': records,
      });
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

  // ── Admin / overview ─────────────────────────────────────────────────────
  // Data shape from GET /api/v1/attendance/overview:
  // { date, total, present, absent, late, percentage, by_class[], recent_records[] }
  Widget _buildAdminOverview(Map<String, dynamic> data) {
    final totalStudents = data['total']   ?? data['total_students'] ?? 0;
    final presentToday  = data['present'] ?? data['present_today']  ?? 0;
    final absentToday   = data['absent']  ?? data['absent_today']   ?? 0;
    final lateToday     = data['late']    ?? 0;
    final rawPct        = data['percentage'] ?? data['attendance_percentage'] ?? 0;
    final pct           = (rawPct is num) ? rawPct.toInt() : int.tryParse(rawPct.toString()) ?? 0;
    final dateStr       = (data['date'] ?? '').toString();

    final byClass    = (data['by_class']       ?? []) as List;
    final recentList = (data['recent_records'] ?? data['recent'] ?? data['records'] ?? []) as List;

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── Summary card ──────────────────────────────────────────
      VSCard(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Text('Today\'s Overview', style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.sub,
            )),
            const Spacer(),
            if (dateStr.isNotEmpty)
              Text(dateStr, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('$pct%', style: GoogleFonts.outfit(
                fontSize: 36, fontWeight: FontWeight.w900, color: _pctColor(pct),
              )),
              Text('Attendance rate', style: GoogleFonts.outfit(
                fontSize: 11, color: VSColors.muted,
              )),
            ])),
            _CircleStat('Total',   totalStudents is int ? totalStudents : int.tryParse(totalStudents.toString()) ?? 0, VSColors.teal),
            const SizedBox(width: 12),
            _CircleStat('Present', presentToday  is int ? presentToday  : int.tryParse(presentToday.toString())  ?? 0, VSColors.green),
            const SizedBox(width: 12),
            _CircleStat('Absent',  absentToday   is int ? absentToday   : int.tryParse(absentToday.toString())   ?? 0, VSColors.red),
            if ((lateToday is int ? lateToday : int.tryParse(lateToday.toString()) ?? 0) > 0) ...[
              const SizedBox(width: 12),
              _CircleStat('Late', lateToday is int ? lateToday : int.tryParse(lateToday.toString()) ?? 0, VSColors.orange),
            ],
          ]),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: totalStudents == 0 ? 0 :
                  (presentToday is num ? presentToday.toDouble() : double.tryParse(presentToday.toString()) ?? 0) /
                  (totalStudents is num ? totalStudents.toDouble() : double.tryParse(totalStudents.toString()) ?? 1),
              backgroundColor: VSColors.red.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation(_pctColor(pct)),
              minHeight: 7,
            ),
          ),
        ]),
      ),

      // ── Per-class breakdown ───────────────────────────────────
      if (byClass.isNotEmpty) ...[
        const SizedBox(height: 20),
        const VSSectionLabel(label: 'By Class'),
        ...byClass.map((c) {
          final clsName  = (c['class_name'] ?? 'Class').toString();
          final clsTotal = (c['total'] is int ? c['total'] : int.tryParse(c['total'].toString()) ?? 0) as int;
          final clsPres  = (c['present'] is int ? c['present'] : int.tryParse(c['present'].toString()) ?? 0) as int;
          final clsPct   = clsTotal > 0 ? (clsPres / clsTotal * 100).round() : 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: VSCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Expanded(child: Text(clsName, style: GoogleFonts.outfit(
                  fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                ))),
                Text('$clsPres/$clsTotal', style: GoogleFonts.outfit(
                  fontSize: 12, color: VSColors.sub,
                )),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: _pctColor(clsPct).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text('$clsPct%', style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w700, color: _pctColor(clsPct),
                  )),
                ),
              ]),
            ),
          );
        }),
      ],

      // ── Recent records ────────────────────────────────────────
      if (recentList.isNotEmpty) ...[
        const SizedBox(height: 20),
        const VSSectionLabel(label: 'Recent Records'),
        ...recentList.take(30).map((r) {
          final name    = (r['name'] ?? r['student_name'] ?? 'Student').toString();
          final status  = (r['status'] ?? '').toString().toLowerCase();
          final cls     = (r['class_name'] ?? r['class'] ?? '').toString();
          final roll    = (r['roll_number'] ?? r['roll_no'] ?? '').toString();
          final section = (r['section_name'] ?? '').toString();
          final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();
          final isPresent = status == 'present';
          final isAbsent  = status == 'absent';
          final isLate    = status == 'late';
          final statusColor = isPresent ? VSColors.green : isAbsent ? VSColors.red : isLate ? VSColors.orange : VSColors.muted;
          final statusLabel = isPresent ? 'P' : isAbsent ? 'A' : isLate ? 'L' : '?';

          return Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: VSCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                Container(
                  width: 34, height: 34,
                  decoration: BoxDecoration(
                    color: VSColors.teal.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  alignment: Alignment.center,
                  child: Text(initials, style: GoogleFonts.outfit(
                    fontSize: 12, fontWeight: FontWeight.w800, color: VSColors.teal,
                  )),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                  )),
                  Text(
                    [
                      if (cls.isNotEmpty) cls,
                      if (section.isNotEmpty) section,
                      if (roll.isNotEmpty) 'Roll $roll',
                    ].join(' · '),
                    style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                  ),
                ])),
                Container(
                  width: 28, height: 28,
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  alignment: Alignment.center,
                  child: Text(statusLabel, style: GoogleFonts.outfit(
                    fontSize: 12, fontWeight: FontWeight.w900, color: statusColor,
                  )),
                ),
              ]),
            ),
          );
        }),
      ],

      if (totalStudents == 0 && recentList.isEmpty)
        const VSEmptyState(
          icon: Icons.checklist_outlined,
          title: 'No attendance data today',
          subtitle: 'Attendance will appear here once teachers mark it',
        ),
    ]);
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
        color: active ? color.withValues(alpha: 0.2) : VSColors.card,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: active ? color.withValues(alpha: 0.5) : VSColors.border),
      ),
      child: Icon(icon, size: 16, color: active ? color : VSColors.muted),
    ),
  );
}
