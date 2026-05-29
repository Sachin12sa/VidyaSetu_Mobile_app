import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/api/api_client.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

// ─────────────────────────────────────────────────────────────────────────────
// HomeworkDetailScreen
//
// Student view:  Details + inline submit-sheet (text description → POST)
// Teacher view:  Details tab + Submissions tab (list → grade sheet → PUT)
// Admin/Principal: Details + read-only submission count
// ─────────────────────────────────────────────────────────────────────────────

class HomeworkDetailScreen extends StatefulWidget {
  const HomeworkDetailScreen({
    Key? key,
    int? homeworkId,
    int? hwId,
    this.title,
    this.isAssignment = false,
  })  : homeworkId = homeworkId ?? hwId ?? 0,
        super(key: key);

  final int    homeworkId;
  final String? title;
  final bool   isAssignment;

  @override
  State<HomeworkDetailScreen> createState() => _HomeworkDetailScreenState();
}

class _HomeworkDetailScreenState extends State<HomeworkDetailScreen>
    with SingleTickerProviderStateMixin {

  TabController? _tab;
  int _subRefreshKey = 0;

  // Submission state tracked locally so the UI updates without re-fetching the detail
  bool   _submitted    = false;
  String _submitStatus = '';

  bool get _isTeacher {
    final u = VSScope.of(context).user;
    return u.userType == 2 &&
        (u.designation == null ||
         u.designation == 'teacher' ||
         u.designation == '');
  }

  bool get _isAdminLike {
    final u = VSScope.of(context).user;
    return u.userType == 1 ||
        (u.userType == 2 && (u.designation == 'principal' ||
            u.designation == 'vice_principal'));
  }

  bool get _isStudent => VSScope.of(context).user.userType == 3;

  bool get _showTabs => _isTeacher || _isAdminLike;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_tab == null && _showTabs) {
      _tab = TabController(length: 2, vsync: this);
    }
  }

  @override
  void dispose() {
    _tab?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    final typeLabel = widget.isAssignment ? 'Assignment' : 'Homework';

    return Scaffold(
      backgroundColor: VSColors.bg,
      appBar: AppBar(
        backgroundColor: VSColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: VSColors.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(widget.title ?? typeLabel, style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
        centerTitle: false,
        bottom: _showTabs && _tab != null
            ? TabBar(
                controller: _tab,
                labelColor: VSColors.teal,
                unselectedLabelColor: VSColors.muted,
                indicatorColor: VSColors.teal,
                labelStyle: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700),
                tabs: const [
                  Tab(text: 'Details'),
                  Tab(text: 'Submissions'),
                ],
              )
            : null,
      ),
      body: VSFutureScreen<Map<String, dynamic>>(
        future: () => client.homeworkDetail(widget.homeworkId),
        skeletonRows: 4,
        builder: (res) {
          final hw = (res['data'] ?? res) as Map<String, dynamic>;

          // Sync submitted state from API on first load
          if (!_submitted) {
            final s = hw['submitted'] ?? hw['is_submitted'] ?? false;
            final submitted = s == true || s == 1 || s == '1';
            if (submitted) {
              _submitted    = true;
              _submitStatus = (hw['submission_status'] ?? 'submitted').toString();
            }
          }

          if (_showTabs && _tab != null) {
            return TabBarView(
              controller: _tab,
              children: [
                _DetailsTab(
                  hw: hw,
                  isAssignment: widget.isAssignment,
                  isStudent: _isStudent,
                  isTeacher: _isTeacher,
                  submitted: _submitted,
                  submitStatus: _submitStatus,
                  onSubmit: () => _showSubmitSheet(context, client, hw),
                ),
                _SubmissionsTab(
                  hwId: widget.homeworkId,
                  isAssignment: widget.isAssignment,
                  refreshKey: _subRefreshKey,
                  onGraded: () => setState(() => _subRefreshKey++),
                ),
              ],
            );
          }

          return _DetailsTab(
            hw: hw,
            isAssignment: widget.isAssignment,
            isStudent: _isStudent,
            isTeacher: _isTeacher,
            submitted: _submitted,
            submitStatus: _submitStatus,
            onSubmit: () => _showSubmitSheet(context, client, hw),
          );
        },
      ),
    );
  }

  // ── Submit sheet ──────────────────────────────────────────────────────────
  void _showSubmitSheet(BuildContext context, ApiClient client, Map<String, dynamic> hw) {
    final typeLabel = widget.isAssignment ? 'Assignment' : 'Homework';
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _SubmitSheet(
        client:        client,
        hwId:          widget.homeworkId,
        hwTitle:       (hw['title'] ?? typeLabel).toString(),
        isAssignment:  widget.isAssignment,
        onSubmitted: (status) {
          if (mounted) {
            setState(() {
              _submitted    = true;
              _submitStatus = status;
            });
          }
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Details Tab
// ─────────────────────────────────────────────────────────────────────────────

class _DetailsTab extends StatelessWidget {
  const _DetailsTab({
    required this.hw,
    required this.isAssignment,
    required this.isStudent,
    required this.isTeacher,
    required this.submitted,
    required this.submitStatus,
    required this.onSubmit,
  });

  final Map<String, dynamic> hw;
  final bool   isAssignment;
  final bool   isStudent;
  final bool   isTeacher;
  final bool   submitted;
  final String submitStatus;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final title       = (hw['title']        ?? 'Task').toString();
    final subject     = (hw['subject']      ?? hw['subject_name'] ?? '').toString();
    final className   = (hw['class']        ?? hw['class_name']   ?? '').toString();
    final section     = (hw['section']      ?? hw['section_name'] ?? '').toString();
    final dueDate     = (hw['due_date']     ?? hw['deadline']     ?? '').toString();
    final description = (hw['description']  ?? hw['instructions'] ?? '').toString();
    final status      = (hw['status']       ?? 'pending').toString();
    final teacher     = (hw['teacher']      ?? hw['assigned_by']  ?? '').toString();
    final marks       = hw['marks']         ?? hw['total_marks'];
    final subCount    = hw['submitted_count'] ?? hw['submission_count'] ?? 0;
    final totalSt     = hw['total_students'] ?? 0;

    final isDue       = status == 'pending' || status == 'assigned' || status == 'active';
    final statusColor = isDue ? VSColors.orange : VSColors.green;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Subject badge + status
        Row(children: [
          if (subject.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: VSColors.blueBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VSColors.blue.withValues(alpha: 0.3)),
              ),
              child: Text(subject, style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.blue,
              )),
            ),
          const Spacer(),
          VSPill(label: status.toUpperCase(), color: statusColor),
        ]),
        const SizedBox(height: 12),

        Text(title, style: GoogleFonts.outfit(
          fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text, height: 1.3,
        )),
        const SizedBox(height: 12),

        // Meta chips
        Wrap(spacing: 16, runSpacing: 8, children: [
          if (className.isNotEmpty)
            _meta(Icons.class_outlined,
                [className, if (section.isNotEmpty) section].join(' · ')),
          if (dueDate.isNotEmpty)
            _meta(Icons.calendar_today_outlined, 'Due: $dueDate',
                color: VSColors.orange),
          if (teacher.isNotEmpty)
            _meta(Icons.person_outline, teacher),
          if (marks != null)
            _meta(Icons.grade_outlined, 'Marks: $marks', color: VSColors.blue),
          // Teacher/admin: submission count
          if ((isTeacher) && totalSt > 0)
            _meta(Icons.assignment_turned_in_outlined,
                '$subCount / $totalSt submitted', color: VSColors.teal),
          if ((isTeacher) && totalSt == 0 && subCount > 0)
            _meta(Icons.assignment_turned_in_outlined,
                '$subCount submitted', color: VSColors.teal),
        ]),
        const SizedBox(height: 16),

        Container(height: 1, color: VSColors.border),
        const SizedBox(height: 16),

        // Instructions
        const VSSectionLabel(label: 'Instructions'),
        const SizedBox(height: 8),
        if (description.isNotEmpty)
          Text(description, style: GoogleFonts.outfit(
            fontSize: 14, color: VSColors.sub, height: 1.7,
          ))
        else
          const VSEmptyState(
            icon: Icons.description_outlined,
            title: 'No instructions provided',
          ),

        const SizedBox(height: 28),

        // ── Student action area ────────────────────────────────────────
        if (isStudent) ...[
          if (submitted) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: VSColors.greenBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: VSColors.green.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: VSColors.green.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_circle_outline_rounded,
                      color: VSColors.green, size: 20),
                ),
                const SizedBox(width: 12),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('Submitted ✓', style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.green,
                  )),
                  if (submitStatus.isNotEmpty && submitStatus != 'submitted')
                    Text('Status: $submitStatus', style: GoogleFonts.outfit(
                      fontSize: 11, color: VSColors.sub,
                    )),
                ]),
              ]),
            ),
          ] else if (isDue) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: onSubmit,
                icon: const Icon(Icons.upload_outlined, size: 18),
                label: Text(
                  isAssignment ? 'Submit Assignment' : 'Submit Homework',
                  style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: VSColors.teal,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                ),
              ),
            ),
          ],
        ],

        const SizedBox(height: 32),
      ]),
    );
  }

  Widget _meta(IconData icon, String label, {Color color = VSColors.sub}) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(label, style: GoogleFonts.outfit(
          fontSize: 12, color: color, fontWeight: FontWeight.w500)),
      ]);
}

