import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class ParentDashboard extends StatelessWidget {
  const ParentDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 4,
      builder: (res) {
        final d        = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats    = (d['stats'] ?? {}) as Map<String, dynamic>;
        final children = (d['children'] ?? stats['children'] ?? []) as List;
        final notices  = (d['recent_notices'] ?? []) as List;

        // Any child with pending fees
        final feeDueChild = children.firstWhere(
          (c) => (c['pending_fee_count'] ?? c['fee_due'] ?? 0) != 0 &&
                 (c['pending_fee_count'] ?? c['fee_due'] ?? 0) != '0',
          orElse: () => null,
        );

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: VSColors.green,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Parent Portal 👋', style: GoogleFonts.outfit(fontSize: 13, color: VSColors.sub)),
                Text(user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  VSPill(label: '${children.length} Child${children.length == 1 ? '' : 'ren'}', color: VSColors.green),
                  const SizedBox(width: 6),
                  const VSPill(label: 'Guardian', color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Children ──────────────────────────────────────────────
            const VSSectionLabel(label: 'Your Children'),
            if (children.isEmpty)
              const VSEmptyState(
                icon: Icons.people_outline,
                title: 'No children linked',
                subtitle: 'Contact your school to link your children',
              )
            else
              ...children.map((c) {
                final name      = (c['name']       ?? c['student_name'] ?? 'Child').toString();
                final className = (c['class_name'] ?? c['class']        ?? '').toString();
                final section   = (c['section']    ?? '').toString();
                final attPct    = c['attendance_percentage'] ?? c['attendance'] ?? 0;
                final feeDue    = (c['pending_fee_total']    ?? c['fee_pending'] ?? c['fee_due'] ?? 0) != 0 &&
                                  (c['pending_fee_total']    ?? c['fee_pending'] ?? c['fee_due'] ?? 0) != '0';
                final rollNo    = (c['roll_number'] ?? '').toString();

                final color = feeDue ? VSColors.orange : VSColors.teal;
                final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();
                final classLabel = [className, if (section.isNotEmpty) section].join('-');

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: VSCard(
                    child: Column(children: [
                      Row(children: [
                        Container(
                          width: 44, height: 44,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              color.withOpacity(0.2),
                              color.withOpacity(0.4),
                            ]),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          alignment: Alignment.center,
                          child: Text(initials, style: GoogleFonts.outfit(
                            fontSize: 15, fontWeight: FontWeight.w800, color: color,
                          )),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(name, style: GoogleFonts.outfit(
                            fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text,
                          )),
                          Text(
                            [if (classLabel.isNotEmpty) classLabel, if (rollNo.isNotEmpty) 'Roll $rollNo'].join(' · '),
                            style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                          ),
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          VSPill(
                            label: feeDue ? '! Due' : '✓ Paid',
                            color: feeDue ? VSColors.orange : VSColors.green,
                          ),
                          const SizedBox(height: 4),
                          Text('Attend. $attPct%', style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.sub,
                          )),
                        ]),
                      ]),
                      const SizedBox(height: 12),
                      Row(children: [
                        _ActionBtn(label: 'Attendance', color: VSColors.teal),
                        const SizedBox(width: 6),
                        _ActionBtn(label: 'Fees', color: VSColors.green),
                        const SizedBox(width: 6),
                        _ActionBtn(label: 'Timetable', color: VSColors.blue),
                      ]),
                    ]),
                  ),
                );
              }),

            // ── Fee Alert ─────────────────────────────────────────────
            if (feeDueChild != null) ...[
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: VSColors.orangeBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: VSColors.orange.withOpacity(0.2)),
                ),
                child: Column(children: [
                  Row(children: [
                    const Text('⚠️', style: TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        'Fee Due — ${(feeDueChild['name'] ?? feeDueChild['student_name'] ?? 'Your child').toString()}',
                        style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.orange,
                        ),
                      ),
                      Text(
                        'Rs. ${feeDueChild['pending_fee_total'] ?? feeDueChild['fee_pending'] ?? 0} pending',
                        style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub),
                      ),
                    ])),
                  ]),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                        backgroundColor: VSColors.orange,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0,
                      ),
                      child: Text('Pay Now →', style: GoogleFonts.outfit(
                        fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white,
                      )),
                    ),
                  ),
                ]),
              ),
            ],

            // ── Notices ───────────────────────────────────────────────
            if (notices.isNotEmpty) ...[
              const SizedBox(height: 20),
              const VSSectionLabel(label: 'School Notices'),
              ...notices.take(3).map((n) {
                final title = (n['title'] ?? '').toString();
                final date  = (n['date']  ?? n['created_at'] ?? '').toString();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 32, height: 32,
                        decoration: BoxDecoration(
                          color: VSColors.tealBg,
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: const Center(child: Text('📢', style: TextStyle(fontSize: 14))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(title, style: GoogleFonts.outfit(
                        fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                      ))),
                      Text(date, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
                    ]),
                  ),
                );
              }),
            ],
          ]),
        );
      },
    );
  }
}

class _ActionBtn extends StatelessWidget {
  const _ActionBtn({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: OutlinedButton(
      onPressed: () {},
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 8),
        side: BorderSide(color: color.withOpacity(0.2)),
        backgroundColor: color.withOpacity(0.07),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
      ),
      child: Text(label, style: GoogleFonts.outfit(
        fontSize: 11, fontWeight: FontWeight.w600, color: color,
      )),
    ),
  );
}
