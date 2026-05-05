import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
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
  final Set<int> _localDone = {};

  bool get _isTeacher => widget.role == 'teacher';

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.homework(),
      skeletonRows: 4,
      builder: (res) {
        final list = (res['data'] ?? res['homework'] ?? res['homeworks'] ?? []) as List;
        final pending = list.where((h) => (h['is_submitted'] ?? h['submitted'] ?? false) != true).length;
        final done    = list.length - pending;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header
            Row(children: [
              const Expanded(child: VSSectionLabel(label: 'Homework')),
              if (_isTeacher)
                GestureDetector(
                  onTap: () => _showAssignSheet(context, client),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: VSColors.blue.withOpacity(0.13),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: VSColors.blue.withOpacity(0.2)),
                    ),
                    child: Text('+ Assign', style: GoogleFonts.outfit(
                      fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.blue,
                    )),
                  ),
                ),
            ]),

            // Student summary
            if (!_isTeacher) ...[
              VSCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(children: [
                  _HwStat('Pending', pending, VSColors.orange),
                  Container(width: 1, height: 40, color: VSColors.border,
                    margin: const EdgeInsets.symmetric(horizontal: 16)),
                  _HwStat('Done', done + _localDone.length, VSColors.green),
                  Container(width: 1, height: 40, color: VSColors.border,
                    margin: const EdgeInsets.symmetric(horizontal: 16)),
                  _HwStat('Total', list.length, VSColors.teal),
                ]),
              ),
              const SizedBox(height: 20),
            ],

            const VSSectionLabel(label: 'Assignments'),
            if (list.isEmpty)
              const VSEmptyState(
                icon: Icons.assignment_outlined,
                title: 'No homework',
                subtitle: 'Assignments will appear here',
              )
            else
              ...list.asMap().entries.map((e) {
                final i  = e.key;
                final hw = e.value as Map;
                final id          = hw['id'];
                final subject     = (hw['subject_name'] ?? hw['subject'] ?? 'Subject').toString();
                final title       = (hw['title'] ?? hw['task'] ?? 'Homework').toString();
                final description = (hw['description'] ?? hw['instructions'] ?? '').toString();
                final due         = (hw['due_date'] ?? hw['deadline'] ?? '').toString();
                final submitted   = (hw['is_submitted'] ?? hw['submitted'] ?? false) == true;
                final submittedCt = hw['submitted_count'] ?? hw['submissions'] ?? 0;
                final totalSt     = hw['total_students']  ?? hw['total']       ?? 0;

                final localDone   = _localDone.contains(i);
                final isDone      = submitted || localDone;

                // color based on subject
                Color hwColor = VSColors.blue;
                if (subject.toLowerCase().contains('science'))  hwColor = VSColors.green;
                if (subject.toLowerCase().contains('english'))  hwColor = VSColors.orange;
                if (subject.toLowerCase().contains('nepali'))   hwColor = VSColors.teal;
                if (subject.toLowerCase().contains('social'))   hwColor = VSColors.purple;
                if (subject.toLowerCase().contains('computer')) hwColor = VSColors.red;

                return GestureDetector(
                  onTap: id != null ? () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => HomeworkDetailScreen(hwId: id as int, title: title),
                    ));
                  } : null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: VSCard(
                      padding: const EdgeInsets.all(14),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(
                              color: hwColor.withOpacity(0.13),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(child: Text('📝', style: const TextStyle(fontSize: 18))),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(subject, style: GoogleFonts.outfit(
                              fontSize: 12, color: VSColors.muted,
                            )),
                            Text(title, style: GoogleFonts.outfit(
                              fontSize: 13, fontWeight: FontWeight.w700,
                              color: isDone ? VSColors.muted : VSColors.text,
                              decoration: isDone ? TextDecoration.lineThrough : null,
                            )),
                          ])),
                          if (!_isTeacher)
                            GestureDetector(
                              onTap: () => setState(() {
                                if (localDone) _localDone.remove(i); else _localDone.add(i);
                              }),
                              child: Container(
                                width: 26, height: 26,
                                decoration: BoxDecoration(
                                  color: isDone ? VSColors.green.withOpacity(0.2) : VSColors.card,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isDone ? VSColors.green : VSColors.border, width: 2,
                                  ),
                                ),
                                child: isDone
                                    ? const Icon(Icons.check, size: 14, color: VSColors.green)
                                    : null,
                              ),
                            ),
                          if (_isTeacher)
                            VSPill(label: '$submittedCt/$totalSt submitted', color: hwColor),
                        ]),
                        if (description.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            description.length > 100 ? '${description.substring(0, 100)}…' : description,
                            style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub, height: 1.5),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Row(children: [
                          if (due.isNotEmpty) ...[
                            const Icon(Icons.calendar_today_outlined, size: 11, color: VSColors.muted),
                            const SizedBox(width: 4),
                            Text('Due: $due', style: GoogleFonts.outfit(
                              fontSize: 11, color: VSColors.muted,
                            )),
                          ],
                          const Spacer(),
                          VSPill(
                            label: isDone ? 'Done' : 'Pending',
                            color: isDone ? VSColors.green : VSColors.orange,
                          ),
                        ]),
                      ]),
                    ),
                  ),
                );
              }),
          ]),
        );
      },
    );
  }

  void _showAssignSheet(BuildContext context, dynamic client) {
    final subjectCtrl = TextEditingController();
    final titleCtrl   = TextEditingController();
    final descCtrl    = TextEditingController();
    final dueDateCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Assign Homework', style: GoogleFonts.outfit(
            fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text,
          )),
          const SizedBox(height: 16),
          _SheetField('Subject',   subjectCtrl),
          const SizedBox(height: 10),
          _SheetField('Title / Task', titleCtrl),
          const SizedBox(height: 10),
          _SheetField('Description', descCtrl, maxLines: 3),
          const SizedBox(height: 10),
          _SheetField('Due Date', dueDateCtrl),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: VSColors.blue,
                padding: const EdgeInsets.symmetric(vertical: 13),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Assign Homework', style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700, color: Colors.white,
              )),
            ),
          ),
        ]),
      ),
    );
  }
}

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

class _SheetField extends StatelessWidget {
  const _SheetField(this.hint, this.controller, {this.maxLines = 1});
  final String hint;
  final TextEditingController controller;
  final int maxLines;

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
