import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/api/api_client.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';
import 'homework_detail_screen.dart';

class HomeworkScreen extends StatefulWidget {
  final String role;
  const HomeworkScreen({Key? key, this.role = 'student'}) : super(key: key);

  @override
  State<HomeworkScreen> createState() => _HomeworkScreenState();
}

class _HomeworkScreenState extends State<HomeworkScreen> {
  int _refreshKey = 0;
  /// 0 = Homework, 1 = Assignments
  int _activeType = 0;

  bool get _isTeacher =>
      widget.role == 'teacher';
  bool get _isAdmin =>
      widget.role == 'admin' || widget.role == 'principal' ||
      widget.role == 'vice_principal';
  bool get _isStudent =>
      !_isTeacher && !_isAdmin;

  bool get _showingAssignments => _activeType == 1;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey('$_refreshKey-$_activeType'),
      future: () => _showingAssignments ? client.assignments() : client.homework(),
      skeletonRows: 4,
      builder: (res) {
        final rawData = res['data'];
        final list = (rawData is List
            ? rawData
            : (rawData is Map ? (rawData['data'] ?? rawData['homework'] ?? []) : [])) as List;

        final pending = list.where((h) =>
            (h['submitted'] ?? h['is_submitted'] ?? false) != true &&
            (h['submitted'] ?? h['is_submitted'] ?? 0) == 0).length;
        final done    = list.length - pending;

        final typeLabel    = _showingAssignments ? 'Assignment' : 'Homework';
        final typeIcon     = _showingAssignments ? '📋' : '📝';
        final accentColor  = _showingAssignments ? VSColors.purple : VSColors.blue;
        final emptyMsg     = _showingAssignments ? 'No assignments' : 'No homework';
        final emptySubtitle = _showingAssignments
            ? 'Assignments from teachers will appear here'
            : 'Homework from teachers will appear here';

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Homework | Assignments toggle ─────────────────────────
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: VSColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: VSColors.border),
              ),
              child: Row(children: [
                _TypeChip(
                  label: 'Homework',
                  isActive: !_showingAssignments,
                  color: VSColors.blue,
                  onTap: () => setState(() { _activeType = 0; }),
                ),
                _TypeChip(
                  label: 'Assignments',
                  isActive: _showingAssignments,
                  color: VSColors.purple,
                  onTap: () => setState(() { _activeType = 1; }),
                ),
              ]),
            ),

            // ── Header with assign/create button for teachers ─────────
            Row(children: [
              Expanded(child: VSSectionLabel(label: typeLabel)),
              if (_isTeacher)
                GestureDetector(
                  onTap: () async {
                    bool? result;
                    if (_showingAssignments) {
                      result = await showModalBottomSheet<bool>(
                        context: context,
                        backgroundColor: VSColors.card,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (ctx) => _CreateAssignmentSheet(client: client),
                      );
                    } else {
                      result = await showModalBottomSheet<bool>(
                        context: context,
                        backgroundColor: VSColors.card,
                        isScrollControlled: true,
                        shape: const RoundedRectangleBorder(
                          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                        ),
                        builder: (ctx) => _AssignHomeworkSheet(client: client),
                      );
                    }
                    if (result == true && mounted) {
                      setState(() => _refreshKey++);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: accentColor.withValues(alpha: 0.2)),
                    ),
                    child: Text(
                      _showingAssignments ? '+ Create' : '+ Assign',
                      style: GoogleFonts.outfit(
                        fontSize: 12, fontWeight: FontWeight.w700, color: accentColor,
                      ),
                    ),
                  ),
                ),
            ]),

            // ── Student summary bar ───────────────────────────────────
            if (_isStudent) ...[
              VSCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  _HwStat('Pending', pending, VSColors.orange),
                  Container(width: 1, height: 40, color: VSColors.border,
                    margin: const EdgeInsets.symmetric(horizontal: 16)),
                  _HwStat('Done', done, VSColors.green),
                  Container(width: 1, height: 40, color: VSColors.border,
                    margin: const EdgeInsets.symmetric(horizontal: 16)),
                  _HwStat('Total', list.length, VSColors.teal),
                ]),
              ),
              const SizedBox(height: 14),
            ],

            if (list.isEmpty)
              VSEmptyState(
                icon: _showingAssignments
                    ? Icons.assignment_outlined
                    : Icons.book_outlined,
                title: emptyMsg,
                subtitle: emptySubtitle,
              )
            else
              ...list.map((hw) {
                final id          = hw['id'];
                final subject     = (hw['subject_name'] ?? hw['subject'] ?? 'Subject').toString();
                final title       = (hw['title'] ?? hw['task'] ?? typeLabel).toString();
                final description = (hw['description'] ?? hw['instructions'] ?? '').toString();
                final due         = (hw['submission_date'] ?? hw['due_date'] ?? hw['deadline'] ?? '').toString();
                final teacherName = (hw['teacher_name'] ?? hw['teacher'] ?? hw['assigned_by'] ?? hw['created_by'] ?? '').toString();
                final assignedDate = (hw['homework_date'] ?? hw['created_at'] ?? hw['assigned_date'] ?? hw['date'] ?? '').toString();
                // Trim assigned date to just date part if it's a full datetime
                final assignedShort = assignedDate.length > 10 ? assignedDate.substring(0, 10) : assignedDate;
                final submittedVal = hw['submitted'] ?? hw['is_submitted'] ?? false;
                final submitted   = submittedVal == true || submittedVal == 1 || submittedVal == '1';
                final submissionStatus = (hw['submission_status'] ?? '').toString();
                final submittedCt = hw['submitted_count'] ?? hw['submissions'] ?? 0;
                final totalSt     = hw['total_students']  ?? hw['total']       ?? 0;
                final maxMarks    = hw['max_marks'];
                final weightage   = hw['weightage'];
                final gradingMode = (hw['grading_mode'] ?? '').toString();

                // subject-based color
                Color hwColor = accentColor;
                if (subject.toLowerCase().contains('science'))  hwColor = VSColors.green;
                if (subject.toLowerCase().contains('english'))  hwColor = VSColors.orange;
                if (subject.toLowerCase().contains('nepali'))   hwColor = VSColors.teal;
                if (subject.toLowerCase().contains('social'))   hwColor = VSColors.purple;
                if (subject.toLowerCase().contains('computer')) hwColor = VSColors.red;
                if (subject.toLowerCase().contains('math'))     hwColor = VSColors.blue;

                // Due-date urgency
                Color dueColor = VSColors.muted;
                String dueLabel = due.isNotEmpty ? 'Due $due' : 'No deadline';
                if (due.isNotEmpty && !submitted) {
                  try {
                    final dueDate = DateTime.parse(due);
                    final diff = dueDate.difference(DateTime.now()).inDays;
                    if (diff < 0)       { dueColor = VSColors.red;    dueLabel = 'Overdue ($due)'; }
                    else if (diff == 0) { dueColor = VSColors.red;    dueLabel = 'Due Today!'; }
                    else if (diff <= 2) { dueColor = VSColors.orange; dueLabel = 'Due in $diff day${diff == 1 ? '' : 's'}'; }
                    else                { dueColor = VSColors.muted;  dueLabel = 'Due $due'; }
                  } catch (_) {}
                }
                if (submitted) dueColor = VSColors.green;

                final displaySubject = subject == 'Subject' ? 'General' : subject;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GestureDetector(
                    onTap: id != null ? () => VSScope.push(
                      context,
                      HomeworkDetailScreen(
                        hwId: id as int,
                        title: title,
                        isAssignment: _showingAssignments,
                      ),
                    ) : null,
                    child: Container(
                      decoration: BoxDecoration(
                        color: VSColors.card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: submitted
                              ? VSColors.green.withValues(alpha: 0.2)
                              : hwColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                        // ── Top colour stripe + subject + status ──────────
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: hwColor.withValues(alpha: submitted ? 0.04 : 0.08),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                          ),
                          child: Row(children: [
                            Container(
                              width: 32, height: 32,
                              decoration: BoxDecoration(
                                color: hwColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(9),
                              ),
                              alignment: Alignment.center,
                              child: Text(typeIcon, style: const TextStyle(fontSize: 15)),
                            ),
                            const SizedBox(width: 10),
                            // Subject chip
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: hwColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: hwColor.withValues(alpha: 0.3)),
                              ),
                              child: Text(displaySubject, style: GoogleFonts.outfit(
                                fontSize: 11, fontWeight: FontWeight.w700, color: hwColor,
                              )),
                            ),
                            const Spacer(),
                            // Status badge
                            if (_isTeacher)
                              _HwBadge('$submittedCt${totalSt != 0 ? '/$totalSt' : ''} submitted', hwColor)
                            else if (_isAdmin)
                              _HwBadge('$submittedCt submitted', hwColor)
                            else
                              _HwBadge(
                                submitted ? '✓ Done' : 'Pending',
                                submitted ? VSColors.green : VSColors.orange,
                              ),
                          ]),
                        ),

                        // ── Card body ──────────────────────────────────────
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

                            // Title
                            Text(
                              title,
                              style: GoogleFonts.outfit(
                                fontSize: 15, fontWeight: FontWeight.w800,
                                color: submitted ? VSColors.muted : VSColors.text,
                                decoration: submitted ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            const SizedBox(height: 8),

                            // Meta: teacher + assigned date
                            Wrap(spacing: 14, runSpacing: 4, children: [
                              if (teacherName.isNotEmpty)
                                _MetaChip(
                                  icon: Icons.person_outline,
                                  label: teacherName,
                                  color: hwColor,
                                ),
                              if (assignedShort.isNotEmpty)
                                _MetaChip(
                                  icon: Icons.edit_calendar_outlined,
                                  label: 'Assigned $assignedShort',
                                  color: VSColors.muted,
                                ),
                              if (maxMarks != null)
                                _MetaChip(
                                  icon: Icons.grade_outlined,
                                  label: '$maxMarks marks',
                                  color: VSColors.blue,
                                ),
                              if (_showingAssignments && weightage != null)
                                _MetaChip(
                                  icon: Icons.percent_outlined,
                                  label: '$weightage% of grade',
                                  color: VSColors.purple,
                                ),
                            ]),

                            // Description preview
                            if (description.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: VSColors.surface,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: VSColors.border),
                                ),
                                child: Text(
                                  description.length > 120
                                      ? '${description.substring(0, 120)}…  tap to read more'
                                      : description,
                                  style: GoogleFonts.outfit(
                                    fontSize: 12, color: VSColors.sub, height: 1.6,
                                  ),
                                ),
                              ),
                            ],

                            const SizedBox(height: 10),

                            // Footer: due date + action button
                            Row(children: [
                              // Due date pill
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: dueColor.withValues(alpha: submitted ? 0.1 : 0.12),
                                  borderRadius: BorderRadius.circular(99),
                                  border: Border.all(color: dueColor.withValues(alpha: 0.3)),
                                ),
                                child: Row(mainAxisSize: MainAxisSize.min, children: [
                                  Icon(
                                    submitted
                                        ? Icons.check_circle_outline
                                        : Icons.schedule_outlined,
                                    size: 11, color: dueColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    submitted ? 'Submitted ✓' : dueLabel,
                                    style: GoogleFonts.outfit(
                                      fontSize: 11, fontWeight: FontWeight.w700,
                                      color: dueColor,
                                    ),
                                  ),
                                ]),
                              ),
                              const Spacer(),
                              // Action buttons
                              if (id != null) ...[
                                if (_isTeacher || _isAdmin)
                                  _ActionBtn('View', hwColor,
                                    onTap: () => VSScope.push(context,
                                      HomeworkDetailScreen(hwId: id as int, title: title)),
                                  ),
                                if (_isTeacher) ...[
                                  const SizedBox(width: 6),
                                  _ActionBtn('Submissions', VSColors.green,
                                    onTap: () => _showingAssignments
                                        ? _showAssignmentSubmissions(context, client, id as int, title)
                                        : _showSubmissions(context, client, id as int, title),
                                  ),
                                ],
                          if (_isStudent && !submitted)
                            GestureDetector(
                              onTap: () => _showingAssignments
                                  ? _showSubmitAssignment(context, client, id as int, title)
                                  : _showSubmitSheet(context, client, id as int, title),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: hwColor.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: hwColor.withValues(alpha: 0.2)),
                                ),
                                child: Text('Submit', style: GoogleFonts.outfit(
                                  fontSize: 11, fontWeight: FontWeight.w600, color: hwColor,
                                )),
                              ),
                            ),
                          if (_isStudent && submitted && submissionStatus.isNotEmpty)
                            VSPill(
                              label: submissionStatus,
                              color: submissionStatus == 'graded' ? VSColors.green : VSColors.teal,
                            ),
                        ],
                      ]),
                    ]),
                  ),            // body Padding
                ]),             // card Column
              ),                // card Container
            ),                  // GestureDetector
          );                    // outer card Padding (return)
        }),
      ]),
    );
      },
    );
  }

  // ── Student: Submit homework sheet ───────────────────────────────────────
  void _showSubmitSheet(BuildContext context, ApiClient client, int hwId, String hwTitle) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SubmitHomeworkSheet(
        client: client,
        hwId: hwId,
        hwTitle: hwTitle,
        onSubmitted: () => setState(() => _refreshKey++),
      ),
    );
  }

  // ── Teacher/Admin: View homework submissions sheet ───────────────────────
  void _showSubmissions(BuildContext context, ApiClient client, int hwId, String hwTitle) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SubmissionsSheet(
        client: client,
        hwId: hwId,
        hwTitle: hwTitle,
        canGrade: _isTeacher,
        isAssignment: false,
      ),
    );
  }

  // ── Student: Submit assignment sheet ────────────────────────────────────
  void _showSubmitAssignment(BuildContext context, ApiClient client, int asnId, String asnTitle) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SubmitHomeworkSheet(
        client: client,
        hwId: asnId,
        hwTitle: asnTitle,
        isAssignment: true,
        onSubmitted: () => setState(() => _refreshKey++),
      ),
    );
  }

  // ── Teacher/Admin: View assignment submissions sheet ─────────────────────
  void _showAssignmentSubmissions(BuildContext context, ApiClient client, int asnId, String asnTitle) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _SubmissionsSheet(
        client: client,
        hwId: asnId,
        hwTitle: asnTitle,
        canGrade: _isTeacher,
        isAssignment: true,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Student Submit Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SubmitHomeworkSheet extends StatefulWidget {
  const _SubmitHomeworkSheet({
    required this.client,
    required this.hwId,
    required this.hwTitle,
    required this.onSubmitted,
    this.isAssignment = false,
  });
  final ApiClient client;
  final int hwId;
  final String hwTitle;
  final VoidCallback onSubmitted;
  final bool isAssignment;

  @override
  State<_SubmitHomeworkSheet> createState() => _SubmitHomeworkSheetState();
}

class _SubmitHomeworkSheetState extends State<_SubmitHomeworkSheet> {
  final _descCtrl = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _descCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      final data = {'description': _descCtrl.text.trim()};
      if (widget.isAssignment) {
        await widget.client.submitAssignment(widget.hwId, data);
      } else {
        await widget.client.submitHomework(widget.hwId, data);
      }
      if (mounted) {
        Navigator.pop(context);
        widget.onSubmitted();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(widget.isAssignment ? 'Assignment submitted!' : 'Homework submitted!'),
          backgroundColor: VSColors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        final msg = e.toString().contains('422')
            ? 'Already submitted'
            : 'Failed to submit. Try again.';
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(
          widget.isAssignment ? 'Submit Assignment' : 'Submit Homework',
          style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text),
        )),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.close, size: 20, color: VSColors.muted),
        ),
      ]),
      const SizedBox(height: 4),
      Text(widget.hwTitle, style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub)),
      const SizedBox(height: 16),
      Container(
        decoration: BoxDecoration(
          color: VSColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VSColors.border),
        ),
        child: TextField(
          controller: _descCtrl,
          maxLines: 5,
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
            disabledBackgroundColor: VSColors.teal.withValues(alpha: 0.5),
            padding: const EdgeInsets.symmetric(vertical: 13),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _loading
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text(
                  widget.isAssignment ? 'Submit Assignment' : 'Submit Homework',
                  style: GoogleFonts.outfit(fontWeight: FontWeight.w700, color: Colors.white),
                ),
        ),
      ),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Teacher Submissions Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _SubmissionsSheet extends StatefulWidget {
  const _SubmissionsSheet({
    required this.client,
    required this.hwId,
    required this.hwTitle,
    required this.canGrade,
    this.isAssignment = false,
  });
  final ApiClient client;
  final int hwId;
  final String hwTitle;
  final bool canGrade;
  final bool isAssignment;

  @override
  State<_SubmissionsSheet> createState() => _SubmissionsSheetState();
}

