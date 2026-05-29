import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class LeaveScreen extends StatefulWidget {
  const LeaveScreen({Key? key}) : super(key: key);
  @override
  State<LeaveScreen> createState() => _LeaveScreenState();
}

class _LeaveScreenState extends State<LeaveScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  bool _canApprove = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _canApprove = VSScope.of(context).can('can_approve_leave');
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'Leave Management'),
        if (_canApprove) ...[
          Container(
            height: 38,
            decoration: BoxDecoration(
              color: VSColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VSColors.border),
            ),
            child: TabBar(
              controller: _tabCtrl,
              indicator: BoxDecoration(
                color: VSColors.teal.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: VSColors.teal.withValues(alpha: 0.4)),
              ),
              labelColor: VSColors.teal,
              unselectedLabelColor: VSColors.muted,
              labelStyle: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700),
              unselectedLabelStyle: GoogleFonts.outfit(fontSize: 12),
              tabs: const [
                Tab(text: 'My Leaves'),
                Tab(text: 'Pending Approvals'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            // Give enough height for content — use a large ConstrainedBox
            height: 1000,
            child: TabBarView(
              controller: _tabCtrl,
              children: [
                _MyLeavesTab(),
                _PendingApprovalsTab(),
              ],
            ),
          ),
        ] else
          _MyLeavesTab(),
      ]),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// My Leaves tab (staff-side: apply + list own applications)
// ─────────────────────────────────────────────────────────────────────────────

class _MyLeavesTab extends StatefulWidget {
  @override
  State<_MyLeavesTab> createState() => _MyLeavesTabState();
}

class _MyLeavesTabState extends State<_MyLeavesTab> {
  bool _showForm = false;
  int? _selectedCategoryId;
  DateTime? _startDate, _endDate;
  final _reasonCtrl = TextEditingController();
  bool _submitting = false;
  String? _formError;
  List<Map<String, dynamic>> _categories = [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadCategories();
  }

