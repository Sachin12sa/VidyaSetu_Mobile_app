import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_quick_action.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../notices/notice_detail_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 6,
      builder: (res) {
        final d      = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats  = (d['stats'] ?? {}) as Map<String, dynamic>;
        final notices  = (d['recent_notices']  ?? []) as List;

        final totalStudents  = stats['total_students']  ?? 0;
        final totalTeachers  = stats['total_teachers']  ?? 0;
        final totalClasses   = stats['total_classes']   ?? 0;
        final totalParents   = stats['total_parents']   ?? 0;
        final totalSections  = stats['total_sections']  ?? 0;
        final totalAdmins    = stats['total_admins']    ?? 0;
        final monthlyCol     = stats['monthly_collection'] ?? 0;
        final pendingFees    = stats['pending_fees']    ?? 0;
        final session        = stats['academic_session'] ?? d['academic_session'] ?? '';

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome card ──────────────────────────────────────────
            VSGlowCard(
              color: VSColors.teal,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Admin Dashboard', style: GoogleFonts.outfit(
                  fontSize: 13, color: VSColors.sub,
                )),
                Text(user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  const VSPill(label: 'Admin', color: VSColors.red),
                  const SizedBox(width: 6),
                  if (session.toString().isNotEmpty)
                    VSPill(label: session.toString(), color: VSColors.blue),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── School overview grid ──────────────────────────────────
            const VSSectionLabel(label: 'School Overview'),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 2.2,
              children: [
                _StatCard(label: 'Students',  value: totalStudents.toString(),  icon: '👤', color: VSColors.teal),
                _StatCard(label: 'Employees', value: totalTeachers.toString(),  icon: '👥', color: VSColors.blue),
                _StatCard(label: 'Parents',   value: totalParents.toString(),   icon: '👨‍👩‍👧', color: VSColors.green),
                _StatCard(label: 'Classes',   value: totalClasses.toString(),   icon: '🏫', color: VSColors.orange),
                _StatCard(label: 'Sections',  value: totalSections.toString(),  icon: '📚', color: VSColors.yellow),
                _StatCard(label: 'Admins',    value: totalAdmins.toString(),    icon: '🛡', color: VSColors.red),
              ],
            ),
            const SizedBox(height: 20),

            // ── Fee Summary ───────────────────────────────────────────
            const VSSectionLabel(label: 'Fee Summary'),
            Row(children: [
              Expanded(
                child: _FeeChip(
                  label: 'Collected',
                  value: 'Rs. $monthlyCol',
                  color: VSColors.green,
                  icon: Icons.arrow_upward,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _FeeChip(
                  label: 'Pending',
                  value: 'Rs. $pendingFees',
                  color: VSColors.orange,
                  icon: Icons.pending_outlined,
                ),
              ),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: const [
                  VSQuickAction(icon: Icons.person_add_outlined,               label: 'Add Student',    color: VSColors.teal),
                  VSQuickAction(icon: Icons.people_outline,                    label: 'Add Employee',   color: VSColors.blue),
                  VSQuickAction(icon: Icons.checklist_outlined,                label: 'Attendance',     color: VSColors.green),
                  VSQuickAction(icon: Icons.account_balance_wallet_outlined,   label: 'Fee Collection', color: VSColors.orange),
                ]),
                const SizedBox(height: 14),
                Row(children: const [
                  VSQuickAction(icon: Icons.qr_code_scanner,                  label: 'QR Check-in',  color: VSColors.red),
                  VSQuickAction(icon: Icons.school_outlined,                   label: 'Classes',      color: VSColors.yellow),
                  VSQuickAction(icon: Icons.description_outlined,              label: 'Homework',     color: VSColors.teal),
                  VSQuickAction(icon: Icons.calendar_month_outlined,           label: 'Calendar',     color: VSColors.blue),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Recent Notices ────────────────────────────────────────
            const VSSectionLabel(label: 'Recent Notices'),
            if (notices.isEmpty)
              const VSEmptyState(
                icon: Icons.campaign_outlined,
                title: 'No notices',
                subtitle: 'Post a notice for your school',
              )
            else
              ...notices.take(3).map((n) {
                final title    = n['title'] ?? '';
                final date     = n['date'] ?? n['created_at'] ?? '';
                final category = n['category'] ?? n['type'] ?? 'General';
                final urgent   = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                final id       = n['id'];
                return GestureDetector(
                  onTap: id != null ? () {
                    Navigator.push(context, MaterialPageRoute(
                      builder: (_) => NoticeDetailScreen(noticeId: id as int, title: title.toString()),
                    ));
                  } : null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: VSCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: urgent ? VSColors.orangeBg : VSColors.tealBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(child: Text(urgent ? '⚠️' : '📢',
                            style: const TextStyle(fontSize: 16))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title.toString(), style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                          )),
                          Text('$date · $category', style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.sub,
                          )),
                        ])),
                        if (urgent) const VSPill(label: 'Urgent', color: VSColors.red),
                        const Icon(Icons.chevron_right, color: VSColors.muted, size: 16),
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
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon, required this.color});
  final String label, value, icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: VSColors.card,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: VSColors.border),
    ),
    child: Row(children: [
      Container(
        width: 40, height: 40,
        decoration: BoxDecoration(
          color: color.withOpacity(0.09),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(child: Text(icon, style: const TextStyle(fontSize: 18))),
      ),
      const SizedBox(width: 12),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: GoogleFonts.outfit(
          fontSize: 22, fontWeight: FontWeight.w800, color: color,
        )),
        Text(label, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
      ]),
    ]),
  );
}

class _FeeChip extends StatelessWidget {
  const _FeeChip({required this.label, required this.value, required this.color, required this.icon});
  final String label, value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: color.withOpacity(0.08),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: color.withOpacity(0.2)),
    ),
    child: Row(children: [
      Container(
        width: 36, height: 36,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: color, size: 18),
      ),
      const SizedBox(width: 10),
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(value, style: GoogleFonts.outfit(
          fontSize: 15, fontWeight: FontWeight.w800, color: color,
        )),
        Text(label, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
      ]),
    ]),
  );
}