class _SubmissionsSheetState extends State<_SubmissionsSheet> {
  bool _loading = true;
  String? _error;
  List _submissions = [];
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = widget.isAssignment
          ? await widget.client.assignmentSubmissions(widget.hwId)
          : await widget.client.homeworkSubmissions(widget.hwId);
      final data = (res['data'] ?? res) as Map<String, dynamic>;
      setState(() {
        _submissions = (data['submissions'] ?? []) as List;
        _total       = data['total'] ?? _submissions.length;
        _loading     = false;
      });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    initialChildSize: 0.85,
    maxChildSize: 0.95,
    minChildSize: 0.5,
    expand: false,
    builder: (ctx, scrollCtrl) => Padding(
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Submissions', style: GoogleFonts.outfit(
                fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text,
              )),
              Text(widget.hwTitle, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub)),
            ])),
            if (!_loading)
              VSPill(label: '$_total submitted', color: VSColors.green),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: const Icon(Icons.close, size: 20, color: VSColors.muted),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, color: VSColors.border),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
                  ? Center(child: Text('Failed to load', style: GoogleFonts.outfit(color: VSColors.muted)))
                  : _submissions.isEmpty
                      ? VSEmptyState(
                          icon: Icons.assignment_late_outlined,
                          title: 'No submissions yet',
                          subtitle: widget.isAssignment
                              ? 'Students have not submitted this assignment'
                              : 'Students have not submitted this homework',
                        )
                      : ListView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.all(16),
                          itemCount: _submissions.length,
                          itemBuilder: (ctx, i) {
                            final s = _submissions[i] as Map;
                            return _SubmissionTile(
                              submission: s,
                              canGrade: widget.canGrade,
                              hwId: widget.hwId,
                              client: widget.client,
                              isAssignment: widget.isAssignment,
                              onGraded: _load,
                            );
                          },
                        ),
        ),
      ]),
    ),
  );
}