  @override
  void dispose() {
    _reasonCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCategories() async {
    try {
      final res = await VSScope.of(context).client.leaveCategories();
      final list = (res['data'] ?? []) as List;
      if (mounted) {
        setState(() {
          _categories = list.map((c) => Map<String, dynamic>.from(c as Map)).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _pickDate(bool isStart) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? (_startDate ?? now) : (_endDate ?? _startDate ?? now),
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 90)),
      builder: (ctx, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: ColorScheme.dark(primary: VSColors.teal),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          if (_endDate != null && _endDate!.isBefore(picked)) _endDate = picked;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _submitLeave() async {
    if (_selectedCategoryId == null || _startDate == null || _endDate == null || _reasonCtrl.text.isEmpty) {
      setState(() => _formError = 'Please fill in all fields.');
      return;
    }
    setState(() { _submitting = true; _formError = null; });
    try {
      final days = _endDate!.difference(_startDate!).inDays + 1;
      await VSScope.of(context).client.leaveApply({
        'category_id': _selectedCategoryId,
        'start_date':  _startDate!.toIso8601String().substring(0, 10),
        'end_date':    _endDate!.toIso8601String().substring(0, 10),
        'days':        days,
        'reason':      _reasonCtrl.text.trim(),
      });
      if (mounted) {
        setState(() { _showForm = false; _submitting = false; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Leave application submitted.')),
        );
      }
    } catch (e) {
      if (mounted) setState(() { _submitting = false; _formError = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // Apply button
      Row(children: [
        const Expanded(child: SizedBox()),
        GestureDetector(
          onTap: () => setState(() => _showForm = !_showForm),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: VSColors.teal.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: VSColors.teal.withValues(alpha: 0.3)),
            ),
            child: Text(_showForm ? 'Cancel' : '+ Apply',
              style: GoogleFonts.outfit(fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.teal)),
          ),
        ),
      ]),

      // Apply form
      if (_showForm) ...[
        const SizedBox(height: 12),
        VSCard(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('New Leave Application', style: GoogleFonts.outfit(
              fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text,
            )),
            const SizedBox(height: 14),
            _label('Leave Type'),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: VSColors.surface, borderRadius: BorderRadius.circular(10),
                border: Border.all(color: VSColors.border),
              ),
              child: DropdownButton<int>(
                value: _selectedCategoryId,
                isExpanded: true,
                underline: const SizedBox(),
                dropdownColor: VSColors.card,
                hint: Text('Select type', style: GoogleFonts.outfit(fontSize: 13, color: VSColors.muted)),
                items: _categories.map((c) => DropdownMenuItem<int>(
                  value: c['id'] as int?,
                  child: Text((c['name'] ?? '').toString(),
                    style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text)),
                )).toList(),
                onChanged: (v) => setState(() => _selectedCategoryId = v),
              ),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('From'),
                _datePicker(_startDate, () => _pickDate(true)),
              ])),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _label('To'),
                _datePicker(_endDate, () => _pickDate(false)),
              ])),
            ]),
            if (_startDate != null && _endDate != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  '${_endDate!.difference(_startDate!).inDays + 1} day(s)',
                  style: GoogleFonts.outfit(fontSize: 11, color: VSColors.teal, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 12),
            _label('Reason'),
            TextField(
              controller: _reasonCtrl,
              maxLines: 3,
              style: GoogleFonts.outfit(fontSize: 13, color: VSColors.text),
              decoration: InputDecoration(
                hintText: 'Explain your reason...',
                hintStyle: GoogleFonts.outfit(fontSize: 13, color: VSColors.muted),
                filled: true, fillColor: VSColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: VSColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: VSColors.border),
                ),
                contentPadding: const EdgeInsets.all(12),
              ),
            ),
            if (_formError != null) ...[
              const SizedBox(height: 8),
              Text(_formError!, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.red)),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submitting ? null : _submitLeave,
                style: ElevatedButton.styleFrom(
                  backgroundColor: VSColors.teal, elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _submitting
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : Text('Submit Application', style: GoogleFonts.outfit(
                        fontSize: 14, fontWeight: FontWeight.w700, color: Colors.black)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 16),
      ],

      // My leave list
      VSFutureScreen<Map<String, dynamic>>(
        future: client.leaveList,
        skeletonRows: 4,
        builder: (res) {
          final rawData = res['data'];
          final list = (rawData is List ? rawData : (rawData is Map ? (rawData['data'] ?? []) : [])) as List;
          if (list.isEmpty) {
            return const VSEmptyState(
              icon: Icons.event_busy_outlined,
              title: 'No leave applications',
              subtitle: 'Tap "+ Apply" to submit a leave request',
            );
          }
          return Column(
            children: list.map((item) {
              final m = Map<String, dynamic>.from(item as Map);
              return _leaveCard(m);
            }).toList(),
          );
        },
      ),
    ]);
  }

  Widget _leaveCard(Map<String, dynamic> m, {bool showEmployee = false}) {
    final category = (m['category_name'] ?? m['category'] ?? 'Leave').toString();
    final start    = (m['start_date'] ?? '').toString();
    final end      = (m['end_date']   ?? '').toString();
    final days     = (m['days'] ?? 0).toString();
    final status   = (m['status'] ?? 'pending').toString();
    final reason   = (m['reason'] ?? '').toString();
    final name     = (m['employee_name'] ?? '').toString();

    Color statusColor = VSColors.orange;
    if (status == 'approved') statusColor = VSColors.green;
    if (status == 'rejected') statusColor = VSColors.red;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VSCard(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(category, style: GoogleFonts.outfit(
                fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
              )),
              if (showEmployee && name.isNotEmpty)
                Text(name, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.teal)),
            ])),
            VSPill(label: status.toUpperCase(), color: statusColor),
          ]),
          const SizedBox(height: 6),
          Row(children: [
            const Icon(Icons.calendar_today_outlined, size: 12, color: VSColors.muted),
            const SizedBox(width: 4),
            Text('$start → $end ($days days)',
              style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
          ]),
          if (reason.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(reason, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted),
              maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ]),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text.toUpperCase(), style: GoogleFonts.outfit(
      fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.sub, letterSpacing: 0.6,
    )),
  );

  Widget _datePicker(DateTime? date, VoidCallback onTap) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: VSColors.surface, borderRadius: BorderRadius.circular(10),
        border: Border.all(color: date != null ? VSColors.teal : VSColors.border),
      ),
      child: Row(children: [
        Icon(Icons.calendar_today_outlined, size: 13,
          color: date != null ? VSColors.teal : VSColors.muted),
        const SizedBox(width: 6),
        Text(
          date != null ? '${date.day}/${date.month}/${date.year}' : 'Pick date',
          style: GoogleFonts.outfit(fontSize: 12,
            color: date != null ? VSColors.text : VSColors.muted),
        ),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Pending Approvals tab (admin/principal only)
// ─────────────────────────────────────────────────────────────────────────────

class _PendingApprovalsTab extends StatefulWidget {
  @override
  State<_PendingApprovalsTab> createState() => _PendingApprovalsTabState();
}

class _PendingApprovalsTabState extends State<_PendingApprovalsTab> {
  final Set<int> _processing = {};
  int _refreshKey = 0;

  Future<void> _act(BuildContext context, int id, String status) async {
    setState(() => _processing.add(id));
    try {
      await VSScope.of(context).client.leaveUpdateStatus(id, status);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Leave ${status == 'approved' ? 'approved ✓' : 'rejected'}.'),
            backgroundColor: status == 'approved' ? VSColors.green : VSColors.red,
          ),
        );
        // Remove from processing AND bump refresh key to reload the list
        setState(() {
          _processing.remove(id);
          _refreshKey++;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _processing.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey(_refreshKey),
      future: client.leavePending,
      skeletonRows: 4,
      builder: (res) {
        final rawPending = res['data'];
        final list = (rawPending is List ? rawPending : (rawPending is Map ? (rawPending['data'] ?? []) : [])) as List;
        if (list.isEmpty) {
          return const VSEmptyState(
            icon: Icons.check_circle_outline,
            title: 'No pending leaves',
            subtitle: 'All leave applications have been reviewed',
          );
        }
        return Column(
          children: list.map((item) {
            final m   = Map<String, dynamic>.from(item as Map);
            final id  = (m['id'] as num?)?.toInt() ?? 0;
            final name     = (m['employee_name'] ?? '').toString().trim();
            final category = (m['category_name'] ?? 'Leave').toString();
            final start    = (m['start_date'] ?? '').toString();
            final end      = (m['end_date']   ?? '').toString();
            final days     = (m['days'] ?? 0).toString();
            final reason   = (m['reason'] ?? '').toString();
            final appliedOn = (m['applied_on'] ?? '').toString();
            final isProcessing = _processing.contains(id);

            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: VSCard(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: VSColors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.person_outline, color: VSColors.orange, size: 18),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(name, style: GoogleFonts.outfit(
                        fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                      )),
                      Text(category, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.teal)),
                    ])),
                    VSPill(label: 'PENDING', color: VSColors.orange),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    const Icon(Icons.calendar_today_outlined, size: 12, color: VSColors.muted),
                    const SizedBox(width: 4),
                    Text('$start → $end  ($days days)',
                      style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                  ]),
                  if (reason.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(reason,
                      style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted),
                      maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                  if (appliedOn.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text('Applied: $appliedOn',
                      style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
                  ],
                  const SizedBox(height: 10),
                  if (isProcessing)
                    const Center(child: SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: VSColors.teal),
                    ))
                  else
                    Row(children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _act(context, id, 'rejected'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: VSColors.red.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: VSColors.red.withValues(alpha: 0.3)),
                            ),
                            child: Center(child: Text('Reject', style: GoogleFonts.outfit(
                              fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.red,
                            ))),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => _act(context, id, 'approved'),
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: VSColors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: VSColors.green.withValues(alpha: 0.3)),
                            ),
                            child: Center(child: Text('Approve', style: GoogleFonts.outfit(
                              fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.green,
                            ))),
                          ),
                        ),
                      ),
                    ]),
                ]),
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
