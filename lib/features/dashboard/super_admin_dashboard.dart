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

class SuperAdminDashboard extends StatelessWidget {
  const SuperAdminDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  static const _accent = VSColors.purple;

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 5,
      builder: (res) {
        final d     = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats = (d['stats'] ?? {}) as Map<String, dynamic>;
        final schools  = (d['recent_schools'] ?? d['schools'] ?? []) as List;
        final plans    = (d['plans_breakdown'] ?? d['plans']   ?? []) as List;

        final totalSchools   = stats['total_schools']    ?? 0;
        final activeSchools  = stats['active_schools']   ?? 0;
        final mrr            = stats['mrr']              ?? stats['monthly_revenue'] ?? 0;
        final totalStudents  = stats['total_students']   ?? 0;
        final expiringSoon   = stats['expiring_soon']    ?? 0;
        final supportPending = stats['support_pending']  ?? stats['support_requests'] ?? 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: _accent,
              customBackground: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF110020), Color(0xFF1E0038)],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Super Admin 🛡', style: GoogleFonts.outfit(
                  fontSize: 13, color: const Color(0xFFC084FC).withValues(alpha: 0.6),
                )),
                Text(user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: const [
                  VSPill(label: '⚡ Shikshara Admin', color: _accent),
                  SizedBox(width: 6),
                  VSPill(label: 'All Schools', color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Platform Stats ────────────────────────────────────────
            const VSSectionLabel(label: 'Platform Overview'),
            Row(children: [
              VSStatBox(label: 'Total Schools', value: totalSchools.toString(), color: _accent),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Active Now',
                value: activeSchools.toString(),
                color: VSColors.green,
                sub: totalSchools != 0 ? '${totalSchools - (activeSchools is int ? activeSchools : 0)} suspended' : '',
              ),
              const SizedBox(width: 10),
              VSStatBox(label: 'MRR', value: 'Rs. $mrr', color: VSColors.teal),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              VSStatBox(label: 'Total Students', value: totalStudents.toString(), color: VSColors.blue),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Expiring Soon',
                value: expiringSoon.toString(),
                color: VSColors.orange,
                sub: 'Within 7 days',
              ),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Support Req.',
                value: supportPending.toString(),
                color: VSColors.red,
                sub: 'Pending',
              ),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: const [
                VSQuickAction(icon: Icons.add_business_outlined,  label: 'Add School',  color: _accent),
                VSQuickAction(icon: Icons.swap_horiz_outlined,    label: 'Impersonate', color: VSColors.orange),
                VSQuickAction(icon: Icons.layers_outlined,        label: 'Plans',       color: VSColors.teal),
                VSQuickAction(icon: Icons.support_agent_outlined, label: 'Support',     color: VSColors.blue),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Plans Breakdown ───────────────────────────────────────
            if (plans.isNotEmpty) ...[
              const VSSectionLabel(label: 'Plans Breakdown'),
              VSCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: plans.map((p) {
                    final name  = (p['name'] ?? 'Plan').toString();
                    final count = p['school_count'] ?? p['count'] ?? 0;
                    final mrr2  = p['mrr']          ?? p['revenue'] ?? 0;
                    final total = (totalSchools is int && totalSchools > 0) ? totalSchools : 1;
                    final countNum = count is int ? count : int.tryParse(count.toString()) ?? 0;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Column(children: [
                        Row(children: [
                          Expanded(child: Text(name, style: GoogleFonts.outfit(
                            fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.text,
                          ))),
                          Text('$countNum schools', style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                          const SizedBox(width: 8),
                          VSPill(label: 'Rs. ${mrr2}k/mo', color: _accent),
                        ]),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: total == 0 ? 0 : countNum / total,
                            backgroundColor: _accent.withValues(alpha: 0.1),
                            valueColor: const AlwaysStoppedAnimation(_accent),
                            minHeight: 5,
                          ),
                        ),
                      ]),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ── Recent Schools ────────────────────────────────────────
            const VSSectionLabel(label: 'Recent Schools', action: 'See all'),
            if (schools.isEmpty)
              const VSEmptyState(
                icon: Icons.school_outlined,
                title: 'No schools yet',
                subtitle: 'Add your first school to get started',
              )
            else
              ...schools.take(5).map((s) {
                final name      = (s['name']      ?? 'School').toString();
                final plan      = (s['plan_name'] ?? s['plan'] ?? '').toString();
                final subdomain = (s['subdomain'] ?? '').toString();
                final status    = (s['status']    ?? 'active').toString();

                Color statusColor = VSColors.green;
                if (status.toLowerCase() == 'suspended') statusColor = VSColors.red;
                if (status.toLowerCase() == 'expiring')  statusColor = VSColors.orange;
                if (status.toLowerCase() == 'trial')     statusColor = VSColors.blue;

                final initials = name.length >= 2 ? name.substring(0, 2).toUpperCase() : name.toUpperCase();

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                    child: Row(children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: statusColor.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: statusColor.withValues(alpha: 0.2)),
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
                          [if (plan.isNotEmpty) plan, if (subdomain.isNotEmpty) subdomain].join(' · '),
                          style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                        ),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        VSPill(label: status.toUpperCase(), color: statusColor),
                        const SizedBox(height: 4),
                        Text('Manage', style: GoogleFonts.outfit(
                          fontSize: 10, color: _accent, fontWeight: FontWeight.w600,
                        )),
                      ]),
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