class _SubmissionTile extends StatelessWidget {
  const _SubmissionTile({
    required this.submission,
    required this.canGrade,
    required this.hwId,
    required this.client,
    required this.onGraded,
    this.isAssignment = false,
  });
  final Map submission;
  final bool canGrade;
  final bool isAssignment;
  final int hwId;
  final ApiClient client;
  final VoidCallback onGraded;

  @override
  Widget build(BuildContext context) {
    final name        = (submission['student_name'] ?? 'Student').toString();
    final description = (submission['description']  ?? '').toString();
    final status      = (submission['status']       ?? 'submitted').toString();
    final marks       = submission['marks'];
    final feedback    = (submission['feedback']     ?? '').toString();
    final submittedAt = (submission['submitted_at'] ?? '').toString();
    final subId       = submission['id'] as int?;

    final isGraded = status == 'graded' || marks != null;
    final statusColor = isGraded ? VSColors.green : VSColors.orange;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VSCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: VSColors.teal.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: GoogleFonts.outfit(
                  fontSize: 16, fontWeight: FontWeight.w800, color: VSColors.teal,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name, style: GoogleFonts.outfit(
                fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
              )),
              if (submittedAt.isNotEmpty)
                Text(submittedAt.length > 10 ? submittedAt.substring(0, 10) : submittedAt,
                  style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
            ])),
            VSPill(label: isGraded ? '${marks ?? ''} marks' : status, color: statusColor),
          ]),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(description, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub, height: 1.5)),
          ],
          if (feedback.isNotEmpty) ...[
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: VSColors.green.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VSColors.green.withValues(alpha: 0.15)),
              ),
              child: Text('Feedback: $feedback', style: GoogleFonts.outfit(
                fontSize: 11, color: VSColors.sub, fontStyle: FontStyle.italic,
              )),
            ),
          ],
          if (canGrade && subId != null) ...[
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => _showGradeSheet(context, subId),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isGraded
                      ? VSColors.green.withValues(alpha: 0.08)
                      : VSColors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isGraded
                        ? VSColors.green.withValues(alpha: 0.2)
                        : VSColors.blue.withValues(alpha: 0.2),
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  isGraded ? '✓ Edit Grade' : 'Grade →',
                  style: GoogleFonts.outfit(
                    fontSize: 12, fontWeight: FontWeight.w700,
                    color: isGraded ? VSColors.green : VSColors.blue,
                  ),
                ),
              ),
            ),
          ],
        ]),
      ),
    );
  }

  void _showGradeSheet(BuildContext context, int subId) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => _GradeSheet(
        client: client,
        hwId: hwId,
        subId: subId,
        currentMarks: submission['marks'],
        currentFeedback: (submission['feedback'] ?? '').toString(),
        isAssignment: isAssignment,
        onGraded: onGraded,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Grade Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _GradeSheet extends StatefulWidget {
  const _GradeSheet({
    required this.client,
    required this.hwId,
    required this.subId,
    this.currentMarks,
    required this.currentFeedback,
    required this.onGraded,
    this.isAssignment = false,
  });
  final ApiClient client;
  final int hwId, subId;
  final dynamic currentMarks;
  final String currentFeedback;
  final VoidCallback onGraded;
  final bool isAssignment;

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
    _marksCtrl    = TextEditingController(
      text: widget.currentMarks != null ? widget.currentMarks.toString() : '',
    );
    _feedbackCtrl = TextEditingController(text: widget.currentFeedback);
  }

  @override
  void dispose() {
    _marksCtrl.dispose();
    _feedbackCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      final gradeData = {
        if (_marksCtrl.text.isNotEmpty) 'marks': double.tryParse(_marksCtrl.text) ?? 0,
        if (_feedbackCtrl.text.isNotEmpty) 'feedback': _feedbackCtrl.text.trim(),
        'status': 'graded',
      };
      if (widget.isAssignment) {
        await widget.client.gradeAssignment(widget.hwId, widget.subId, gradeData);
      } else {
        await widget.client.gradeSubmission(widget.hwId, widget.subId, gradeData);
      }
      if (mounted) {
        Navigator.pop(context);
        widget.onGraded();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Grade saved!'),
          backgroundColor: VSColors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to save grade')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 24),
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text('Grade Submission', style: GoogleFonts.outfit(
          fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text,
        )),
        const Spacer(),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: const Icon(Icons.close, size: 20, color: VSColors.muted),
        ),
      ]),
      const SizedBox(height: 16),
      Text('Marks', style: GoogleFonts.outfit(
        fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub,
      )),
      const SizedBox(height: 6),
      _SheetField('Enter marks (e.g. 85)', _marksCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true)),
      const SizedBox(height: 12),
      Text('Feedback (optional)', style: GoogleFonts.outfit(
        fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub,
      )),
      const SizedBox(height: 6),
      _SheetField('Write feedback for student…', _feedbackCtrl, maxLines: 3),
      const SizedBox(height: 18),
      SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _loading ? null : _save,
          style: ElevatedButton.styleFrom(
            backgroundColor: VSColors.green,
            disabledBackgroundColor: VSColors.green.withValues(alpha: 0.5),
            padding: const EdgeInsets.symmetric(vertical: 13),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _loading
              ? const SizedBox(width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Text('Save Grade', style: GoogleFonts.outfit(
                  fontWeight: FontWeight.w700, color: Colors.white,
                )),
        ),
      ),
    ]),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Teacher Assign Homework Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _AssignHomeworkSheet extends StatefulWidget {
  const _AssignHomeworkSheet({required this.client});
  final ApiClient client;

  @override
  State<_AssignHomeworkSheet> createState() => _AssignHomeworkSheetState();
}

