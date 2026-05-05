import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_stat_box.dart';

class StudentDetailScreen extends StatelessWidget {
  const StudentDetailScreen({Key? key, required this.studentId, this.studentName}) : super(key: key);
  final int studentId;
  final String? studentName;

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
        title: Text(studentName ?? 'Student', style: GoogleFonts.outfit(
          fontSize: 16, fontWeight: FontWeight.w700, color: VSColors.text,
        )),
        centerTitle: false,
      ),
      body: VSFutureScreen<Map<String, dynamic>>(
        future: () => client.studentDetail(studentId),
        skeletonRows: 5,
        builder: (res) {
          final s = (res['data'] ?? res) as Map<String, dynamic>;
          return _StudentBody(student: s);
        },
      ),
    );
  }
}

class _StudentBody extends StatefulWidget {
  const _StudentBody({required this.student});
  final Map<String, dynamic> student;

  @override
  State<_StudentBody> createState() => _StudentBodyState();
}

class _StudentBodyState extends State<_StudentBody> with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s        = widget.student;
    final name     = s['name'] ?? 'Student';
    final admNo    = s['admission_number'] ?? '';
    final cls      = s['class_name'] ?? s['class'] ?? '';
    final section  = s['section_name'] ?? s['section'] ?? '';
    final avatar   = s['avatar'] ?? '';
    final gender   = s['gender'] ?? '';
    final dob      = s['date_of_birth'] ?? '';
    final mobile   = s['mobile_number'] ?? s['guardian_mobile'] ?? '';
    final email    = s['email'] ?? '';
    final address  = s['current_address'] ?? '';
    final initials = name.toString().length >= 2
        ? name.toString().substring(0, 2).toUpperCase()
        : name.toString().toUpperCase();

    // Attendance & fee summaries (may or may not be present depending on API)
    final attPct   = s['attendance_percentage'] ?? s['attendance'] ?? '--';
    final feePaid  = s['fee_paid'] ?? s['fees_paid'] ?? '--';
    final feeDue   = s['fee_due'] ?? s['fees_due'] ?? '--';

    return Column(children: [
      // ── Profile header ──────────────────────────────────────────
      Container(
        color: VSColors.surface,
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Row(children: [
          // Avatar
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: VSColors.tealBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: VSColors.teal.withOpacity(0.3), width: 2),
            ),
            child: avatar.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(avatar, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Center(child: Text(initials,
                            style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.teal)))),
                  )
                : Center(child: Text(initials,
                    style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.teal))),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name.toString(), style: GoogleFonts.outfit(
                fontSize: 17, fontWeight: FontWeight.w800, color: VSColors.text,
              )),
              const SizedBox(height: 3),
              if (admNo.isNotEmpty)
                Text('Adm# $admNo', style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub)),
              const SizedBox(height: 4),
              Row(children: [
                if (cls.isNotEmpty) VSPill(label: cls.toString(), color: VSColors.teal),
                if (section.isNotEmpty) ...[
                  const SizedBox(width: 6),
                  VSPill(label: section.toString(), color: VSColors.blue),
                ],
              ]),
            ]),
          ),
        ]),
      ),

      // ── Quick stats ─────────────────────────────────────────────
      Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          Expanded(child: VSStatBox(label: 'Attendance', value: attPct.toString(), color: VSColors.green, icon: Icons.checklist_outlined)),
          const SizedBox(width: 10),
          Expanded(child: VSStatBox(label: 'Fee Paid', value: feePaid.toString(), color: VSColors.teal, icon: Icons.check_circle_outline)),
          const SizedBox(width: 10),
          Expanded(child: VSStatBox(label: 'Fee Due', value: feeDue.toString(), color: VSColors.orange, icon: Icons.warning_amber_outlined)),
        ]),
      ),

      // ── Tabs ────────────────────────────────────────────────────
      Container(
        decoration: BoxDecoration(
          color: VSColors.surface,
          border: Border(bottom: BorderSide(color: VSColors.border)),
        ),
        child: TabBar(
          controller: _tab,
          labelStyle: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
          unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
          labelColor: VSColors.teal,
          unselectedLabelColor: VSColors.muted,
          indicatorColor: VSColors.teal,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: const [
            Tab(text: 'Info'),
            Tab(text: 'Attendance'),
            Tab(text: 'Fees'),
          ],
        ),
      ),

      Expanded(
        child: TabBarView(
          controller: _tab,
          children: [
            // Info tab
            ListView(
              padding: const EdgeInsets.all(16),
              children: [
                _infoRow('Gender', gender),
                _infoRow('Date of Birth', dob),
                _infoRow('Mobile', mobile),
                _infoRow('Email', email),
                _infoRow('Address', address),
              ],
            ),
            // Attendance tab (placeholder)
            const Center(child: VSEmptyState(
              icon: Icons.checklist_outlined,
              title: 'Attendance records',
              subtitle: 'Detailed monthly view coming soon',
            )),
            // Fees tab (placeholder)
            const Center(child: VSEmptyState(
              icon: Icons.receipt_outlined,
              title: 'Fee records',
              subtitle: 'Full fee breakdown coming soon',
            )),
          ],
        ),
      ),
    ]);
  }

  Widget _infoRow(String label, dynamic value) {
    if (value == null || value.toString().isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: VSColors.border.withOpacity(0.5))),
      ),
      child: Row(children: [
        SizedBox(width: 110, child: Text(label, style: GoogleFonts.outfit(
          fontSize: 12, color: VSColors.muted, fontWeight: FontWeight.w500,
        ))),
        Expanded(child: Text(value.toString(), style: GoogleFonts.outfit(
          fontSize: 13, color: VSColors.text, fontWeight: FontWeight.w600,
        ))),
      ]),
    );
  }
}
