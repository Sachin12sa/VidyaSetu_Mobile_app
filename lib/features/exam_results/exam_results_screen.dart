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

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.exams(),
      skeletonRows: 4,
      builder: (examsRes) {
        final examsList = (examsRes['data'] ?? examsRes['exams'] ?? []) as List;

        if (examsList.isEmpty) {
          return const Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, 24),
            child: Column(children: [
              VSSectionLabel(label: 'Exam Results'),
              VSEmptyState(
                icon: Icons.assignment_outlined,
                title: 'No exams yet',
                subtitle: 'Exam results will appear here',
              ),
            ]),
          );
        }

        // Clamp index
        if (_selectedExamIdx >= examsList.length) _selectedExamIdx = 0;
        final selectedExam = examsList[_selectedExamIdx] as Map;
        final selectedExamId = selectedExam['id'];

        return VSFutureScreen<Map<String, dynamic>>(
          key: ValueKey(_selectedExamIdx),
          future: () => client.examResults(examId: selectedExamId),
          skeletonRows: 4,
          builder: (resultsRes) {
            final resultsData = (resultsRes['data'] ?? resultsRes) as Map<String, dynamic>;
            final subjects = (resultsData['subjects'] ?? resultsData['results'] ?? []) as List;

            int totalMarks = 0, totalFull = 0;
            for (final s in subjects) {
              final marks = s['marks_obtained'] ?? s['marks'] ?? 0;
              final full  = s['full_marks']     ?? s['max_marks'] ?? 0;
              totalMarks += (marks is num) ? marks.toInt() : int.tryParse(marks.toString()) ?? 0;
              totalFull  += (full  is num) ? full.toInt()  : int.tryParse(full.toString())  ?? 0;
            }
            final pct   = totalFull == 0 ? 0 : ((totalMarks / totalFull) * 100).round();
            final grade = _grade(pct);

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const VSSectionLabel(label: 'Exam Results'),

                // ── Exam selector ─────────────────────────────────────
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: examsList.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (ctx, i) {
                      final active = _selectedExamIdx == i;
                      final exam   = examsList[i] as Map;
                      final name   = (exam['name'] ?? exam['title'] ?? 'Exam $i').toString();
                      return GestureDetector(
                        onTap: () => setState(() => _selectedExamIdx = i),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: active ? VSColors.teal.withOpacity(0.15) : VSColors.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: active ? VSColors.teal.withOpacity(0.4) : VSColors.border,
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

                // ── Summary ───────────────────────────────────────────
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
                          backgroundColor: _gradeColor(pct).withOpacity(0.1),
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

                // ── Subject table ─────────────────────────────────────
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
                      // Header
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
                      // Rows
                      ...subjects.map((r) {
                        final subjectName = (r['subject_name'] ?? r['subject'] ?? 'Subject').toString();
                        final marks  = r['marks_obtained'] ?? r['marks']     ?? 0;
                        final full   = r['full_marks']     ?? r['max_marks'] ?? 0;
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
              ]),
            );
          },
        );
      },
    );
  }

  String _grade(int pct) {
    if (pct >= 90) return 'A+';
    if (pct >= 80) return 'A';
    if (pct >= 70) return 'B+';
    if (pct >= 60) return 'B';
    if (pct >= 50) return 'C+';
    if (pct >= 40) return 'C';
    return 'D';
  }

  Color _gradeColor(int pct) {
    if (pct >= 80) return VSColors.green;
    if (pct >= 60) return VSColors.teal;
    if (pct >= 40) return VSColors.orange;
    return VSColors.red;
  }
}