class _AssignHomeworkSheetState extends State<_AssignHomeworkSheet> {
  final _titleCtrl    = TextEditingController();
  final _descCtrl     = TextEditingController();
  final _dueDateCtrl  = TextEditingController();
  final _maxMarksCtrl = TextEditingController();

  // Teaching context (loaded on init)
  bool _contextLoading = true;
  List _subjects = [];   // [{id, name}]
  List _classes  = [];   // [{id, name, section_id, section_name}]
  int? _selectedSubjectId;
  int? _selectedClassId;
  int? _selectedSectionId;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadContext();
  }

  Future<void> _loadContext() async {
    try {
      final res  = await widget.client.teachingContext();
      final data = (res['data'] ?? {}) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _subjects = (data['subjects'] ?? []) as List;
          _classes  = (data['classes']  ?? []) as List;
          _selectedClassId   = data['default_class_id']   as int?;
          _selectedSectionId = data['default_section_id'] as int?;
          // Pre-select first subject if available
          if (_subjects.isNotEmpty && _selectedSubjectId == null) {
            _selectedSubjectId = _subjects.first['id'] as int?;
          }
          _contextLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _contextLoading = false);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _dueDateCtrl.dispose();
    _maxMarksCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    final due   = _dueDateCtrl.text.trim();
    if (title.isEmpty || due.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and due date are required')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.client.assignHomework({
        'title':           title,
        'description':     _descCtrl.text.trim(),
        'submission_date': due,
        if (_selectedSubjectId != null) 'subject_id': _selectedSubjectId,
        if (_selectedClassId   != null) 'class_id':   _selectedClassId,
        if (_selectedSectionId != null) 'section_id': _selectedSectionId,
        if (_maxMarksCtrl.text.isNotEmpty) 'max_marks': int.tryParse(_maxMarksCtrl.text),
      });
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Homework assigned!'),
          backgroundColor: VSColors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Failed: ${e.toString().length > 60 ? '${e.toString().substring(0, 60)}…' : e}'),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Text('Assign Homework', style: GoogleFonts.outfit(
            fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text,
          )),
          const Spacer(),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.close, size: 20, color: VSColors.muted),
          ),
        ]),
        const SizedBox(height: 16),

        if (_contextLoading)
          const Center(child: Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: CircularProgressIndicator(),
          ))
        else ...[
          // Subject dropdown
          if (_subjects.isNotEmpty) ...[
            _DropdownField<int>(
              label: 'Subject *',
              value: _selectedSubjectId,
              items: _subjects.map((s) =>
                DropdownMenuItem<int>(value: s['id'] as int, child: Text(s['name'].toString()))).toList(),
              onChanged: (v) => setState(() => _selectedSubjectId = v),
            ),
            const SizedBox(height: 10),
          ],

          // Class + section dropdown
          if (_classes.isNotEmpty) ...[
            _DropdownField<String>(
              label: 'Class / Section *',
              value: (_selectedClassId != null && _selectedSectionId != null)
                  ? '${_selectedClassId}_$_selectedSectionId' : null,
              items: _classes.map((c) {
                final key = '${c['id']}_${c['section_id']}';
                final label = '${c['name']} — ${c['section_name']}';
                return DropdownMenuItem<String>(value: key, child: Text(label));
              }).toList(),
              onChanged: (v) {
                if (v == null) return;
                final parts = v.split('_');
                setState(() {
                  _selectedClassId   = int.tryParse(parts[0]);
                  _selectedSectionId = int.tryParse(parts[1]);
                });
              },
            ),
            const SizedBox(height: 10),
          ],
        ],

        _SheetField('Title *',                _titleCtrl),
        const SizedBox(height: 10),
        _SheetField('Description (optional)', _descCtrl, maxLines: 3),
        const SizedBox(height: 10),
        _SheetField('Due Date * (YYYY-MM-DD)', _dueDateCtrl),
        const SizedBox(height: 10),
        _SheetField('Max Marks (optional)',   _maxMarksCtrl, keyboardType: TextInputType.number),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: VSColors.blue,
              disabledBackgroundColor: VSColors.blue.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 13),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text('Assign Homework', style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700, color: Colors.white,
                  )),
          ),
        ),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// ─────────────────────────────────────────────────────────────────────────────