// ─────────────────────────────────────────────────────────────────────────────
// Submissions Tab  (teacher / admin)
// ─────────────────────────────────────────────────────────────────────────────

class _SubmissionsTab extends StatelessWidget {
  const _SubmissionsTab({
    required this.hwId,
    required this.isAssignment,
    required this.refreshKey,
    required this.onGraded,
  });

  final int  hwId;
  final bool isAssignment;
  final int  refreshKey;
  final VoidCallback onGraded;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey(refreshKey),
      future: () => client.homeworkSubmissions(hwId),
      skeletonRows: 5,
      builder: (res) {
        final raw  = res['data'];
        final list = (raw is List
            ? raw
            : (raw is Map ? (raw['submissions'] ?? raw['data'] ?? []) : [])) as List;

        if (list.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: VSEmptyState(
              icon: Icons.assignment_outlined,
              title: 'No submissions yet',
              subtitle: 'Student submissions will appear here',
            ),
          );
        }

        final graded   = list.where((s) => (s['marks_obtained'] ?? s['marks']) != null).length;
        final pending  = list.length - graded;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // Summary row
            Row(children: [
              _StatChip('${list.length}', 'Total',   VSColors.teal),
              const SizedBox(width: 8),
              _StatChip('$graded',        'Graded',  VSColors.green),
              const SizedBox(width: 8),
              _StatChip('$pending',       'Pending', VSColors.orange),
            ]),
            const SizedBox(height: 16),

