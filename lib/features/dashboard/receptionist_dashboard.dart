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
  int _refreshKey = 0;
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
      key: ValueKey(_refreshKey),
      future: () => client.dashboard(),
      skeletonRows: 5,
      builder: (res) {
        final d           = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats       = (d['stats'] ?? {}) as Map<String, dynamic>;
        final admissionIq = (d['admission_inquiries'] ?? d['inquiries_list'] ?? []) as List;
        final session     = stats['academic_session'] ?? d['academic_session'] ?? '';

        final visitorsIn = stats['visitors_in'] ?? stats['visitors_today'] ?? 0;
        final inquiries  = stats['inquiries']   ?? stats['admission_inquiries'] ?? 0;
        final callsToday = stats['calls_today'] ?? 0;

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
                  fontSize: 13, color: _accent.withValues(alpha: 0.53),
                )),
                Text(widget.user.name, style: GoogleFonts.outfit(
                  fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                )),
                const SizedBox(height: 8),
                Row(children: [
                  VSPill(label: '🖥 ${widget.user.designationLabel ?? 'Receptionist'}', color: _accent),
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
              VSStatBox(label: 'Inquiries', value: inquiries.toString(),
                  color: VSColors.blue, sub: 'Today'),
              const SizedBox(width: 10),
              VSStatBox(label: 'Calls Today', value: callsToday.toString(), color: VSColors.teal),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions ─────────────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                VSQuickAction(
                  icon: Icons.person_add_outlined, label: 'Log Visitor', color: _accent,
                  onTap: () => _showLogSheet(context),
                ),
                const VSQuickAction(icon: Icons.how_to_reg_outlined,    label: 'Admission',   color: VSColors.blue),
                const VSQuickAction(icon: Icons.chat_bubble_outline,    label: 'Notices',     color: VSColors.teal),
                const VSQuickAction(icon: Icons.calendar_month_outlined,label: 'Timetable',   color: VSColors.orange),
              ]),
            ),
            const SizedBox(height: 20),

            // ── Visitor Log ───────────────────────────────────────────
            Row(children: [
              const Expanded(child: VSSectionLabel(label: 'Visitor Log — Today')),
              GestureDetector(
                onTap: () => _showLogSheet(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _accent.withValues(alpha: 0.2)),
                  ),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.add_rounded, color: _accent, size: 14),
                    const SizedBox(width: 4),
                    Text('Log In', style: GoogleFonts.outfit(
                      fontSize: 11, fontWeight: FontWeight.w700, color: _accent)),
                  ]),
                ),
              ),
            ]),
            const SizedBox(height: 8),

            // Visitor list from API
            _VisitorList(
              key: ValueKey('visitors-$_refreshKey'),
              onCheckout: () => setState(() => _refreshKey++),
            ),

            const SizedBox(height: 20),

            // ── Admission Inquiries ───────────────────────────────────
            const VSSectionLabel(label: 'Admission Inquiries'),
            if (admissionIq.isEmpty)
              const VSEmptyState(
                icon: Icons.person_add_outlined,
                title: 'No inquiries today',
                subtitle: 'New admission inquiries will appear here',
              )
            else
              ...admissionIq.take(5).map((iq) {
                final name    = (iq['name'] ?? iq['family_name'] ?? 'Family').toString();
                final cls     = (iq['class'] ?? iq['grade'] ?? '').toString();
                final contact = (iq['contact'] ?? iq['phone'] ?? '').toString();
                final status  = (iq['status'] ?? 'new').toString().toLowerCase();
                return _buildInquiryCard(name, cls, contact, status);
              }),
          ]),
        );
      },
    );
  }

  void _showLogSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _LogVisitorSheet(
        onLogged: () => setState(() => _refreshKey++),
      ),
    );
  }

  Widget _buildInquiryCard(String name, String cls, String contact, String status) {
    final Color statusColor = status == 'followup' ? VSColors.orange
        : status == 'completed' ? VSColors.muted
        : VSColors.teal;
    final String statusLabel = status == 'followup' ? '↻ Follow-up'
        : status == 'completed' ? '✓ Done'
        : '★ New';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: VSCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: GoogleFonts.outfit(
              fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text)),
            Text(
              [if (cls.isNotEmpty) 'For $cls', if (contact.isNotEmpty) contact].join(' · '),
              style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
          ])),
          VSPill(label: statusLabel, color: statusColor),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Visitor list widget — loads from API
// ─────────────────────────────────────────────────────────────────────────────

class _VisitorList extends StatelessWidget {
  const _VisitorList({Key? key, required this.onCheckout}) : super(key: key);
  final VoidCallback onCheckout;

  static const _accent = VSColors.violet;