// Type toggle chip (Homework / Assignments)
// ─────────────────────────────────────────────────────────────────────────────

class _TypeChip extends StatelessWidget {
  const _TypeChip({
    required this.label,
    required this.isActive,
    required this.color,
    required this.onTap,
  });
  final String label;
  final bool isActive;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? color.withValues(alpha: 0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.w800 : FontWeight.w500,
            color: isActive ? color : VSColors.muted,
          ),
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Teacher Create Assignment Sheet
// ─────────────────────────────────────────────────────────────────────────────

class _CreateAssignmentSheet extends StatefulWidget {
  const _CreateAssignmentSheet({required this.client});
  final ApiClient client;

  @override
  State<_CreateAssignmentSheet> createState() => _CreateAssignmentSheetState();
}

class _CreateAssignmentSheetState extends State<_CreateAssignmentSheet> {
  final _titleCtrl     = TextEditingController();
  final _descCtrl      = TextEditingController();
  final _dueDateCtrl   = TextEditingController();
  final _maxMarksCtrl  = TextEditingController();
  final _weightageCtrl = TextEditingController();
  String _gradingMode = 'points';

  // Teaching context
  bool _contextLoading = true;
  List _subjects = [];
  List _classes  = [];
  int? _selectedSubjectId;
  int? _selectedClassId;
  int? _selectedSectionId;

  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadContext();
  }

