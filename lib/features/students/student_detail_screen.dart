import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/api/api_client.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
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
          return _StudentBody(student: s, client: client, studentId: studentId);
        },
      ),
    );
  }
}

class _StudentBody extends StatefulWidget {
  const _StudentBody({required this.student, required this.client, required this.studentId});
  final Map<String, dynamic> student;
  final ApiClient client;
  final int studentId;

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
              border: Border.all(color: VSColors.teal.withValues(alpha: 0.3), width: 2),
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
          VSStatBox(label: 'Attendance', value: attPct.toString(), color: VSColors.green, icon: Icons.checklist_outlined),
          const SizedBox(width: 10),
          VSStatBox(label: 'Fee Paid', value: feePaid.toString(), color: VSColors.teal, icon: Icons.check_circle_outline),
          const SizedBox(width: 10),
          VSStatBox(label: 'Fee Due', value: feeDue.toString(), color: VSColors.orange, icon: Icons.warning_amber_outlined),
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
            // Attendance tab
            _AttendanceTab(client: widget.client, studentId: widget.studentId),
            // Fees tab
            _FeesTab(client: widget.client, studentId: widget.studentId),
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
        border: Border(bottom: BorderSide(color: VSColors.border.withValues(alpha: 0.5))),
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

// ── Attendance tab ────────────────────────────────────────────────────────────
class _AttendanceTab extends StatefulWidget {
  const _AttendanceTab({required this.client, required this.studentId});
  final ApiClient client;
  final int studentId;

  @override
  State<_AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<_AttendanceTab> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.client.studentAttendance(widget.studentId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: VSColors.teal, strokeWidth: 2));
        }
        if (snap.hasError || snap.data == null) {
          return Center(child: Text('Could not load attendance',
            style: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13)));
        }
        final raw = snap.data!;
        final data    = (raw['data'] ?? raw) as Map<String, dynamic>;
        final summary = (data['summary'] ?? data) as Map<String, dynamic>;
        final rawPct  = summary['attendance_percentage'] ?? summary['percentage'] ?? 0;
        final pct     = (rawPct is num) ? rawPct.toInt() : int.tryParse(rawPct.toString()) ?? 0;
        final present = summary['present_days'] ?? summary['present'] ?? 0;
        final absent  = summary['absent_days']  ?? summary['absent']  ?? 0;
        final total   = summary['total_days']   ?? summary['total']   ?? 0;
        final calDays = (data['calendar'] ?? data['days'] ?? []) as List;

        Color pctColor(int p) {
          if (p >= 80) return VSColors.green;
          if (p >= 60) return VSColors.orange;
          return VSColors.red;
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            VSCard(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('$pct%', style: GoogleFonts.outfit(
                      fontSize: 32, fontWeight: FontWeight.w900, color: pctColor(pct),
                    )),
                    Text('Attendance this month', style: GoogleFonts.outfit(
                      fontSize: 11, color: VSColors.muted,
                    )),
                  ])),
                  Column(children: [
                    Text('$present', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.green)),
                    Text('Present', style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
                  ]),
                  const SizedBox(width: 14),
                  Column(children: [
                    Text('$absent', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.red)),
                    Text('Absent', style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
                  ]),
                ]),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: (total is num && total > 0)
                        ? (present is num ? present.toDouble() : 0) / total.toDouble()
                        : 0,
                    backgroundColor: VSColors.red.withValues(alpha: 0.15),
                    valueColor: AlwaysStoppedAnimation(pctColor(pct)),
                    minHeight: 6,
                  ),
                ),
              ]),
            ),
            if (calDays.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('DAILY CALENDAR', style: GoogleFonts.outfit(
                fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.sub, letterSpacing: 0.8,
              )),
              const SizedBox(height: 8),
              VSCard(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 5, runSpacing: 5,
                  children: calDays.map((d) {
                    final day    = d['day'] ?? d['date'] ?? '?';
                    final status = (d['status'] ?? '').toString().toLowerCase();
                    Color bg, fg;
                    if (status == 'present' || status == 'p') {
                      bg = VSColors.green.withValues(alpha: 0.15); fg = VSColors.green;
                    } else if (status == 'absent' || status == 'a') {
                      bg = VSColors.red.withValues(alpha: 0.15); fg = VSColors.red;
                    } else if (status == 'holiday' || status == 'h') {
                      bg = VSColors.blue.withValues(alpha: 0.15); fg = VSColors.blue;
                    } else {
                      bg = VSColors.muted.withValues(alpha: 0.08); fg = VSColors.muted;
                    }
                    return Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(7)),
                      alignment: Alignment.center,
                      child: Text(day.toString(), style: GoogleFonts.outfit(
                        fontSize: 10, fontWeight: FontWeight.w700, color: fg,
                      )),
                    );
                  }).toList(),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

