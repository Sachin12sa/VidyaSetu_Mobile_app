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
import '../../shared/widgets/vs_stat_box.dart';

class AccountantDashboard extends StatelessWidget {
  const AccountantDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  static const _accent = VSColors.green;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning 👋';
    if (h < 17) return 'Good afternoon 👋';
    return 'Good evening 👋';
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 5,
      builder: (res) {
        final d     = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats = (d['stats'] ?? {}) as Map<String, dynamic>;
        final recentFees = (d['recent_fees'] ?? d['fee_collection_today'] ?? []) as List;
        final monthlyRevenue = (d['monthly_revenue'] ?? d['revenue_chart'] ?? []) as List;

        final todayCollection  = stats['today_collection']  ?? stats['daily_collection']  ?? 0;
        final pendingFees      = stats['pending_fees']       ?? stats['total_pending']     ?? 0;
        final pendingCount     = stats['pending_students']   ?? stats['pending_count']     ?? 0;
        final monthlyExpense   = stats['monthly_expense']    ?? stats['expense_this_month']?? 0;
        final session          = stats['academic_session']   ?? d['academic_session']      ?? '';

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: _accent,
              customBackground: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF001A0E), Color(0xFF002918)],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting, style: GoogleFonts.outfit(
                  fontSize: 13, color: const Color(0xFF6EE7B7).withOpacity(0.53),
                )),
                Text(user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  const VSPill(label: '💰 Accountant', color: _accent),
                  const SizedBox(width: 6),
                  if (session.toString().isNotEmpty)
                    VSPill(label: session.toString(), color: VSColors.teal)
                  else
                    const VSPill(label: 'Finance', color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: "Today's Finance"),
            Row(children: [
              VSStatBox(label: "Today's Collection", value: 'Rs. $todayCollection', color: _accent),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Pending Fees',
                value: 'Rs. $pendingFees',
                color: VSColors.orange,
                sub: pendingCount != 0 ? '$pendingCount students' : 'Total',
              ),
              const SizedBox(width: 10),
              VSStatBox(label: 'Expense', value: 'Rs. $monthlyExpense', color: VSColors.red, sub: 'This month'),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: const [
                VSQuickAction(icon: Icons.payments_outlined,     label: 'Collect Fee',  color: _accent),
                VSQuickAction(icon: Icons.receipt_long_outlined, label: 'Add Expense',  color: VSColors.orange),
                VSQuickAction(icon: Icons.group_outlined,        label: 'Payroll',      color: VSColors.blue),
                VSQuickAction(icon: Icons.bar_chart_outlined,    label: 'Reports',      color: VSColors.teal),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Monthly Revenue Chart ─────────────────────────────────
            if (monthlyRevenue.isNotEmpty) ...[
              const VSSectionLabel(label: 'Monthly Revenue'),
              VSCard(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                child: Column(children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: () {
                      final maxVal = monthlyRevenue.fold<num>(
                        1,
                        (m, e) => (e['amount'] ?? e['value'] ?? 0) is num
                            ? ((e['amount'] ?? e['value'] ?? 0) as num > m
                                ? (e['amount'] ?? e['value'] ?? 0) as num
                                : m)
                            : m,
                      );
                      return monthlyRevenue.map((m) {
                        final label  = (m['month'] ?? m['label'] ?? '').toString();
                        final val    = (m['amount'] ?? m['value'] ?? 0) is num
                            ? (m['amount'] ?? m['value'] ?? 0) as num
                            : 0;
                        final active = m['is_current'] == true || m['active'] == true;
                        final h = val == 0 ? 4.0 : (val / maxVal * 60).toDouble();
                        return Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              if (active)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: Text('Rs.${(val / 1000).toStringAsFixed(0)}k',
                                    style: GoogleFonts.outfit(fontSize: 9, color: VSColors.green, fontWeight: FontWeight.w700),
                                  ),
                                ),
                              Container(
                                height: h,
                                decoration: BoxDecoration(
                                  color: active ? VSColors.green : VSColors.muted.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(label, style: GoogleFonts.outfit(
                                fontSize: 9, color: active ? VSColors.text : VSColors.muted,
                                fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                              )),
                            ]),
                          ),
                        );
                      }).toList();
                    }(),
                  ),
                ]),
              ),
              const SizedBox(height: 20),
            ],

            // ── Recent Fee Collection ─────────────────────────────────
            const VSSectionLabel(label: 'Fee Collection — Today', action: 'View all'),
            if (recentFees.isEmpty)
              const VSEmptyState(
                icon: Icons.payments_outlined,
                title: 'No transactions today',
                subtitle: 'Fee collections will appear here',
              )
            else
              ...recentFees.take(5).map((f) {
                final name      = (f['student_name'] ?? f['name'] ?? 'Student').toString();
                final className = (f['class_name']   ?? f['class'] ?? '').toString();
                final amount    = f['amount'] ?? 0;
                final status    = (f['status'] ?? 'paid').toString();

                Color statusColor = VSColors.green;
                if (status.toLowerCase() == 'partial') statusColor = VSColors.orange;
                if (status.toLowerCase() == 'due')     statusColor = VSColors.red;

                final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.13),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: statusColor.withOpacity(0.2)),
                        ),
                        alignment: Alignment.center,
                        child: Text(initials, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w800, color: statusColor,
                        )),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                        )),
                        Text(
                          [if (className.isNotEmpty) className, 'Rs. $amount'].join(' · '),
                          style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                        ),
                      ])),
                      VSPill(label: status.toUpperCase(), color: statusColor),
                    ]),
                  ),
                );
              }),
          ]),
        );
      },
    );
  }
}
