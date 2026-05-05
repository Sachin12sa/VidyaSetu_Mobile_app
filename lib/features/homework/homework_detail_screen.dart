import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';

class HomeworkDetailScreen extends StatelessWidget {
  const HomeworkDetailScreen({Key? key, required this.homeworkId}) : super(key: key);
  final int homeworkId;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Scaffold(
      backgroundColor: VSColors.bg,
      appBar: AppBar(
        backgroundColor: VSColors.surface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: VSColors.text),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text('Homework', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
        centerTitle: false,
      ),
      body: VSFutureScreen<Map<String, dynamic>>(
        future: () => client.homeworkDetail(homeworkId),
        skeletonRows: 4,
        builder: (res) {
          final hw = (res['data'] ?? res) as Map<String, dynamic>;
          return _HomeworkBody(hw: hw);
        },
      ),
    );
  }
}

class _HomeworkBody extends StatelessWidget {
  const _HomeworkBody({required this.hw});
  final Map<String, dynamic> hw;

  @override
  Widget build(BuildContext context) {
    final title       = hw['title'] ?? 'Assignment';
    final subject     = hw['subject'] ?? hw['subject_name'] ?? '';
    final className   = hw['class'] ?? hw['class_name'] ?? '';
    final dueDate     = hw['due_date'] ?? hw['deadline'] ?? '';
    final description = hw['description'] ?? hw['instructions'] ?? '';
    final status      = hw['status'] ?? 'pending';
    final teacher     = hw['teacher'] ?? hw['assigned_by'] ?? '';
    final marks       = hw['marks'] ?? hw['total_marks'];

    final isDue = status == 'pending' || status == 'assigned';
    final statusColor = isDue ? VSColors.orange : VSColors.green;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        // Subject + status
        Row(children: [
          if (subject.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: VSColors.blueBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: VSColors.blue.withOpacity(0.3)),
              ),
              child: Text(subject.toString(), style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.blue,
              )),
            ),
          const Spacer(),
          VSPill(label: status.toString().toUpperCase(), color: statusColor),
        ]),
        const SizedBox(height: 12),

        // Title
        Text(title.toString(), style: GoogleFonts.outfit(
          fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
          textStyle: const TextStyle(height: 1.3),
        )),
        const SizedBox(height: 12),

        // Meta row
        Wrap(spacing: 16, runSpacing: 8, children: [
          if (className.isNotEmpty) _metaChip(Icons.class_outlined, className.toString()),
          if (dueDate.isNotEmpty)   _metaChip(Icons.calendar_today_outlined, 'Due: $dueDate', color: VSColors.orange),
          if (teacher.isNotEmpty)   _metaChip(Icons.person_outline, teacher.toString()),
          if (marks != null)        _metaChip(Icons.grade_outlined, 'Marks: $marks', color: VSColors.blue),
        ]),
        const SizedBox(height: 16),

        Container(height: 1, color: VSColors.border),
        const SizedBox(height: 16),

        // Instructions
        Text('Instructions', style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.sub,
          textStyle: const TextStyle(letterSpacing: 0.5),
        )),
        const SizedBox(height: 8),

        if (description.toString().isNotEmpty)
          Text(description.toString(), style: GoogleFonts.outfit(
            fontSize: 14, color: VSColors.sub,
            textStyle: const TextStyle(height: 1.7),
          ))
        else
          const VSEmptyState(
            icon: Icons.description_outlined,
            title: 'No instructions provided',
          ),

        const SizedBox(height: 28),

        // Submit button (students only)
        if (isDue)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {/* TODO: file submission */},
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: Text('Submit Assignment', style: GoogleFonts.outfit(
                fontSize: 14, fontWeight: FontWeight.w700,
              )),
              style: ElevatedButton.styleFrom(
                backgroundColor: VSColors.teal,
                foregroundColor: Colors.black,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
            ),
          ),

        const SizedBox(height: 32),
      ]),
    );
  }

  Widget _metaChip(IconData icon, String label, {Color color = VSColors.sub}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 13, color: color),
      const SizedBox(width: 4),
      Text(label, style: GoogleFonts.outfit(fontSize: 12, color: color, fontWeight: FontWeight.w500)),
    ],
  );
}
