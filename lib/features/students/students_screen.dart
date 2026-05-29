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
  String _query        = '';
  int    _refreshKey   = 0;

  // Filter state
  int? _selectedClassId;
  int? _selectedSectionId;
  List _classList = [];   // [{id, name, sections:[{id, name}]}]
  bool _classesLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadClasses();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadClasses() async {
    try {
      final res   = await VSScope.of(context).client.classesList();
      final data  = (res['data'] ?? {}) as Map<String, dynamic>;
      final list  = (data['classes'] ?? []) as List;
      if (mounted) setState(() { _classList = list; _classesLoaded = true; });
    } catch (_) {
      if (mounted) setState(() => _classesLoaded = true);
    }
  }

  List get _sectionsForClass {
    if (_selectedClassId == null) return [];
    final cls = _classList.firstWhere(
      (c) => c['id'] == _selectedClassId, orElse: () => null);
    return cls != null ? (cls['sections'] ?? []) as List : [];
  }

  void _selectClass(int? id) {
    setState(() {
      _selectedClassId   = id;
      _selectedSectionId = null;   // reset section when class changes
      _refreshKey++;
    });
  }

  void _selectSection(int? id) {
    setState(() {
      _selectedSectionId = id;
      _refreshKey++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final client  = VSScope.of(context).client;
    final sections = _sectionsForClass;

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
                  onChanged: (v) => setState(() {
                    _query = v.toLowerCase();
                    _refreshKey++;
                  }),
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
                  onTap: () {
                    _searchCtrl.clear();
                    setState(() { _query = ''; _refreshKey++; });
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Icon(Icons.close_rounded, color: VSColors.muted, size: 16),
                  ),
                ),
            ]),
          ),

          // ── Class filter chips ───────────────────────────────────────
          if (_classesLoaded && _classList.isNotEmpty) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 32,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _classList.length + 1,   // +1 for "All" chip
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  if (i == 0) {
                    // "All" chip
                    final active = _selectedClassId == null;
                    return _FilterChip(
                      label: 'All',
                      active: active,
                      color: VSColors.teal,
                      onTap: () => _selectClass(null),
                    );
                  }
                  final cls    = _classList[i - 1];
                  final id     = cls['id'] as int;
                  final active = _selectedClassId == id;
                  return _FilterChip(
                    label: cls['name'].toString(),
                    active: active,
                    color: VSColors.blue,
                    onTap: () => _selectClass(active ? null : id),
                  );
                },
              ),
            ),

            // ── Section sub-chips (show only when a class is selected) ──
            if (sections.isNotEmpty) ...[
              const SizedBox(height: 6),
              SizedBox(
                height: 28,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: sections.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 5),
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return _FilterChip(
                        label: 'All Sections',
                        active: _selectedSectionId == null,
                        color: VSColors.teal,
                        small: true,
                        onTap: () => _selectSection(null),
                      );
                    }
                    final sec    = sections[i - 1];
                    final id     = sec['id'] as int;
                    final active = _selectedSectionId == id;
                    return _FilterChip(
                      label: sec['name'].toString(),
                      active: active,
                      color: VSColors.orange,
                      small: true,
                      onTap: () => _selectSection(active ? null : id),
                    );
                  },
                ),
              ),
            ],
          ],

          const SizedBox(height: 12),
        ]),
      ),

      // ── Student list ────────────────────────────────────────────────
      VSFutureScreen<Map<String, dynamic>>(
        key: ValueKey(_refreshKey),
        future: () => client.students(
          classId:   _selectedClassId,
          sectionId: _selectedSectionId,
          name:      _query.isEmpty ? null : _query,
        ),
        skeletonRows: 8,
        builder: (res) {
          // Backend returns paginator: { data: { data: [...students...], total: N } }
          final rawData = res['data'];
          final all = (rawData is List
              ? rawData
              : (rawData is Map
                  ? (rawData['data'] ?? rawData['students'] ?? [])
                  : [])) as List;

          // Client-side text filter only when no server-side name filter is active
          // (server handles it when _query is passed as query param)
          if (all.isEmpty) {
            return VSEmptyState(
              icon: Icons.people_outline,
              title: _selectedClassId != null ? 'No students in this class' : 'No students found',
              subtitle: _query.isNotEmpty
                  ? 'Try a different name'
                  : 'Students will appear here once enrolled',
            );
          }

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Text('${all.length} students', style: GoogleFonts.outfit(
                    fontSize: 11, color: VSColors.muted,
                  )),
                  if (_selectedClassId != null) ...[
                    const SizedBox(width: 6),
                    GestureDetector(
                      onTap: () => _selectClass(null),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: VSColors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: VSColors.blue.withValues(alpha: 0.2)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Text('Clear filter', style: GoogleFonts.outfit(
                            fontSize: 10, color: VSColors.blue,
                          )),
                          const SizedBox(width: 2),
                          const Icon(Icons.close_rounded, size: 10, color: VSColors.blue),
                        ]),
                      ),
                    ),
                  ],
                ]),
                const SizedBox(height: 8),
                ...all.map((s) => _StudentRow(student: s)),
              ],
            ),
          );
        },
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Filter chip widget
// ─────────────────────────────────────────────────────────────────────────────

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
    this.small = false,
  });
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;
  final bool small;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: EdgeInsets.symmetric(
        horizontal: small ? 10 : 13,
        vertical:   small ? 4  : 6,
      ),
      decoration: BoxDecoration(
        color: active ? color.withValues(alpha: 0.12) : VSColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? color.withValues(alpha: 0.4) : VSColors.border,
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.outfit(
          fontSize: small ? 10.5 : 11.5,
          fontWeight: active ? FontWeight.w700 : FontWeight.w400,
          color: active ? color : VSColors.muted,
        ),
      ),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Student row
// ─────────────────────────────────────────────────────────────────────────────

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
    final initials = (name.toString().length >= 2)
        ? name.toString().substring(0, 2).toUpperCase()
        : name.toString().toUpperCase();

    return GestureDetector(
      onTap: () {
        final id = student['id'];
        if (id != null) {
          VSScope.push(context, StudentDetailScreen(
            studentId: id as int, studentName: name.toString()));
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
                    child: Image.network(avatar.toString(), fit: BoxFit.cover,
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
                [
                  if (admNo.isNotEmpty) admNo.toString(),
                  if (cls.isNotEmpty) '$cls${section.isNotEmpty ? ' · $section' : ''}',
                ].join(' · '),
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
