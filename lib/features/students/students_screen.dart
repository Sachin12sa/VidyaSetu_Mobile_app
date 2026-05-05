import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';
import 'student_detail_screen.dart';

class StudentsScreen extends StatefulWidget {
  const StudentsScreen({Key? key}) : super(key: key);

  @override
  State<StudentsScreen> createState() => _StudentsScreenState();
}

class _StudentsScreenState extends State<StudentsScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const VSSectionLabel(label: 'STUDENTS'),
          const SizedBox(height: 12),
          // Search bar
          Container(
            decoration: BoxDecoration(
              color: VSColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VSColors.border),
            ),
            child: Row(children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(Icons.search_rounded, color: VSColors.muted, size: 18),
              ),
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.toLowerCase()),
                  style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
                  decoration: InputDecoration(
                    hintText: 'Search by name or admission no.',
                    hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (_query.isNotEmpty)
                GestureDetector(
                  onTap: () { _searchCtrl.clear(); setState(() => _query = ''); },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.close_rounded, color: VSColors.muted, size: 16),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 16),
        ]),
      ),
      VSFutureScreen<Map<String, dynamic>>(
        future: () => client.students(),
        skeletonRows: 8,
        builder: (res) {
          final all = (res['data'] ?? []) as List;
          final filtered = _query.isEmpty
              ? all
              : all.where((s) {
                  final name  = (s['name'] ?? '').toString().toLowerCase();
                  final admNo = (s['admission_number'] ?? '').toString().toLowerCase();
                  return name.contains(_query) || admNo.contains(_query);
                }).toList();

          if (filtered.isEmpty) {
            return const VSEmptyState(
              icon: Icons.people_outline,
              title: 'No students found',
              subtitle: 'Try a different search term',
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${filtered.length} students', style: GoogleFonts.outfit(
                  fontSize: 11, color: VSColors.muted,
                )),
                const SizedBox(height: 8),
                ...filtered.map((s) => _StudentRow(student: s)),
              ],
            ),
          );
        },
      ),
    ]);
  }
}

class _StudentRow extends StatelessWidget {
  const _StudentRow({required this.student});
  final dynamic student;

  @override
  Widget build(BuildContext context) {
    final name    = student['name'] ?? 'Student';
    final admNo   = student['admission_number'] ?? '';
    final cls     = student['class_name'] ?? student['class'] ?? '';
    final section = student['section_name'] ?? student['section'] ?? '';
    final avatar  = student['avatar'] ?? '';
    final initials= (name.toString().length >= 2)
        ? name.toString().substring(0, 2).toUpperCase()
        : name.toString().toUpperCase();

    return GestureDetector(
      onTap: () {
        final id = student['id'];
        if (id != null) {
          Navigator.push(context, MaterialPageRoute(
            builder: (_) => StudentDetailScreen(studentId: id as int, studentName: name.toString()),
          ));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VSColors.border),
        ),
        child: Row(children: [
          // Avatar
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: VSColors.tealBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: avatar.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(avatar, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(
                          child: Text(initials, style: GoogleFonts.outfit(
                            fontSize: 14, fontWeight: FontWeight.w800, color: VSColors.teal,
                          )),
                        )),
                  )
                : Center(child: Text(initials, style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w800, color: VSColors.teal,
                  ))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.toString(), style: GoogleFonts.outfit(
                fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
              )),
              Text(
                [if (admNo.isNotEmpty) admNo.toString(), if (cls.isNotEmpty) '$cls${section.isNotEmpty ? ' · $section' : ''}'].join(' · '),
                style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
              ),
            ]),
          ),
          const Icon(Icons.chevron_right_rounded, color: VSColors.muted, size: 18),
        ]),
      ),
    );
  }
}
