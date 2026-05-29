import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/api/api_client.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

/// Admin / Principal leave approval screen.
/// Shows pending requests inline with one-tap Approve / Reject,
/// plus a history tab of recently actioned leaves.
class AdminLeaveScreen extends StatefulWidget {
  const AdminLeaveScreen({Key? key}) : super(key: key);

  @override
  State<AdminLeaveScreen> createState() => _AdminLeaveScreenState();
}

class _AdminLeaveScreenState extends State<AdminLeaveScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  int _pendingRefresh = 0;
  int _historyRefresh = 0;
  final Set<int> _processing = {};

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  Future<void> _action(ApiClient client, int id, String status) async {
    if (_processing.contains(id)) return;
    setState(() => _processing.add(id));
    try {
      await client.leaveUpdateStatus(id, status);
      if (mounted) {
        setState(() {
          _processing.remove(id);
          _pendingRefresh++;
          _historyRefresh++;
        });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(status == 'approved'
              ? '✓ Leave approved' : '✗ Leave rejected'),
          backgroundColor:
              status == 'approved' ? VSColors.green : VSColors.red,
          behavior: SnackBarBehavior.floating,
        ));
      }
    } catch (e) {
      if (mounted) {
        setState(() => _processing.remove(id));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      // ── Header ────────────────────────────────────────────────
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const VSSectionLabel(label: 'LEAVE APPROVALS'),
          const SizedBox(height: 12),

          // Tab bar
          Container(
            decoration: BoxDecoration(
              color: VSColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: VSColors.border),
            ),
            padding: const EdgeInsets.all(3),
            child: TabBar(
              controller: _tab,
              indicator: BoxDecoration(
                color: VSColors.orange.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(9),
              ),
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: VSColors.orange,
              unselectedLabelColor: VSColors.muted,
              dividerColor: Colors.transparent,
              labelStyle: GoogleFonts.outfit(
                  fontSize: 13, fontWeight: FontWeight.w700),
              unselectedLabelStyle: GoogleFonts.outfit(fontSize: 13),
              tabs: const [
                Tab(text: 'Pending'),
                Tab(text: 'History'),
              ],
            ),
          ),
          const SizedBox(height: 12),
        ]),
      ),

      // ── Tab views ─────────────────────────────────────────────
      Expanded(
        child: TabBarView(
          controller: _tab,
          children: [
            // ── Pending leaves ───────────────────────────────────
            VSFutureScreen<Map<String, dynamic>>(
              key: ValueKey('pending-$_pendingRefresh'),
              future: () => client.leavePending(),
              skeletonRows: 4,
              builder: (res) {
                final raw = res['data'] ?? res;
                final list = (raw is List
                    ? raw
                    : (raw['leaves'] ?? raw['data'] ?? [])) as List;

                if (list.isEmpty) {
                  return const VSEmptyState(
                    icon: Icons.event_available_outlined,
                    title: 'No pending approvals',
                    subtitle: 'All leave requests have been processed',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final leave = list[i] as Map<String, dynamic>;
                    final id = leave['id'] as int? ?? 0;
                    return _PendingLeaveCard(
                      leave: leave,
                      processing: _processing.contains(id),
                      onApprove: () => _action(client, id, 'approved'),
                      onReject: () => _action(client, id, 'rejected'),
                    );
                  },
                );
              },
            ),

            // ── Leave history ────────────────────────────────────
            VSFutureScreen<Map<String, dynamic>>(
              key: ValueKey('history-$_historyRefresh'),
              future: () => client.leaveList(),
              skeletonRows: 5,
              builder: (res) {
                final raw = res['data'] ?? res;
                final list = (raw is List
                    ? raw
                    : (raw['leaves'] ?? raw['data'] ?? [])) as List;

                // Filter out pending leaves for history
                final history = list
                    .where((l) =>
                        (l['status'] ?? '') != 'pending')
                    .toList();

                if (history.isEmpty) {
                  return const VSEmptyState(
                    icon: Icons.history_outlined,
                    title: 'No history yet',
                    subtitle: 'Approved and rejected leaves will appear here',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                  itemCount: history.length,
                  itemBuilder: (_, i) => _HistoryLeaveCard(leave: history[i]),
                );
              },
            ),
          ],
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Pending leave card — with inline Approve / Reject
// ─────────────────────────────────────────────────────────────────────────────

class _PendingLeaveCard extends StatelessWidget {
  const _PendingLeaveCard({
    required this.leave,
    required this.processing,
    required this.onApprove,
    required this.onReject,
  });
  final Map<String, dynamic> leave;
  final bool processing;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    final applicant = (leave['employee_name'] ??
            leave['user_name'] ??
            leave['name'] ??
            'Employee')
        .toString();
    final designation =
        (leave['designation'] ?? leave['role'] ?? 'Staff').toString();
    final category =
        (leave['category'] ?? leave['leave_type'] ?? leave['type'] ?? 'Leave')
            .toString();
    final from =
        (leave['from_date'] ?? leave['start_date'] ?? leave['date'] ?? '')
            .toString();
    final to =
        (leave['to_date'] ?? leave['end_date'] ?? from).toString();
    final days = leave['days'] ?? leave['total_days'] ?? '';
    final reason =
        (leave['reason'] ?? leave['description'] ?? '').toString();
    final initials = applicant
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0] : '')
        .join()
        .toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: VSColors.orange.withValues(alpha: 0.25)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Top: person + leave type
          Container(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
            decoration: BoxDecoration(
              color: VSColors.orange.withValues(alpha: 0.06),
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Row(children: [
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: VSColors.orange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(initials,
                    style: GoogleFonts.outfit(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: VSColors.orange,
                    )),
              ),
              const SizedBox(width: 10),
              Expanded(
                  child:
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(applicant,
                    style: GoogleFonts.outfit(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: VSColors.text)),
                Text(designation,
                    style: GoogleFonts.outfit(
                        fontSize: 11, color: VSColors.sub)),
              ])),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: VSColors.orange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: VSColors.orange.withValues(alpha: 0.3)),
                ),
                child: Text(category,
                    style: GoogleFonts.outfit(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: VSColors.orange)),
              ),
            ]),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Date range
              Row(children: [
                const Icon(Icons.date_range_outlined,
                    size: 13, color: VSColors.muted),
                const SizedBox(width: 5),
                Text(
                  from == to
                      ? from
                      : '$from → $to${days != '' ? ' ($days days)' : ''}',
                  style: GoogleFonts.outfit(
                      fontSize: 12, color: VSColors.sub),
                ),
              ]),

              // Reason
              if (reason.isNotEmpty) ...[
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: VSColors.surface,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: VSColors.border),
                  ),
                  child: Text(
                    '"$reason"',
                    style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: VSColors.sub,
                        fontStyle: FontStyle.italic,
                        height: 1.5),
                  ),
                ),
              ],

              const SizedBox(height: 10),

              // Action buttons
              processing
                  ? const Center(
                      child: SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: VSColors.teal),
                      ),
                    )
                  : Row(children: [
                      // Approve
                      Expanded(
                        child: GestureDetector(
                          onTap: onApprove,
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: VSColors.green.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                  color: VSColors.green
                                      .withValues(alpha: 0.25)),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.check_circle_outline,
                                      size: 14, color: VSColors.green),
                                  const SizedBox(width: 5),
                                  Text('Approve',
                                      style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: VSColors.green)),
                                ]),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Reject
                      Expanded(
                        child: GestureDetector(
                          onTap: onReject,
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: VSColors.red.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                  color:
                                      VSColors.red.withValues(alpha: 0.2)),
                            ),
                            alignment: Alignment.center,
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(Icons.cancel_outlined,
                                      size: 14, color: VSColors.red),
                                  const SizedBox(width: 5),
                                  Text('Reject',
                                      style: GoogleFonts.outfit(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: VSColors.red)),
                                ]),
                          ),
                        ),
                      ),
                    ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// History leave card — approved / rejected