  Future<void> _loadContext() async {
    try {
      final res  = await widget.client.teachingContext();
      final data = (res['data'] ?? {}) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _subjects = (data['subjects'] ?? []) as List;
          _classes  = (data['classes']  ?? []) as List;
          _selectedClassId   = data['default_class_id']   as int?;
          _selectedSectionId = data['default_section_id'] as int?;
          if (_subjects.isNotEmpty) _selectedSubjectId = _subjects.first['id'] as int?;
          _contextLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _contextLoading = false);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _dueDateCtrl.dispose();
    _maxMarksCtrl.dispose();
    _weightageCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final title     = _titleCtrl.text.trim();
    final due       = _dueDateCtrl.text.trim();
    final maxMarks  = _maxMarksCtrl.text.trim();
    final weightage = _weightageCtrl.text.trim();

    if (title.isEmpty || due.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Title and due date are required')),
      );
      return;
    }
    if (maxMarks.isEmpty || weightage.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Max marks and weightage are required for assignments')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await widget.client.createAssignment({
        'title':           title,
        'description':     _descCtrl.text.trim(),
        'submission_date': due,
        'max_marks':       int.tryParse(maxMarks) ?? 0,
        'weightage':       double.tryParse(weightage) ?? 0,
        'grading_mode':    _gradingMode,
        if (_selectedSubjectId != null) 'subject_id': _selectedSubjectId,
        if (_selectedClassId   != null) 'class_id':   _selectedClassId,
        if (_selectedSectionId != null) 'section_id': _selectedSectionId,
      });
      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Assignment created!'),
          backgroundColor: VSColors.green,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${e.toString().length > 60 ? '${e.toString().substring(0, 60)}…' : e}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(context).viewInsets.bottom + 20),
    child: SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Create Assignment', style: GoogleFonts.outfit(
            fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text,
          )),
          const Spacer(),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Icon(Icons.close, size: 20, color: VSColors.muted),
          ),
        ]),
        const SizedBox(height: 16),

        if (_contextLoading)
          const Center(child: Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: CircularProgressIndicator(),
          ))
        else ...[
          if (_subjects.isNotEmpty) ...[
            _DropdownField<int>(
              label: 'Subject *',
              value: _selectedSubjectId,
              items: _subjects.map((s) =>
                DropdownMenuItem<int>(value: s['id'] as int, child: Text(s['name'].toString()))).toList(),
              onChanged: (v) => setState(() => _selectedSubjectId = v),
            ),
            const SizedBox(height: 10),
          ],
          if (_classes.isNotEmpty) ...[
            _DropdownField<String>(
              label: 'Class / Section *',
              value: (_selectedClassId != null && _selectedSectionId != null)
                  ? '${_selectedClassId}_$_selectedSectionId' : null,
              items: _classes.map((c) {
                final key = '${c['id']}_${c['section_id']}';
                final label = '${c['name']} — ${c['section_name']}';
                return DropdownMenuItem<String>(value: key, child: Text(label));
              }).toList(),
              onChanged: (v) {
                if (v == null) return;
                final parts = v.split('_');
                setState(() {
                  _selectedClassId   = int.tryParse(parts[0]);
                  _selectedSectionId = int.tryParse(parts[1]);
                });
              },
            ),
            const SizedBox(height: 10),
          ],
        ],

        _SheetField('Title *', _titleCtrl),
        const SizedBox(height: 10),
        _SheetField('Description (optional)', _descCtrl, maxLines: 3),
        const SizedBox(height: 10),
        _SheetField('Due Date * (YYYY-MM-DD)', _dueDateCtrl),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: _SheetField('Max Marks *', _maxMarksCtrl,
              keyboardType: TextInputType.number)),
          const SizedBox(width: 10),
          Expanded(child: _SheetField('Weightage % *', _weightageCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true))),
        ]),
        const SizedBox(height: 10),
        Text('Grading Mode', style: GoogleFonts.outfit(
          fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub,
        )),
        const SizedBox(height: 6),
        Row(children: ['points', 'binary', 'rubric'].map((mode) {
          final isSelected = _gradingMode == mode;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () => setState(() => _gradingMode = mode),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: isSelected
                      ? VSColors.purple.withValues(alpha: 0.12)
                      : VSColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isSelected
                        ? VSColors.purple.withValues(alpha: 0.4)
                        : VSColors.border,
                  ),
                ),
                child: Text(mode, style: GoogleFonts.outfit(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  color: isSelected ? VSColors.purple : VSColors.muted,
                )),
              ),
            ),
          );
        }).toList()),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: VSColors.purple,
              disabledBackgroundColor: VSColors.purple.withValues(alpha: 0.5),
              padding: const EdgeInsets.symmetric(vertical: 13),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _saving
                ? const SizedBox(width: 18, height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text('Create Assignment', style: GoogleFonts.outfit(
                    fontWeight: FontWeight.w700, color: Colors.white,
                  )),
          ),
        ),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Shared helpers
