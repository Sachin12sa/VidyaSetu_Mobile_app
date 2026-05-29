import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class ExamResultsScreen extends StatefulWidget {
  const ExamResultsScreen({Key? key}) : super(key: key);

  @override
  State<ExamResultsScreen> createState() => _ExamResultsScreenState();
}

class _ExamResultsScreenState extends State<ExamResultsScreen> {
  int _selectedExamIdx = 0;
  int _activeTab = 0; // 0 = Results, 1 = Schedule

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.exams(),
      skeletonRows: 4,
      builder: (examsRes) {
        final rawExams = examsRes['data'];
        final examsList = (rawExams is List
            ? rawExams
            : (rawExams is Map
                ? (rawExams['exams'] ?? rawExams['data'] ?? [])
                : [])) as List;

        if (examsList.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(children: [
              VSSectionLabel(label: 'Exams'),
              VSEmptyState(
                icon: Icons.assignment_outlined,
                title: 'No exams yet',
                subtitle: 'Exam results and schedule will appear here',
              ),
            ]),
          );
        }

        if (_selectedExamIdx >= examsList.length) _selectedExamIdx = 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Tab toggle ────────────────────────────────────────────
            Container(
              height: 40,
              decoration: BoxDecoration(
                color: VSColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.border),
              ),
              child: Row(children: [
                _TabChip(label: 'Results',  index: 0, active: _activeTab == 0,
                    onTap: () => setState(() => _activeTab = 0)),
                _TabChip(label: 'Schedule', index: 1, active: _activeTab == 1,
                    onTap: () => setState(() => _activeTab = 1)),
              ]),
            ),
            const SizedBox(height: 16),

            if (_activeTab == 0)
              _ResultsContent(
                examsList: examsList,
                selectedExamIdx: _selectedExamIdx,
                onExamChanged: (i) => setState(() => _selectedExamIdx = i),
                client: client,
              )
            else
              _ScheduleContent(examsList: examsList),
          ]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Tab chip
// ─────────────────────────────────────────────────────────────────────────────

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.label,
    required this.index,
    required this.active,
    required this.onTap,
  });
  final String label;
  final int index;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: active ? VSColors.teal.withValues(alpha: 0.13) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: active ? Border.all(color: VSColors.teal.withValues(alpha: 0.3)) : null,
        ),
        alignment: Alignment.center,
        child: Text(label, style: GoogleFonts.outfit(
          fontSize: 12, fontWeight: FontWeight.w700,
          color: active ? VSColors.teal : VSColors.muted,
        )),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Results content
// ─────────────────────────────────────────────────────────────────────────────

class _ResultsContent extends StatelessWidget {
  const _ResultsContent({
    required this.examsList,
    required this.selectedExamIdx,
    required this.onExamChanged,
    required this.client,
  });
  final List examsList;
  final int selectedExamIdx;
  final ValueChanged<int> onExamChanged;
  final dynamic client;

  @override
  Widget build(BuildContext context) {
    final selectedExam   = examsList[selectedExamIdx] as Map;
    final selectedExamId = selectedExam['id'];

    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey(selectedExamIdx),
      future: () => client.examResults(examId: selectedExamId),
      skeletonRows: 4,
      builder: (resultsRes) {
        final resultsData = (resultsRes['data'] ?? resultsRes) as Map<String, dynamic>;
        final subjects = (resultsData['subjects'] ?? resultsData['results'] ?? []) as List;

        int totalMarks = 0, totalFull = 0;
        for (final s in subjects) {
          final marks = s['marks_obtained'] ?? s['total']     ?? s['marks']     ?? 0;
          final full  = s['full_marks']     ?? s['full_mark'] ?? s['max_marks'] ?? 0;
          totalMarks += (marks is num) ? marks.toInt() : int.tryParse(marks.toString()) ?? 0;
          totalFull  += (full  is num) ? full.toInt()  : int.tryParse(full.toString())  ?? 0;
        }
        final pct   = totalFull == 0 ? 0 : ((totalMarks / totalFull) * 100).round();
        final grade = _grade(pct);

        return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Exam selector
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: examsList.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (ctx, i) {
                final active = selectedExamIdx == i;
                final exam   = examsList[i] as Map;
                final name   = (exam['name'] ?? exam['title'] ?? 'Exam $i').toString();
                return GestureDetector(
                  onTap: () => onExamChanged(i),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: active ? VSColors.teal.withValues(alpha: 0.15) : VSColors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: active ? VSColors.teal.withValues(alpha: 0.4) : VSColors.border,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(name, style: GoogleFonts.outfit(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: active ? VSColors.teal : VSColors.muted,
                    )),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),

          // Summary card
          VSCard(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('$totalMarks / $totalFull', style: GoogleFonts.outfit(
                  fontSize: 30, fontWeight: FontWeight.w900, color: _gradeColor(pct),
                )),
                Text(
                  'Total Score · ${(selectedExam['name'] ?? selectedExam['title'] ?? 'Exam').toString()}',
                  style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                ),
                const SizedBox(height: 8),
                Row(children: [
                  VSPill(label: 'Grade $grade', color: _gradeColor(pct)),
                  const SizedBox(width: 6),
                  VSPill(label: '$pct%', color: _gradeColor(pct)),
                  const SizedBox(width: 6),
                  VSPill(
                    label: pct >= 40 ? 'Passed' : 'Failed',
                    color: pct >= 40 ? VSColors.green : VSColors.red,
                  ),
                ]),
              ])),
              SizedBox(
                width: 70, height: 70,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(
                    value: pct / 100,
                    backgroundColor: _gradeColor(pct).withValues(alpha: 0.1),
                    valueColor: AlwaysStoppedAnimation(_gradeColor(pct)),
                    strokeWidth: 6,
                  ),
                  Text('$pct%', style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w800, color: _gradeColor(pct),
                  )),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 20),