  @override
  Widget build(BuildContext context) {
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => VSScope.of(context).client.visitorsList(),
      skeletonRows: 3,
      builder: (res) {
        final raw = res['data'];
        final visitors = (raw is Map ? (raw['visitors'] ?? []) : []) as List;

        if (visitors.isEmpty) {
          return const VSEmptyState(
            icon: Icons.person_outline,
            title: 'No visitors today',
            subtitle: 'Logged visitors will appear here',
          );
        }

        return Column(
          children: visitors.map((v) {
            final name     = (v['name']       ?? 'Visitor').toString();
            final purpose  = (v['purpose']    ?? '').toString();
            final time     = (v['entry_time'] ?? '').toString();
            final exit     = (v['exit_time']  ?? '').toString();
            final inside   = exit.isEmpty;
            final id       = v['id'] as int?;
            final accentC  = inside ? _accent : VSColors.muted;

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 44,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const SizedBox(height: 12),
                    Text(
                      time.isNotEmpty ? time : '—',
                      style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700,
                          color: inside ? _accent : VSColors.muted),
                    ),
                  ]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: inside ? _accent.withValues(alpha: 0.07) : VSColors.card,
                      border: Border(
                        left: BorderSide(color: accentC, width: 3),
                        top: BorderSide(color: VSColors.border, width: 1),
                        right: BorderSide(color: VSColors.border, width: 1),
                        bottom: BorderSide(color: VSColors.border, width: 1),
                      ),
                      borderRadius: const BorderRadius.only(
                        topRight: Radius.circular(12),
                        bottomRight: Radius.circular(12),
                      ),
                    ),
                    child: Row(children: [
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: inside ? VSColors.text : VSColors.muted)),
                        if (purpose.isNotEmpty)
                          Text(purpose, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                      ])),
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: accentC.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: accentC.withValues(alpha: 0.3)),
                          ),
                          child: Text(inside ? 'Inside' : 'Left',
                            style: GoogleFonts.outfit(fontSize: 10, fontWeight: FontWeight.w700, color: accentC)),
                        ),
                        if (inside && id != null) ...[
                          const SizedBox(height: 4),
                          GestureDetector(
                            onTap: () => _checkout(context, id),
                            child: Text('Check out', style: GoogleFonts.outfit(
                              fontSize: 10, color: VSColors.teal, fontWeight: FontWeight.w600)),
                          ),
                        ],
                      ]),
                    ]),
                  ),
                ),
              ]),
            );
          }).toList(),
        );
      },
    );
  }

  Future<void> _checkout(BuildContext context, int id) async {
    try {
      await VSScope.of(context).client.checkoutVisitor(id);
      onCheckout();
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Visitor checked out'), backgroundColor: VSColors.teal));
    } catch (e) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.toString()), backgroundColor: VSColors.red));
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Log Visitor bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _LogVisitorSheet extends StatefulWidget {
  const _LogVisitorSheet({this.onLogged});
  final VoidCallback? onLogged;

  @override
  State<_LogVisitorSheet> createState() => _LogVisitorSheetState();
}

class _LogVisitorSheetState extends State<_LogVisitorSheet> {
  final _nameCtrl    = TextEditingController();
  final _mobileCtrl  = TextEditingController();
  final _purposeCtrl = TextEditingController();
  bool _saving = false;

  // Common purposes
  static const _commonPurposes = [
    'Meeting', 'Delivery', 'Parent Visit', 'Interview', 'Service', 'Other',
  ];
  String? _selectedPurpose;

  @override
  void dispose() {
    _nameCtrl.dispose(); _mobileCtrl.dispose(); _purposeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Visitor name is required'), backgroundColor: VSColors.orange));
      return;
    }
    setState(() => _saving = true);
    try {
      final purpose = _purposeCtrl.text.trim().isNotEmpty
          ? _purposeCtrl.text.trim()
          : _selectedPurpose;

      await VSScope.of(context).client.logVisitor({
        'name':      _nameCtrl.text.trim(),
        'mobile_no': _mobileCtrl.text.trim().isNotEmpty ? _mobileCtrl.text.trim() : null,
        'purpose':   purpose,
      });
      if (mounted) {
        Navigator.pop(context);
        widget.onLogged?.call();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Visitor logged successfully'),
          backgroundColor: VSColors.teal,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(e.toString()), backgroundColor: VSColors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      margin: EdgeInsets.only(bottom: bottom),
      decoration: const BoxDecoration(
        color: VSColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(
          color: VSColors.border, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        Text('Log Visitor', style: GoogleFonts.outfit(
          fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text)),
        const SizedBox(height: 16),

        // Name
        _VLabel('Visitor Name *'),
        _VTextField(ctrl: _nameCtrl, hint: 'Full name'),
        const SizedBox(height: 12),

        // Mobile
        _VLabel('Mobile Number (optional)'),
        _VTextField(ctrl: _mobileCtrl, hint: '+977 …', keyboardType: TextInputType.phone),
        const SizedBox(height: 12),

        // Purpose quick picks
        _VLabel('Purpose'),
        Wrap(spacing: 6, children: _commonPurposes.map((p) {
          final active = _selectedPurpose == p;
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedPurpose = active ? null : p;
                if (!active) _purposeCtrl.clear();
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: active ? VSColors.violet.withValues(alpha: 0.12) : VSColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: active
                    ? VSColors.violet.withValues(alpha: 0.4) : VSColors.border),
              ),
              child: Text(p, style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                color: active ? VSColors.violet : VSColors.muted)),
            ),
          );
        }).toList()),
        const SizedBox(height: 6),
        _VTextField(ctrl: _purposeCtrl, hint: 'Or type custom purpose…'),

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: VSColors.violet,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text('Log Visitor', style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

class _VLabel extends StatelessWidget {
  const _VLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: GoogleFonts.outfit(
      fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub)),
  );
}

class _VTextField extends StatelessWidget {
  const _VTextField({required this.ctrl, required this.hint, this.keyboardType});
  final TextEditingController ctrl;
  final String hint;
  final TextInputType? keyboardType;
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    keyboardType: keyboardType,
    style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
      filled: true, fillColor: VSColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: VSColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: VSColors.border)),
    ),
  );
}