// ── Fees tab ──────────────────────────────────────────────────────────────────
class _FeesTab extends StatefulWidget {
  const _FeesTab({required this.client, required this.studentId});
  final ApiClient client;
  final int studentId;

  @override
  State<_FeesTab> createState() => _FeesTabState();
}

class _FeesTabState extends State<_FeesTab> {
  late Future<Map<String, dynamic>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.client.studentFeeDetail(widget.studentId);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _future,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: VSColors.teal, strokeWidth: 2));
        }
        if (snap.hasError || snap.data == null) {
          return Center(child: Text('Could not load fee data',
            style: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13)));
        }
        final raw  = snap.data!;
        final data = (raw['data'] ?? raw) as Map<String, dynamic>;
        final summary = (data['summary'] ?? data) as Map<String, dynamic>;
        final total    = summary['total_fee']   ?? summary['total']   ?? 0;
        final paid     = summary['paid_amount']  ?? summary['paid']    ?? 0;
        final due      = summary['due_amount']   ?? summary['due']     ?? 0;
        final invoices = (data['invoices'] ?? data['fees'] ?? data['records'] ?? []) as List;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Summary card
            VSCard(
              padding: const EdgeInsets.all(14),
              child: Row(children: [
                _FeeStat('Total',  total.toString(),  VSColors.teal),
                const SizedBox(width: 12),
                _FeeStat('Paid',   paid.toString(),   VSColors.green),
                const SizedBox(width: 12),
                _FeeStat('Due',    due.toString(),    due == 0 ? VSColors.muted : VSColors.orange),
              ]),
            ),
            if (invoices.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('FEE RECORDS', style: GoogleFonts.outfit(
                fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.sub, letterSpacing: 0.8,
              )),
              const SizedBox(height: 8),
              ...invoices.map((inv) {
                final head    = (inv['fee_head'] ?? inv['head'] ?? inv['title'] ?? 'Fee').toString();
                final amount  = (inv['amount'] ?? inv['total'] ?? 0).toString();
                final paidAmt = (inv['paid_amount'] ?? inv['paid'] ?? 0).toString();
                final status  = (inv['status'] ?? '').toString().toLowerCase();
                final isPaid  = status == 'paid' || status == 'cleared';
                final statusColor = isPaid ? VSColors.green : VSColors.orange;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(children: [
                      Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          isPaid ? Icons.check_circle_outline : Icons.pending_outlined,
                          size: 16, color: statusColor,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(head, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        )),
                        Text('Paid: $paidAmt / $amount', style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.muted,
                        )),
                      ])),
                      VSPill(label: isPaid ? 'Paid' : 'Due', color: statusColor),
                    ]),
                  ),
                );
              }),
            ],
          ],
        );
      },
    );
  }
}

class _FeeStat extends StatelessWidget {
  const _FeeStat(this.label, this.value, this.color);
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(children: [
      Text(value, style: GoogleFonts.outfit(
        fontSize: 18, fontWeight: FontWeight.w900, color: color,
      )),
      Text(label, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
    ]),
  );
}
