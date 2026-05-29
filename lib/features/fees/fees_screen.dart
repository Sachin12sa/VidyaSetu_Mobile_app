import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class FeesScreen extends StatefulWidget {
  final String role;
  final int? studentId; // parent: pass child's student ID
  const FeesScreen({Key? key, this.role = 'student', this.studentId}) : super(key: key);

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  int _selectedTab  = 0;
  int _refreshKey   = 0;
  static const _tabs = ['All', 'Paid', 'Due', 'Partial'];

  @override
  Widget build(BuildContext context) {
    final scope  = VSScope.of(context);
    final client = scope.client;
    final role   = scope.user.tabRole;

    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey(_refreshKey),
      future: () => client.fees(studentId: widget.studentId),
      skeletonRows: 5,
      builder: (res) {
        // Use Map.from() — Dio returns _Map<dynamic,dynamic> which can't be directly cast
        final raw = res['data'] ?? res;
        final data = raw is Map
            ? Map<String, dynamic>.from(raw)
            : <String, dynamic>{};

        // Admin/Accountant dashboard path
        if (data['view'] == 'dashboard') {
          return _AdminFeeDashboard(
            data: data,
            isAccountant: role == 'accountant',
            onCollected: () => setState(() => _refreshKey++),
          );
        }

        // Student / Parent path
        return _StudentFeeView(
          data: data,
          selectedTab: _selectedTab,
          tabs: _tabs,
          onTabChanged: (i) => setState(() => _selectedTab = i),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Admin fee dashboard
// ─────────────────────────────────────────────────────────────────────────────

class _AdminFeeDashboard extends StatelessWidget {
  const _AdminFeeDashboard({
    required this.data,
    this.isAccountant = false,
    this.onCollected,
  });
  final Map<String, dynamic> data;
  final bool isAccountant;
  final VoidCallback? onCollected;

  void _showCollectSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _CollectFeeSheet(onSuccess: onCollected),
    );
  }

  @override
  Widget build(BuildContext context) {
    final collected = data['total_collected'] ?? 0;
    final pending   = data['total_pending']   ?? 0;
    final overdue   = data['overdue_count']   ?? 0;
    final overdueStudents = (data['overdue_students'] ?? []) as List;
    final recentPayments  = (data['recent_payments']  ?? []) as List;

    final total = (collected is num ? collected.toDouble() : 0.0) +
                  (pending   is num ? pending.toDouble()   : 0.0);
    final paidPct = total > 0
        ? (collected is num ? collected.toDouble() : 0.0) / total
        : 0.0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: VSSectionLabel(label: 'Fee Collection')),
          if (isAccountant)
            GestureDetector(
              onTap: () => _showCollectSheet(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: VSColors.green.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: VSColors.green.withValues(alpha: 0.3)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Icon(Icons.add_circle_outline_rounded, color: VSColors.green, size: 14),
                  const SizedBox(width: 5),
                  Text('Collect Fee', style: GoogleFonts.outfit(
                    fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.green,
                  )),
                ]),
              ),
            ),
        ]),

        // ── Overview card ─────────────────────────────────────────────
        VSCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Total Collected', style: GoogleFonts.outfit(
                  fontSize: 12, color: VSColors.sub,
                )),
                Text('Rs. $collected', style: GoogleFonts.outfit(
                  fontSize: 28, fontWeight: FontWeight.w900, color: VSColors.text,
                )),
                Text('School-wide summary', style: GoogleFonts.outfit(
                  fontSize: 11, color: VSColors.muted,
                )),
              ])),
              SizedBox(
                width: 64, height: 64,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(
                    value: paidPct.clamp(0.0, 1.0),
                    backgroundColor: VSColors.orange.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation(VSColors.green),
                    strokeWidth: 5,
                  ),
                  Text('${(paidPct * 100).round()}%', style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w800, color: VSColors.green,
                  )),
                ]),
              ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              _StatChip('Collected', 'Rs. $collected', VSColors.green),
              const SizedBox(width: 8),
              _StatChip('Pending',   'Rs. $pending',   VSColors.orange),
              const SizedBox(width: 8),
              _StatChip('Overdue',   '$overdue students', VSColors.red),
            ]),
          ]),
        ),
        const SizedBox(height: 20),

        // ── Overdue students ──────────────────────────────────────────
        if (overdueStudents.isNotEmpty) ...[
          const VSSectionLabel(label: 'Overdue Students'),
          ...overdueStudents.map((s) {
            final name    = (s['student_name'] ?? '').toString().trim();
            final cls     = (s['class_name']   ?? '').toString();
            final balance = s['balance'] ?? 0;
            final due     = (s['last_due'] ?? '').toString();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: VSCard(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: VSColors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.warning_amber_rounded, color: VSColors.red, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: GoogleFonts.outfit(
                      fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                    )),
                    Text(cls.isNotEmpty ? '$cls  •  Due: $due' : 'Due: $due',
                      style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
                  ])),
                  Text('Rs. $balance', style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w800, color: VSColors.red,
                  )),
                ]),
              ),
            );
          }),
          const SizedBox(height: 12),
        ],

        // ── Recent payments ───────────────────────────────────────────
        if (recentPayments.isNotEmpty) ...[
          const VSSectionLabel(label: 'Recent Payments'),
          ...recentPayments.map((p) {
            final name    = (p['student_name'] ?? '').toString().trim();
            final type    = (p['fee_type']     ?? 'Fee').toString();
            final amount  = p['amount']  ?? 0;
            final paidOn  = (p['paid_on'] ?? '').toString();
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: VSCard(
                padding: const EdgeInsets.all(12),
                child: Row(children: [
                  Container(
                    width: 38, height: 38,
                    decoration: BoxDecoration(
                      color: VSColors.green.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.check_circle_outline, color: VSColors.green, size: 18),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(name, style: GoogleFonts.outfit(
                      fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                    )),
                    Text('$type  •  $paidOn', style: GoogleFonts.outfit(
                      fontSize: 11, color: VSColors.muted,
                    )),
                  ])),
                  Text('Rs. $amount', style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w800, color: VSColors.green,
                  )),
                ]),
              ),
            );
          }),
        ],

        if (overdueStudents.isEmpty && recentPayments.isEmpty)
          const VSEmptyState(
            icon: Icons.account_balance_wallet_outlined,
            title: 'No fee data yet',
            subtitle: 'Fee records will appear here once fees are assigned',
          ),
      ]),
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip(this.label, this.value, this.color);
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(children: [
        Text(value, style: GoogleFonts.outfit(
          fontSize: 11, fontWeight: FontWeight.w800, color: color,
        ), textAlign: TextAlign.center, overflow: TextOverflow.ellipsis),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.outfit(fontSize: 9, color: VSColors.muted)),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Student / Parent fee view (unchanged logic, extracted into widget)
// ─────────────────────────────────────────────────────────────────────────────

class _StudentFeeView extends StatelessWidget {
  const _StudentFeeView({
    required this.data,
    required this.selectedTab,
    required this.tabs,
    required this.onTabChanged,
  });
  final Map<String, dynamic> data;
  final int selectedTab;
  final List<String> tabs;
  final ValueChanged<int> onTabChanged;

  @override
  Widget build(BuildContext context) {
    final records      = (data['fees'] ?? data['records'] ?? data['data'] ?? []) as List;
    final totalAmount  = data['total_amount']  ?? 0;
    final paidAmount   = data['paid_amount']   ?? 0;
    final dueAmount    = data['due_amount']    ?? 0;
    final fineAmount   = data['fine_amount']   ?? 0;
    final session      = data['academic_session'] ?? '';
    final paidPct = (totalAmount == 0) ? 0.0
        : ((paidAmount is num ? paidAmount.toDouble() : double.tryParse(paidAmount.toString()) ?? 0) /
           (totalAmount is num ? totalAmount.toDouble() : double.tryParse(totalAmount.toString()) ?? 1));

    final filtered = selectedTab == 0
        ? records
        : records.where((r) {
            final status = (r['status'] ?? '').toString().toLowerCase();
            return status == tabs[selectedTab].toLowerCase();
          }).toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'Fee Management'),

        // ── Summary card ──────────────────────────────────────────────
        VSCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Total Fees', style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub)),
                Text('Rs. $totalAmount', style: GoogleFonts.outfit(
                  fontSize: 30, fontWeight: FontWeight.w900, color: VSColors.text,
                )),
                if (session.toString().isNotEmpty)
                  Text(session.toString(), style: GoogleFonts.outfit(
                    fontSize: 11, color: VSColors.muted,
                  )),
              ])),
              Column(children: [
                SizedBox(
                  width: 60, height: 60,
                  child: Stack(alignment: Alignment.center, children: [
                    CircularProgressIndicator(
                      value: paidPct.clamp(0.0, 1.0).toDouble(),
                      backgroundColor: VSColors.orange.withValues(alpha: 0.15),
                      valueColor: const AlwaysStoppedAnimation(VSColors.green),
                      strokeWidth: 5,
                    ),
                    Text('${(paidPct * 100).round()}%', style: GoogleFonts.outfit(
                      fontSize: 13, fontWeight: FontWeight.w800, color: VSColors.green,
                    )),
                  ]),
                ),
                const SizedBox(height: 4),
                Text('Paid', style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
              ]),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              _FeeSummaryChip('Paid',  'Rs. $paidAmount', VSColors.green),
              const SizedBox(width: 8),
              _FeeSummaryChip('Due',   'Rs. $dueAmount',  VSColors.orange),
              const SizedBox(width: 8),
              _FeeSummaryChip('Fine',  'Rs. $fineAmount', VSColors.red),
            ]),
          ]),
        ),
        const SizedBox(height: 20),

        // ── Filter tabs ───────────────────────────────────────────────
        Row(children: tabs.asMap().entries.map((e) {
          final active = selectedTab == e.key;
          return GestureDetector(
            onTap: () => onTabChanged(e.key),
            child: Container(
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: active ? VSColors.teal.withValues(alpha: 0.15) : VSColors.card,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(
                  color: active ? VSColors.teal.withValues(alpha: 0.4) : VSColors.border),
              ),
              child: Text(e.value, style: GoogleFonts.outfit(
                fontSize: 12, fontWeight: FontWeight.w600,
                color: active ? VSColors.teal : VSColors.muted,
              )),
            ),
          );
        }).toList()),
        const SizedBox(height: 16),

        // ── Records ───────────────────────────────────────────────────
        const VSSectionLabel(label: 'Fee Records'),
        if (filtered.isEmpty)
          const VSEmptyState(
            icon: Icons.receipt_long_outlined,
            title: 'No fee records',
            subtitle: 'Fee records will appear here',
          )
        else
          ...filtered.map((f) {
            final month         = (f['month'] ?? f['period'] ?? f['fee_type'] ?? 'Fee').toString();
            final amount        = (f['amount'] ?? f['total'] ?? 0);
            final status        = (f['status'] ?? 'due').toString();
            final date          = (f['paid_date'] ?? f['due_date'] ?? f['date'] ?? '').toString();
            final fine          = (f['fine'] ?? f['late_fine'] ?? 0);
            final receiptNo     = (f['receipt_number'] ?? f['receipt_no'] ?? f['invoice_no'] ?? '').toString();
            final paymentMethod = (f['payment_method'] ?? f['method'] ?? '').toString();
            final statusLower   = status.toLowerCase();

            Color statusColor = VSColors.orange;
            if (statusLower == 'paid')    statusColor = VSColors.green;
            if (statusLower == 'partial') statusColor = VSColors.blue;
            if (statusLower == 'overdue') statusColor = VSColors.red;

            final breakdown = (f['breakdown'] ?? f['details'] ?? []) as List;

            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: VSCard(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(child: Text(month, style: GoogleFonts.outfit(
                      fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text,
                    ))),
                    VSPill(label: status.toUpperCase(), color: statusColor),
                  ]),
                  const SizedBox(height: 6),
                  Row(children: [
                    Text('Rs. $amount', style: GoogleFonts.outfit(
                      fontSize: 18, fontWeight: FontWeight.w800, color: statusColor,
                    )),
                    const Spacer(),
                    if (statusLower == 'paid')
                      Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Text('Paid on $date', style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.sub,
                        )),
                        if (receiptNo.isNotEmpty)
                          Text('# $receiptNo', style: GoogleFonts.outfit(
                            fontSize: 10, color: VSColors.muted, fontStyle: FontStyle.italic,
                          )),
                        if (paymentMethod.isNotEmpty)
                          Text(paymentMethod, style: GoogleFonts.outfit(
                            fontSize: 10, color: VSColors.muted,
                          )),
                      ]),
                    if (statusLower != 'paid')
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: VSColors.orange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: VSColors.orange.withValues(alpha: 0.3)),
                        ),
                        child: Text('Pay Now', style: GoogleFonts.outfit(
                          fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.orange,
                        )),
                      ),
                  ]),
                  if (fine != 0 && fine != '0') ...[
                    const SizedBox(height: 6),
                    Row(children: [
                      const Icon(Icons.warning_amber_rounded, size: 12, color: VSColors.red),
                      const SizedBox(width: 4),
                      Text('Late fine: Rs. $fine', style: GoogleFonts.outfit(
                        fontSize: 11, color: VSColors.red,
                      )),
                    ]),
                  ],
                  if (breakdown.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: VSColors.surface.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: Column(
                        children: breakdown.map((b) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(children: [
                            Text((b['label'] ?? b['name'] ?? '').toString(),
                              style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
                            const Spacer(),
                            Text('Rs. ${b['amount'] ?? 0}',
                              style: GoogleFonts.outfit(
                                fontSize: 11, fontWeight: FontWeight.w600,
                                color: VSColors.sub)),
                          ]),
                        )).toList(),
                      ),
                    ),
                  ],
                ]),
              ),
            );
          }),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Collect Fee bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _CollectFeeSheet extends StatefulWidget {
  const _CollectFeeSheet({this.onSuccess});
  final VoidCallback? onSuccess;

  @override
  State<_CollectFeeSheet> createState() => _CollectFeeSheetState();
}