// ─────────────────────────────────────────────────────────────────────────────

class _HistoryLeaveCard extends StatelessWidget {
  const _HistoryLeaveCard({required this.leave});
  final dynamic leave;

  @override
  Widget build(BuildContext context) {
    final applicant =
        (leave['employee_name'] ?? leave['user_name'] ?? leave['name'] ?? 'Staff')
            .toString();
    final category =
        (leave['category'] ?? leave['leave_type'] ?? leave['type'] ?? 'Leave')
            .toString();
    final status = (leave['status'] ?? 'pending').toString();
    final from =
        (leave['from_date'] ?? leave['start_date'] ?? leave['date'] ?? '')
            .toString();
    final to = (leave['to_date'] ?? leave['end_date'] ?? from).toString();
    final days = leave['days'] ?? leave['total_days'];

    final isApproved = status == 'approved';
    final statusColor = isApproved ? VSColors.green : VSColors.red;
    final statusLabel = isApproved ? '✓ Approved' : '✗ Rejected';

    final initials = applicant
        .trim()
        .split(' ')
        .take(2)
        .map((w) => w.isNotEmpty ? w[0] : '')
        .join()
        .toUpperCase();

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: VSCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(11),
            ),
            alignment: Alignment.center,
            child: Text(initials,
                style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: statusColor)),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(applicant,
                    style: GoogleFonts.outfit(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: VSColors.text)),
                Text(
                  '$category · $from${from != to ? ' – $to' : ''}${days != null ? ' ($days d)' : ''}',
                  style: GoogleFonts.outfit(
                      fontSize: 11, color: VSColors.sub),
                ),
              ])),
          VSPill(label: statusLabel, color: statusColor),
        ]),
      ),
    );
  }
}