            ...list.map((s) {
              final sub = Map<String, dynamic>.from(s as Map);
              return _SubmissionCard(
                sub:          sub,
                hwId:         hwId,
                isAssignment: isAssignment,
                onGraded:     onGraded,
              );
            }),
          ]),
        );
      },
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.value, this.label, this.color);
  final String value, label;
  final Color  color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color:  color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: 0.25)),
    ),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(value, style: GoogleFonts.outfit(
        fontSize: 15, fontWeight: FontWeight.w800, color: color,
      )),
      const SizedBox(width: 5),
      Text(label, style: GoogleFonts.outfit(
        fontSize: 11, color: color.withValues(alpha: 0.8),
      )),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Individual submission card
// ─────────────────────────────────────────────────────────────────────────────

class _SubmissionCard extends StatelessWidget {
  const _SubmissionCard({
    required this.sub,
    required this.hwId,
    required this.isAssignment,
    required this.onGraded,
  });

  final Map<String, dynamic> sub;
  final int  hwId;
  final bool isAssignment;
  final VoidCallback onGraded;

  @override
  Widget build(BuildContext context) {
    final studentName = (sub['student_name'] ?? sub['student']?['name'] ?? 'Student').toString();
    final className   = (sub['class_name']  ?? sub['student']?['class_name'] ?? '').toString();
    final rollNo      = (sub['roll_number'] ?? sub['student']?['roll_number'] ?? '').toString();
    final description = (sub['description'] ?? sub['notes'] ?? '').toString();
    final submittedAt = (sub['submitted_at'] ?? sub['created_at'] ?? '').toString();
    final subId       = sub['id'] as int? ?? 0;
    final marks       = sub['marks'];
    final feedback    = (sub['feedback'] ?? sub['remarks'] ?? '').toString();
    final isGraded    = marks != null;

    final initials = studentName.length >= 2
        ? studentName.substring(0, 2).toUpperCase()
        : studentName.toUpperCase();

    return VSCard(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header row
        Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: VSColors.teal.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(initials, style: GoogleFonts.outfit(
              fontSize: 14, fontWeight: FontWeight.w800, color: VSColors.teal,
            )),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(studentName, style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
            )),
            Text(
              [if (className.isNotEmpty) className,
               if (rollNo.isNotEmpty) 'Roll $rollNo'].join(' · '),
              style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
            ),
          ])),
          VSPill(
            label: isGraded ? '✓ Graded' : '⏱ Pending',
            color: isGraded ? VSColors.green : VSColors.orange,
          ),
        ]),

        // Submission text
        if (description.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: VSColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: VSColors.border),
            ),
            child: Text(description, style: GoogleFonts.outfit(
              fontSize: 12, color: VSColors.sub, height: 1.5,
            )),
          ),
        ],

        // Grade info (if already graded)
        if (isGraded) ...[
          const SizedBox(height: 10),
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: VSColors.blue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VSColors.blue.withValues(alpha: 0.2)),
              ),
              child: Text('Marks: $marks', style: GoogleFonts.outfit(
                fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.blue,
              )),
            ),
            if (feedback.isNotEmpty) ...[
              const SizedBox(width: 8),
              Expanded(child: Text(feedback, style: GoogleFonts.outfit(
                fontSize: 11, color: VSColors.muted,
              ), maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          ]),
        ],

        // Footer row: submitted time + grade button
        const SizedBox(height: 10),
        Row(children: [
          if (submittedAt.isNotEmpty)
            Text(submittedAt.length > 10 ? submittedAt.substring(0, 10) : submittedAt,
              style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
          const Spacer(),
          GestureDetector(
            onTap: () => _openGradeSheet(context, subId),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: VSColors.teal.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VSColors.teal.withValues(alpha: 0.25)),
              ),
              child: Text(
                isGraded ? 'Edit Grade' : 'Grade',
                style: GoogleFonts.outfit(
                  fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.teal,
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }

  void _openGradeSheet(BuildContext context, int subId) {
    final client = VSScope.of(context).client;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _GradeSheet(
        client:      client,
        hwId:        hwId,
        subId:       subId,
        studentName: (sub['student_name'] ?? sub['student']?['name'] ?? 'Student').toString(),
        initialMarks: sub['marks']?.toString() ?? '',
        initialFeedback: (sub['feedback'] ?? sub['remarks'] ?? '').toString(),
        onGraded:    onGraded,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Grade Sheet  (teacher enters marks + feedback → PUT)
// ─────────────────────────────────────────────────────────────────────────────

class _GradeSheet extends StatefulWidget {
  const _GradeSheet({
    required this.client,
    required this.hwId,
    required this.subId,
    required this.studentName,
    required this.initialMarks,
    required this.initialFeedback,
    required this.onGraded,
  });

  final ApiClient client;
  final int    hwId, subId;
  final String studentName, initialMarks, initialFeedback;
  final VoidCallback onGraded;

  @override
  State<_GradeSheet> createState() => _GradeSheetState();
}

class _GradeSheetState extends State<_GradeSheet> {
  late final TextEditingController _marksCtrl;
  late final TextEditingController _feedbackCtrl;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _marksCtrl    = TextEditingController(text: widget.initialMarks);
    _feedbackCtrl = TextEditingController(text: widget.initialFeedback);
  }

  @override
  void dispose() {
    _marksCtrl.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final marksText = _marksCtrl.text.trim();
    if (marksText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter marks to save grade.')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await widget.client.gradeSubmission(widget.hwId, widget.subId, {
        'marks':    double.tryParse(marksText) ?? 0,
        'feedback': _feedbackCtrl.text.trim(),
        'status':   'graded',
      });
      if (mounted) {
        Navigator.pop(context);
        widget.onGraded();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Grade saved ✓'),
          backgroundColor: VSColors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
        20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 28),
    child: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start, children: [

      // Header
      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Grade Submission', style: GoogleFonts.outfit(
            fontSize: 17, fontWeight: FontWeight.w800, color: VSColors.text,
          )),
          Text(widget.studentName, style: GoogleFonts.outfit(
            fontSize: 12, color: VSColors.sub,
          )),
        ])),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.close, color: VSColors.muted, size: 20),
        ),
      ]),
      const SizedBox(height: 20),

      // Marks input
      _sheetLabel('MARKS OBTAINED'),
      const SizedBox(height: 6),
      _input(_marksCtrl, 'e.g. 18', TextInputType.number),
      const SizedBox(height: 14),

      // Feedback input
      _sheetLabel('FEEDBACK (optional)'),
      const SizedBox(height: 6),
      Container(
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: VSColors.border),
        ),
        child: TextField(
          controller: _feedbackCtrl,
          maxLines: 3,
          style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
          decoration: InputDecoration(
            hintText: 'Good work! Try to be more detailed next time…',
            hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 12),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
      ),
      const SizedBox(height: 20),

      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _loading ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: VSColors.teal,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            elevation: 0,
          ),
          child: _loading
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
              : Text('Save Grade', style: GoogleFonts.outfit(
                  fontSize: 14, fontWeight: FontWeight.w700)),
        ),
      ),
    ]),
  );

  Widget _sheetLabel(String t) => Text(t, style: GoogleFonts.outfit(
    fontSize: 10, fontWeight: FontWeight.w700,
    color: VSColors.sub, letterSpacing: 0.8,
  ));

  Widget _input(TextEditingController ctrl, String hint, TextInputType type) =>
      Container(
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: VSColors.border),
        ),
        child: TextField(
          controller: ctrl,
          keyboardType: type,
          style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          ),
        ),
      );
}