class _CollectFeeSheetState extends State<_CollectFeeSheet> {
  final _studentCtrl = TextEditingController();
  final _feeIdCtrl   = TextEditingController();
  final _amountCtrl  = TextEditingController();
  final _methodCtrl  = TextEditingController();
  final _txCtrl      = TextEditingController();

  // Search state
  List _students = [];
  bool _searching = false;
  Map<String, dynamic>? _selectedStudent;
  List _studentFees = [];
  Map<String, dynamic>? _selectedFee;
  bool _saving = false;

  static const _methods = ['Cash', 'Bank Transfer', 'Cheque', 'Online', 'Card'];
  String _method = 'Cash';

  @override
  void dispose() {
    _studentCtrl.dispose(); _feeIdCtrl.dispose();
    _amountCtrl.dispose();  _methodCtrl.dispose(); _txCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchStudents(String q) async {
    if (q.trim().length < 2) return;
    setState(() => _searching = true);
    try {
      final res = await VSScope.of(context).client.students(name: q.trim());
      final raw = res['data'];
      final list = (raw is List ? raw : (raw is Map ? (raw['data'] ?? raw['students'] ?? []) : [])) as List;
      if (mounted) setState(() { _students = list; _searching = false; });
    } catch (_) { if (mounted) setState(() => _searching = false); }
  }

  Future<void> _loadStudentFees(int studentId) async {
    try {
      final res = await VSScope.of(context).client.studentFeeDetail(studentId);
      final raw = res['data'];
      final fees = (raw is Map ? (raw['fees'] ?? []) : []) as List;
      if (mounted) setState(() => _studentFees = fees.where((f) => f['status'] != 'paid').toList());
    } catch (_) {}
  }

  Future<void> _submit() async {
    if (_selectedFee == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Select a fee record first'), backgroundColor: VSColors.orange));
      return;
    }
    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Enter a valid amount'), backgroundColor: VSColors.orange));
      return;
    }

    setState(() => _saving = true);
    try {
      await VSScope.of(context).client.collectFee({
        'fee_id':         _selectedFee!['id'],
        'amount_paid':    amount,
        'payment_method': _method.toLowerCase().replaceAll(' ', '_'),
        if (_txCtrl.text.trim().isNotEmpty) 'transaction_id': _txCtrl.text.trim(),
      });
      if (mounted) {
        Navigator.pop(context);
        widget.onSuccess?.call();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Payment of Rs. ${amount.toStringAsFixed(0)} recorded'),
          backgroundColor: VSColors.green,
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
        // Handle
        Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(
          color: VSColors.border, borderRadius: BorderRadius.circular(2)))),
        const SizedBox(height: 16),
        Text('Collect Fee', style: GoogleFonts.outfit(
          fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text)),
        const SizedBox(height: 16),

        // Student search
        _SheetLabel('Student'),
        _SearchField(
          ctrl: _studentCtrl,
          hint: 'Search student name / admission no.',
          searching: _searching,
          onChanged: _searchStudents,
        ),
        if (_students.isNotEmpty && _selectedStudent == null) ...[
          const SizedBox(height: 6),
          Container(
            constraints: const BoxConstraints(maxHeight: 150),
            decoration: BoxDecoration(
              color: VSColors.card, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VSColors.border),
            ),
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _students.length,
              itemBuilder: (_, i) {
                final s = _students[i];
                return ListTile(
                  dense: true,
                  title: Text((s['name'] ?? '').toString(),
                    style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text)),
                  subtitle: Text((s['admission_number'] ?? s['class_name'] ?? '').toString(),
                    style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
                  onTap: () {
                    setState(() {
                      _selectedStudent = Map<String, dynamic>.from(s as Map);
                      _studentCtrl.text = (s['name'] ?? '').toString();
                      _students = [];
                      _selectedFee = null;
                    });
                    _loadStudentFees(s['id'] as int);
                  },
                );
              },
            ),
          ),
        ],
        if (_selectedStudent != null) ...[
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => setState(() {
              _selectedStudent = null; _selectedFee = null;
              _studentFees = []; _studentCtrl.clear();
            }),
            child: Text('✕ Clear student', style: GoogleFonts.outfit(
              fontSize: 11, color: VSColors.teal)),
          ),
        ],

        // Fee record picker
        if (_studentFees.isNotEmpty) ...[
          const SizedBox(height: 12),
          _SheetLabel('Fee Record (unpaid)'),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: VSColors.card, borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VSColors.border),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<Map<String, dynamic>>(
                value: _selectedFee,
                hint: Text('Select fee…', style: GoogleFonts.outfit(
                  fontSize: 13, color: VSColors.muted)),
                dropdownColor: VSColors.card,
                isExpanded: true,
                style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
                items: _studentFees.map((f) {
                  final label = '${f['month'] ?? f['period'] ?? 'Fee'} — Rs.${f['amount'] ?? 0}';
                  return DropdownMenuItem<Map<String, dynamic>>(
                    value: Map<String, dynamic>.from(f as Map),
                    child: Text(label),
                  );
                }).toList(),
                onChanged: (v) => setState(() {
                  _selectedFee = v;
                  if (v != null) {
                    final due = (v['amount'] ?? 0);
                    final paid = (v['paid_amount'] ?? 0);
                    final remaining = (due is num ? due.toDouble() : 0) -
                        (paid is num ? paid.toDouble() : 0);
                    _amountCtrl.text = remaining.toStringAsFixed(0);
                  }
                }),
              ),
            ),
          ),
        ],

        // Amount
        const SizedBox(height: 12),
        _SheetLabel('Amount (Rs.)'),
        _SheetTextField(ctrl: _amountCtrl, hint: '0', keyboardType: TextInputType.number),

        // Payment method
        const SizedBox(height: 12),
        _SheetLabel('Payment Method'),
        Wrap(spacing: 6, children: _methods.map((m) {
          final active = _method == m;
          return GestureDetector(
            onTap: () => setState(() => _method = m),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                color: active ? VSColors.green.withValues(alpha: 0.12) : VSColors.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: active
                    ? VSColors.green.withValues(alpha: 0.4) : VSColors.border),
              ),
              child: Text(m, style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                color: active ? VSColors.green : VSColors.muted)),
            ),
          );
        }).toList()),

        // Transaction ID (optional)
        const SizedBox(height: 8),
        _SheetLabel('Transaction ID (optional)'),
        _SheetTextField(ctrl: _txCtrl, hint: 'Ref / receipt number'),

        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _saving ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: VSColors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : Text('Record Payment', style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

// Small helpers reused in sheet
class _SheetLabel extends StatelessWidget {
  const _SheetLabel(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: GoogleFonts.outfit(
      fontSize: 12, fontWeight: FontWeight.w600, color: VSColors.sub)),
  );
}

class _SheetTextField extends StatelessWidget {
  const _SheetTextField({required this.ctrl, required this.hint, this.keyboardType});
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

class _SearchField extends StatelessWidget {
  const _SearchField({required this.ctrl, required this.hint,
      required this.searching, required this.onChanged});
  final TextEditingController ctrl;
  final String hint;
  final bool searching;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => TextField(
    controller: ctrl,
    style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.outfit(color: VSColors.muted, fontSize: 13),
      prefixIcon: const Icon(Icons.search_rounded, size: 18, color: VSColors.muted),
      suffixIcon: searching
          ? const Padding(padding: EdgeInsets.all(12),
              child: SizedBox(width: 14, height: 14,
                child: CircularProgressIndicator(strokeWidth: 2)))
          : null,
      filled: true, fillColor: VSColors.card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: VSColors.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: VSColors.border)),
    ),
    onChanged: onChanged,
  );
}

class _FeeSummaryChip extends StatelessWidget {
  const _FeeSummaryChip(this.label, this.amount, this.color);
  final String label, amount;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.15)),
      ),
      child: Column(children: [
        Text(amount, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w800, color: color,
        )),
        Text(label, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
      ]),
    ),
  );
}
