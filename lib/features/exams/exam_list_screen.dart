import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../../shared/widgets/vs_pill.dart';

class ExamListScreen extends StatelessWidget {
  const ExamListScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.exams(),
      skeletonRows: 5,
      builder: (data) => _ExamListBody(data: data),
    );
  }
}

class _ExamListBody extends StatelessWidget {
  const _ExamListBody({required this.data});
  final Map<String, dynamic> data;

  Color _statusColor(String? status) {
    switch (status?.toLowerCase()) {
      case 'upcoming':   return VSColors.blue;
      case 'ongoing':    return VSColors.orange;
      case 'completed':  return VSColors.green;
      default:           return VSColors.sub;
    }
  }

  @override
  Widget build(BuildContext context) {
    // API: success({exams:[...]}) → data.data = {exams:[...]}
    final rawData = data['data'];
    final exams = (rawData is List
        ? rawData
        : (rawData is Map
            ? (rawData['exams'] ?? rawData['data'] ?? [])
            : (data['exams'] ?? []))) as List;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 4),
        const VSSectionLabel(label: 'EXAM SCHEDULE'),
        const SizedBox(height: 12),

        if (exams.isEmpty)
          const VSEmptyState(
            icon: Icons.assignment_outlined,
            title: 'No exams scheduled',
            subtitle: 'Check back when exams are scheduled',
          )
        else
          ...exams.map((exam) {
            final name      = exam['name'] ?? exam['title'] ?? 'Exam';
            final dateFrom  = exam['date_from'] ?? exam['start_date'] ?? '';
            final dateTo    = exam['date_to'] ?? exam['end_date'] ?? '';
            final status    = exam['status'] ?? 'upcoming';
            final examType  = exam['type'] ?? exam['exam_type'] ?? '';
            final className = exam['class_name'] ?? exam['class'] ?? '';
            final sColor    = _statusColor(status);

            return GestureDetector(
              onTap: () {
                // Navigate to exam results for this exam
                // ExamResultsScreen will handle this when connected to API
              },
              child: Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: VSColors.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: VSColors.border),
                ),
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(name.toString(), style: GoogleFonts.outfit(
                        fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text,
                      )),
                    ),
                    VSPill(label: status.toString().toUpperCase(), color: sColor),
                  ]),
                  const SizedBox(height: 6),
                  Wrap(spacing: 16, children: [
                    if (dateFrom.isNotEmpty)
                      _meta(Icons.calendar_today_outlined,
                          dateTo.isNotEmpty ? '$dateFrom – $dateTo' : dateFrom.toString()),
                    if (className.isNotEmpty)
                      _meta(Icons.class_outlined, className.toString()),
                    if (examType.isNotEmpty)
                      _meta(Icons.category_outlined, examType.toString()),
                  ]),
                ]),
              ),
            );
          }),
      ]),
    );
  }

  Widget _meta(IconData icon, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 12, color: VSColors.muted),
      const SizedBox(width: 4),
      Text(label, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
    ],
  );
}
