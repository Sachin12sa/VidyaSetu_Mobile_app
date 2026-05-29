import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';

/// Higher Education overview screen — faculties, programs, batches, enrollments.
/// Accessible to: Admin (user_type=1), Principal/Vice-Principal.
class HigherEdScreen extends StatefulWidget {
  const HigherEdScreen({Key? key}) : super(key: key);

  @override
  State<HigherEdScreen> createState() => _HigherEdScreenState();
}

class _HigherEdScreenState extends State<HigherEdScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const VSSectionLabel(label: 'HIGHER EDUCATION'),
          const SizedBox(height: 10),
          // Tab bar
          Container(
            decoration: BoxDecoration(
              color: VSColors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VSColors.border),
            ),
            child: TabBar(
              controller: _tab,
              indicator: BoxDecoration(
                color: VSColors.violet.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.violet.withValues(alpha: 0.4)),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: VSColors.violet,
              unselectedLabelColor: VSColors.muted,
              labelStyle: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
              unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
              tabs: const [
                Tab(text: 'Overview'),
                Tab(text: 'Enrollments'),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ]),
      ),
      Expanded(
        child: TabBarView(
          controller: _tab,
          children: [
            _OverviewTab(),
            _EnrollmentsTab(),
          ],
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Overview tab — faculties + programs + batches
// ─────────────────────────────────────────────────────────────────────────────

class _OverviewTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => VSScope.of(context).client.higherEdOverview(),
      skeletonRows: 6,
      builder: (res) {
        final data     = (res['data'] ?? res) as Map<String, dynamic>;
        final faculties = (data['faculties']      ?? []) as List;
        final programs  = (data['programs']       ?? []) as List;
        final batches   = (data['active_batches'] ?? []) as List;
        final totalEnroll  = data['total_enrollments']  ?? 0;
        final activeEnroll = data['active_enrollments'] ?? 0;

        if (faculties.isEmpty && programs.isEmpty) {
          return const VSEmptyState(
            icon: Icons.school_outlined,
            title: 'No higher education data',
            subtitle: 'Programs and faculties will appear here once added',
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            // ── Enrollment summary ────────────────────────────────
            Row(children: [
              Expanded(child: _SummaryChip(
                label: 'Total Enrolled',
                value: '$totalEnroll',
                icon: Icons.people_outline,
                color: VSColors.violet,
              )),
              const SizedBox(width: 10),
              Expanded(child: _SummaryChip(
                label: 'Active Students',
                value: '$activeEnroll',
                icon: Icons.school_outlined,
                color: VSColors.teal,
              )),
            ]),
            const SizedBox(height: 20),

            // ── Faculties ─────────────────────────────────────────
            if (faculties.isNotEmpty) ...[
              const VSSectionLabel(label: 'Faculties'),
              ...faculties.map((f) {
                final name  = (f['name'] ?? '').toString();
                final desc  = (f['description'] ?? '').toString();
                final count = (f['programs_count'] is int
                    ? f['programs_count']
                    : int.tryParse(f['programs_count'].toString()) ?? 0) as int;
                final initials = name.isNotEmpty
                    ? name.trim().split(' ').take(2)
                        .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase()
                    : '?';
                return _InfoCard(
                  initials: initials,
                  title: name,
                  subtitle: desc.isNotEmpty ? desc : '$count program${count != 1 ? 's' : ''}',
                  badge: '$count programs',
                  color: VSColors.violet,
                );
              }),
              const SizedBox(height: 10),
            ],

            // ── Programs ──────────────────────────────────────────
            if (programs.isNotEmpty) ...[
              const VSSectionLabel(label: 'Programs'),
              ...programs.map((p) {
                final name    = (p['name'] ?? '').toString();
                final code    = (p['code'] ?? '').toString();
                final degree  = (p['degree_level'] ?? '').toString();
                final faculty = (p['faculty_name'] ?? '').toString();
                final system  = (p['academic_system'] ?? '').toString();
                final duration= (p['duration_years'] ?? '').toString();
                return _ProgramCard(
                  name: name,
                  code: code,
                  degree: degree,
                  faculty: faculty,
                  system: system,
                  duration: duration,
                );
              }),
              const SizedBox(height: 10),
            ],

            // ── Active Batches ────────────────────────────────────
            if (batches.isNotEmpty) ...[
              const VSSectionLabel(label: 'Active Batches'),
              ...batches.map((b) {
                final batchName  = (b['batch_name'] ?? '').toString();
                final progName   = (b['program_name'] ?? '').toString();
                final progCode   = (b['program_code'] ?? '').toString();
                final startYear  = (b['start_year'] ?? '').toString();
                final endYear    = (b['end_year'] ?? '').toString();
                return _BatchCard(
                  batchName:  batchName.isNotEmpty ? batchName : '$startYear–$endYear',
                  programName: progName,
                  programCode: progCode,
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Enrollments tab
// ─────────────────────────────────────────────────────────────────────────────

class _EnrollmentsTab extends StatefulWidget {
  @override
  State<_EnrollmentsTab> createState() => _EnrollmentsTabState();
}

class _EnrollmentsTabState extends State<_EnrollmentsTab> {
  final _searchCtrl = TextEditingController();
  String _search    = '';
  int    _refreshKey = 0;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Search bar
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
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
                  _search = v;
                  _refreshKey++;
                }),
                style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
                decoration: InputDecoration(
                  hintText: 'Search student name…',
                  hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 12),
                ),
              ),
            ),
            if (_search.isNotEmpty)
              GestureDetector(
                onTap: () => setState(() { _searchCtrl.clear(); _search = ''; _refreshKey++; }),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 12),
                  child: Icon(Icons.close_rounded, color: VSColors.muted, size: 16),
                ),
              ),
          ]),
        ),
      ),

      Expanded(
        child: VSFutureScreen<Map<String, dynamic>>(
          key: ValueKey(_refreshKey),
          future: () => VSScope.of(context).client.higherEdEnrollments(
            search: _search.isEmpty ? null : _search,
          ),
          skeletonRows: 8,
          builder: (res) {
            final data  = (res['data'] ?? res) as Map<String, dynamic>;
            final list  = (data['enrollments'] ?? data['data'] ?? []) as List;
            final total = data['total'] ?? list.length;

            if (list.isEmpty) {
              return VSEmptyState(
                icon: Icons.school_outlined,
                title: 'No enrollments found',
                subtitle: _search.isNotEmpty ? 'Try a different name' : 'Student enrollments will appear here',
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              itemCount: list.length + 1,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('$total enrollments',
                        style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
                  );
                }
                final e = list[i - 1] as Map;
                return _EnrollmentRow(enrollment: e);
              },
            );
          },
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Widgets
// ─────────────────────────────────────────────────────────────────────────────

class _SummaryChip extends StatelessWidget {
  const _SummaryChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label, value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: color.withValues(alpha: 0.2)),
    ),
    child: Row(children: [
      Icon(icon, size: 20, color: color),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: GoogleFonts.outfit(
          fontSize: 20, fontWeight: FontWeight.w900, color: color,
        )),
        Text(label, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
      ]),
    ]),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.initials,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.color,
  });
  final String initials, title, subtitle, badge;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: VSColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: VSColors.border),
    ),
    child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
        ),
        alignment: Alignment.center,
        child: Text(initials, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w800, color: color,
        )),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
        if (subtitle.isNotEmpty)
          Text(subtitle, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
      ])),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(badge, style: GoogleFonts.outfit(
          fontSize: 10, fontWeight: FontWeight.w700, color: color,
        )),
      ),
    ]),
  );
}