          // Subject table
          const VSSectionLabel(label: 'Subject-wise Marks'),
          if (subjects.isEmpty)
            const VSEmptyState(
              icon: Icons.bar_chart_outlined,
              title: 'No subject marks yet',
              subtitle: 'Results will appear after evaluation',
            )
          else
            VSCard(
              padding: const EdgeInsets.all(0),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: VSColors.border)),
                  ),
                  child: Row(children: [
                    Expanded(child: Text('Subject', style: GoogleFonts.outfit(
                      fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.muted,
                    ))),
                    SizedBox(width: 60, child: Text('FM', textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.muted))),
                    SizedBox(width: 60, child: Text('Obtained', textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.muted))),
                    SizedBox(width: 50, child: Text('Grade', textAlign: TextAlign.center,
                      style: GoogleFonts.outfit(fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.muted))),
                  ]),
                ),
                ...subjects.map((r) {
                  final subjectName = (r['subject_name'] ?? r['subject'] ?? 'Subject').toString();
                  final marks  = r['marks_obtained'] ?? r['total']     ?? r['marks']     ?? 0;
                  final full   = r['full_marks']     ?? r['full_mark'] ?? r['max_marks'] ?? 0;
                  final m      = marks is int ? marks : int.tryParse(marks.toString()) ?? 0;
                  final f      = full  is int ? full  : int.tryParse(full.toString())  ?? 1;
                  final sp     = f == 0 ? 0 : ((m / f) * 100).round();
                  final g      = _grade(sp);
                  final c      = _gradeColor(sp);
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: VSColors.border)),
                    ),
                    child: Row(children: [
                      Expanded(child: Text(subjectName, style: GoogleFonts.outfit(
                        fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                      ))),
                      SizedBox(width: 60, child: Text('$f', textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub))),
                      SizedBox(width: 60, child: Text('$m', textAlign: TextAlign.center,
                        style: GoogleFonts.outfit(fontSize: 13, fontWeight: FontWeight.w700, color: c))),
                      SizedBox(width: 50, child: Center(child: VSPill(label: g, color: c))),
                    ]),
                  );
                }),
              ]),
            ),
        ]);
      },
    );
  }

  static String _grade(int pct) {
    if (pct >= 90) return 'A+';
    if (pct >= 80) return 'A';
    if (pct >= 70) return 'B+';
    if (pct >= 60) return 'B';
    if (pct >= 50) return 'C+';
    if (pct >= 40) return 'C';
    return 'D';
  }

  static Color _gradeColor(int pct) {
    if (pct >= 80) return VSColors.green;
    if (pct >= 60) return VSColors.teal;
    if (pct >= 40) return VSColors.orange;
    return VSColors.red;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Schedule content
// ─────────────────────────────────────────────────────────────────────────────

class _ScheduleContent extends StatelessWidget {
  const _ScheduleContent({required this.examsList});
  final List examsList;

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const VSSectionLabel(label: 'Exam Schedule'),
      ...examsList.map((exam) {
        final examMap   = exam as Map;
        final name      = (examMap['name']       ?? examMap['title']      ?? 'Exam').toString();
        final startDate = (examMap['start_date']  ?? examMap['from_date'] ?? examMap['date'] ?? '').toString();
        final endDate   = (examMap['end_date']    ?? examMap['to_date']   ?? '').toString();
        final status    = (examMap['status']      ?? '').toString();
        final examType  = (examMap['exam_type']   ?? examMap['type']      ?? '').toString();
        final subjects  = (examMap['subjects']    ?? examMap['schedule']  ?? []) as List;
        final isActive  = status == 'active' || status == 'ongoing';
        final accentColor = isActive ? VSColors.green : VSColors.teal;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: VSCard(
            padding: const EdgeInsets.all(0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Exam header
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.06),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                  border: const Border(bottom: BorderSide(color: VSColors.border)),
                ),
                child: Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Center(child: Text('📋', style: TextStyle(fontSize: 18))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.w800, color: VSColors.text,
                    )),
                    if (startDate.isNotEmpty)
                      Text(
                        endDate.isNotEmpty ? '$startDate → $endDate' : startDate,
                        style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                      ),
                  ])),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    if (isActive)
                      const VSPill(label: 'Active', color: VSColors.green)
                    else if (status.isNotEmpty)
                      VSPill(label: status, color: VSColors.muted),
                    if (examType.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(examType, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
                    ],
                  ]),
                ]),
              ),

              // Subject schedule rows
              if (subjects.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text('No subject schedule available',
                    style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted)),
                )
              else
                ...subjects.map((s) {
                  final subMap    = s as Map;
                  final subName   = (subMap['subject_name'] ?? subMap['subject'] ?? subMap['name'] ?? 'Subject').toString();
                  final subDate   = (subMap['exam_date']    ?? subMap['date']    ?? '').toString();
                  final subTime   = (subMap['start_time']   ?? subMap['time']    ?? '').toString();
                  final endTime   = (subMap['end_time']     ?? '').toString();
                  final fullMarks = subMap['full_marks']    ?? subMap['max_marks'];

                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: VSColors.border)),
                    ),
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(subName, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        )),
                        if (subDate.isNotEmpty)
                          Text(subDate, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        if (subTime.isNotEmpty)
                          Text(
                            endTime.isNotEmpty ? '$subTime–$endTime' : subTime,
                            style: GoogleFonts.outfit(
                              fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.teal,
                            ),
                          ),
                        if (fullMarks != null)
                          Text('$fullMarks marks', style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.muted,
                          )),
                      ]),
                    ]),
                  );
                }),
            ]),
          ),
        );
      }),
    ]);
  }
}