// ─────────────────────────────────────────────────────────────────────────────

class _HwStat extends StatelessWidget {
  const _HwStat(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(children: [
      Text('$value', style: GoogleFonts.outfit(
        fontSize: 22, fontWeight: FontWeight.w900, color: color,
      )),
      Text(label, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
    ]),
  );
}

/// Dropdown wrapper matching the _SheetField visual style.
class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String label;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: VSColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: VSColors.border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 14),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        isExpanded: true,
        hint: Text(label, style: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13)),
        style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
        dropdownColor: VSColors.card,
        iconEnabledColor: VSColors.muted,
        items: items,
        onChanged: onChanged,
      ),
    ),
  );
}

class _SheetField extends StatelessWidget {
  const _SheetField(this.hint, this.controller, {this.maxLines = 1, this.keyboardType});
  final String hint;
  final TextEditingController controller;
  final int maxLines;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: VSColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: VSColors.border),
    ),
    child: TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      style: GoogleFonts.outfit(fontSize: 14, color: VSColors.text),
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
// Homework card helper widgets
// ─────────────────────────────────────────────────────────────────────────────

/// Small status badge shown in the top stripe of each homework card.
/// e.g. "Pending", "✓ Done", "3/24 submitted"
class _HwBadge extends StatelessWidget {
  const _HwBadge(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: color.withValues(alpha: 0.25)),
    ),
    child: Text(
      label,
      style: GoogleFonts.outfit(
        fontSize: 10, fontWeight: FontWeight.w700, color: color,
      ),
    ),
  );
}

/// Icon + text chip used in the meta row (teacher, date, marks, weightage).
class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: color),
      const SizedBox(width: 4),
      Text(
        label,
        style: GoogleFonts.outfit(fontSize: 11, color: color),
      ),
    ],
  );
}

/// Small action button in the card footer — "View", "Submissions", etc.
class _ActionBtn extends StatelessWidget {
  const _ActionBtn(this.label, this.color, {required this.onTap});
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: 11, fontWeight: FontWeight.w600, color: color,
        ),
      ),
    ),
  );
}