class _ProgramCard extends StatelessWidget {
  const _ProgramCard({
    required this.name,
    required this.code,
    required this.degree,
    required this.faculty,
    required this.system,
    required this.duration,
  });
  final String name, code, degree, faculty, system, duration;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: VSColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: VSColors.border),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(name, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
        ))),
        if (code.isNotEmpty)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            decoration: BoxDecoration(
              color: VSColors.blue.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(code, style: GoogleFonts.outfit(
              fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.blue,
            )),
          ),
      ]),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 4, children: [
        if (degree.isNotEmpty)   _MiniPill(degree, VSColors.violet),
        if (faculty.isNotEmpty)  _MiniPill(faculty, VSColors.sub),
        if (system.isNotEmpty)   _MiniPill(system, VSColors.teal),
        if (duration.isNotEmpty) _MiniPill('$duration yr', VSColors.orange),
      ]),
    ]),
  );
}

class _BatchCard extends StatelessWidget {
  const _BatchCard({
    required this.batchName,
    required this.programName,
    required this.programCode,
  });
  final String batchName, programName, programCode;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: VSColors.card,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: VSColors.border),
    ),
    child: Row(children: [
      Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: VSColors.teal.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.calendar_today_outlined, size: 16, color: VSColors.teal),
      ),
      const SizedBox(width: 12),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(batchName, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
        if (programName.isNotEmpty)
          Text(
            [programName, if (programCode.isNotEmpty) programCode].join(' · '),
            style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
          ),
      ])),
      const Icon(Icons.circle, size: 8, color: VSColors.green),
    ]),
  );
}

class _EnrollmentRow extends StatelessWidget {
  const _EnrollmentRow({required this.enrollment});
  final Map enrollment;

  @override
  Widget build(BuildContext context) {
    final name     = (enrollment['student_name'] ?? 'Student').toString().trim();
    final progName = (enrollment['program_name']   ?? '').toString();
    final batch    = (enrollment['batch_name']     ?? '').toString();
    final degree   = (enrollment['degree_level']   ?? '').toString();
    final section  = (enrollment['section_name']   ?? '').toString();
    final status   = (enrollment['status']         ?? 'enrolled').toString();
    final enrNo    = (enrollment['enrollment_number'] ?? '').toString();

    final initials = name.isNotEmpty
        ? name.trim().split(' ').take(2).map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase()
        : '?';

    final statusColor = status == 'enrolled' ? VSColors.green
        : status == 'graduated' ? VSColors.blue
        : VSColors.muted;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: VSColors.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: VSColors.border),
      ),
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: VSColors.violet.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          alignment: Alignment.center,
          child: Text(initials, style: GoogleFonts.outfit(
            fontSize: 13, fontWeight: FontWeight.w800, color: VSColors.violet,
          )),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: GoogleFonts.outfit(
            fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
          )),
          Text(
            [
              if (progName.isNotEmpty) progName,
              if (batch.isNotEmpty) batch,
              if (section.isNotEmpty) section,
            ].join(' · '),
            style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
          ),
          if (enrNo.isNotEmpty || degree.isNotEmpty)
            Text(
              [if (enrNo.isNotEmpty) enrNo, if (degree.isNotEmpty) degree].join(' · '),
              style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted),
            ),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(status, style: GoogleFonts.outfit(
            fontSize: 10, fontWeight: FontWeight.w700, color: statusColor,
          )),
        ),
      ]),
    );
  }
}

class _MiniPill extends StatelessWidget {
  const _MiniPill(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(99),
    ),
    child: Text(label, style: GoogleFonts.outfit(
      fontSize: 10, fontWeight: FontWeight.w600, color: color,
    )),
  );
}