// ─────────────────────────────────────────────────────────────────────────────
// Submit Sheet  (student submits description → POST)
// ─────────────────────────────────────────────────────────────────────────────

class _SubmitSheet extends StatefulWidget {
  const _SubmitSheet({
    required this.client,
    required this.hwId,
    required this.hwTitle,
    required this.isAssignment,
    required this.onSubmitted,
  });

  final ApiClient  client;
  final int        hwId;
  final String     hwTitle;
  final bool       isAssignment;
  final void Function(String status) onSubmitted;

  @override
  State<_SubmitSheet> createState() => _SubmitSheetState();
}

class _SubmitSheetState extends State<_SubmitSheet> {
  final _descCtrl = TextEditingController();
  bool _loading   = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final res = widget.isAssignment
          ? await widget.client.submitAssignment(widget.hwId,
              {'description': _descCtrl.text.trim()})
          : await widget.client.submitHomework(widget.hwId,
              {'description': _descCtrl.text.trim()});
      final status = (res['data']?['status'] ?? 'submitted').toString();
      if (mounted) {
        Navigator.pop(context);
        widget.onSubmitted(status);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.isAssignment
              ? 'Assignment submitted ✓'
              : 'Homework submitted ✓'),
          backgroundColor: VSColors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        final msg = e.toString().contains('422')
            ? 'Already submitted.'
            : 'Failed to submit. Try again.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
        20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 28),
    child: Column(mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start, children: [

      Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.isAssignment ? 'Submit Assignment' : 'Submit Homework',
            style: GoogleFonts.outfit(
              fontSize: 17, fontWeight: FontWeight.w800, color: VSColors.text)),
          Text(widget.hwTitle, style: GoogleFonts.outfit(
            fontSize: 12, color: VSColors.sub)),
        ])),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.close, color: VSColors.muted, size: 20),
        ),
      ]),
      const SizedBox(height: 16),

      Container(
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VSColors.border),
        ),
        child: TextField(
          controller: _descCtrl,
          maxLines: 6,
          style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
          decoration: InputDecoration(
            hintText: 'Write your answer or notes here…',
            hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
            border: InputBorder.none,
            contentPadding: const EdgeInsets.all(14),
          ),
        ),
      ),
      const SizedBox(height: 16),

      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _loading ? null : _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: VSColors.teal,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 14),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _loading
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
              : Text(
                  widget.isAssignment ? 'Submit Assignment' : 'Submit Homework',
                  style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.w700)),
        ),
      ),
    ]),
  );
}
