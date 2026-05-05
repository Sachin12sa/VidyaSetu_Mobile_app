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

class ReceptionistDashboard extends StatefulWidget {
  const ReceptionistDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  @override
  State<ReceptionistDashboard> createState() => _ReceptionistDashboardState();
}

class _ReceptionistDashboardState extends State<ReceptionistDashboard> {
  // Local visitor checkout toggle (purely UI state)
  final Set<int> _checkedOut = {};

  static const _accent = VSColors.violet;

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
        final d        = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats    = (d['stats'] ?? {}) as Map<String, dynamic>;
        final visitors = (d['visitors_today'] ?? d['visitors'] ?? []) as List;
        final session  = stats['academic_session'] ?? d['academic_session'] ?? '';

        final visitorsIn   = stats['visitors_in']  ?? stats['visitors_today'] ?? visitors.length;
        final inquiries    = stats['inquiries']    ?? stats['admission_inquiries'] ?? 0;
        final callsToday   = stats['calls_today']  ?? 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome ───────────────────────────────────────────────
            VSGlowCard(
              color: _accent,
              customBackground: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF12001A), Color(0xFF1E0028)],
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_greeting, style: GoogleFonts.outfit(
                  fontSize: 13, color: _accent.withOpacity(0.53),
                )),
                Text(widget.user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  const VSPill(label: '🖥 Receptionist', color: _accent),
                  const SizedBox(width: 6),
                  if (session.toString().isNotEmpty)
                    VSPill(label: session.toString(), color: VSColors.teal)
                  else
                    const VSPill(label: 'Front Desk', color: VSColors.teal),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: 'Today at a Glance'),
            Row(children: [
              VSStatBox(label: 'Visitors In', value: visitorsIn.toString(), color: _accent),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Inquiries',
                value: inquiries.toString(),
                color: VSColors.blue,
                sub: 'Today',
              ),
              const SizedBox(width: 10),
              VSStatBox(label: 'Calls Today', value: callsToday.toString(), color: VSColors.teal),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: const [
                VSQuickAction(icon: Icons.person_add_outlined,    label: 'Log Visitor', color: _accent),
                VSQuickAction(icon: Icons.how_to_reg_outlined,    label: 'Admission',   color: VSColors.blue),
                VSQuickAction(icon: Icons.chat_bubble_outline,    label: 'Notices',     color: VSColors.teal),
                VSQuickAction(icon: Icons.calendar_month_outlined,label: 'Timetable',   color: VSColors.orange),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Visitor Log ───────────────────────────────────────────
            const VSSectionLabel(label: 'Visitor Log — Today', action: 'Full log'),
            // Quick log CTA
            VSCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.add, color: _accent, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(child: Text('Visitor name + purpose…',
                  style: GoogleFonts.outfit(fontSize: 13, color: VSColors.muted),
                )),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _accent.withOpacity(0.13),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: _accent.withOpacity(0.2)),
                  ),
                  child: Text('Log In', style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w700, color: _accent,
                  )),
                ),
              ]),
            ),
            const SizedBox(height: 8),

            // Visitor list from API
            if (visitors.isEmpty)
              const VSEmptyState(
                icon: Icons.person_outline,
                title: 'No visitors today',
                subtitle: 'Logged visitors will appear here',
              )
            else
              ...visitors.asMap().entries.map((e) {
                final i   = e.key;
                final v   = e.value as Map;
                final name    = (v['name']    ?? v['visitor_name'] ?? 'Visitor').toString();
                final purpose = (v['purpose'] ?? v['reason']       ?? '').toString();
                final time    = (v['time']    ?? v['check_in']     ?? '').toString();
                final inside  = !_checkedOut.contains(i) &&
                    ((v['status'] ?? v['is_inside'] ?? 'inside').toString().toLowerCase() == 'inside' ||
                     (v['is_inside'] ?? true) == true);

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(
                          color: inside
                              ? _accent.withOpacity(0.13)
                              : VSColors.muted.withOpacity(0.13),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Center(child: Text(
                          inside ? '👤' : '🚪',
                          style: const TextStyle(fontSize: 18),
                        )),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: inside ? VSColors.text : VSColors.muted,
                        )),
                        Text(
                          [if (purpose.isNotEmpty) purpose, if (time.isNotEmpty) time].join(' · '),
                          style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                        ),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        VSPill(
                          label: inside ? '● In' : '○ Out',
                          color: inside ? _accent : VSColors.muted,
                        ),
                        if (inside) ...[
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: () => setState(() => _checkedOut.add(i)),
                            child: Text('Check out', style: GoogleFonts.outfit(
                              fontSize: 10, color: VSColors.teal, fontWeight: FontWeight.w600,
                            )),
                          ),
                        ],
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
