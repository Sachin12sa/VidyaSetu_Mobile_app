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
  const FeesScreen({Key? key, this.role = 'student'}) : super(key: key);

  @override
  State<FeesScreen> createState() => _FeesScreenState();
}

class _FeesScreenState extends State<FeesScreen> {
  int _selectedTab = 0;
  static const _tabs = ['All', 'Paid', 'Due', 'Partial'];

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () async {
        final feesData    = await client.fees();
        final summaryData = await client.feesSummary();
        return {'fees': feesData, 'summary': summaryData};
      },
      skeletonRows: 5,
      builder: (combined) {
        final feesRes    = (combined['fees']    ?? {}) as Map<String, dynamic>;
        final summaryRes = (combined['summary'] ?? {}) as Map<String, dynamic>;

        final feeData    = (feesRes['data']    ?? feesRes)    as Map<String, dynamic>;
        final sumData    = (summaryRes['data'] ?? summaryRes) as Map<String, dynamic>;

        final records = (feeData['records'] ?? feeData['fees'] ?? feeData['data'] ?? []) as List;

        // Summary values
        final totalAmount  = sumData['total_amount']   ?? feeData['total_amount']   ?? 0;
        final paidAmount   = sumData['paid_amount']    ?? feeData['paid_amount']    ?? 0;
        final dueAmount    = sumData['due_amount']     ?? feeData['due_amount']     ?? 0;
        final fineAmount   = sumData['fine_amount']    ?? feeData['fine_amount']    ?? 0;
        final paidPct      = (totalAmount == 0) ? 0.0
            : ((paidAmount is num ? paidAmount.toDouble() : double.tryParse(paidAmount.toString()) ?? 0) /
               (totalAmount is num ? totalAmount.toDouble() : double.tryParse(totalAmount.toString()) ?? 1));
        final session      = sumData['academic_session'] ?? feeData['academic_session'] ?? '';

        // Filter records
        final filtered = _selectedTab == 0
            ? records
            : records.where((r) {
                final status = (r['status'] ?? '').toString().toLowerCase();
                return status == _tabs[_selectedTab].toLowerCase();
              }).toList();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const VSSectionLabel(label: 'Fee Management'),

            // ── Summary card ──────────────────────────────────────────
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Total Fees', style: GoogleFonts.outfit(
                      fontSize: 12, color: VSColors.sub,
                    )),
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
                          backgroundColor: VSColors.orange.withOpacity(0.15),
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

            // ── Filter tabs ───────────────────────────────────────────
            Row(children: _tabs.asMap().entries.map((e) {
              final active = _selectedTab == e.key;
              return GestureDetector(
                onTap: () => setState(() => _selectedTab = e.key),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: active ? VSColors.teal.withOpacity(0.15) : VSColors.card,
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: active ? VSColors.teal.withOpacity(0.4) : VSColors.border),
                  ),
                  child: Text(e.value, style: GoogleFonts.outfit(
                    fontSize: 12, fontWeight: FontWeight.w600,
                    color: active ? VSColors.teal : VSColors.muted,
                  )),
                ),
              );
            }).toList()),
            const SizedBox(height: 16),

            // ── Records ───────────────────────────────────────────────
            const VSSectionLabel(label: 'Fee Records'),
            if (filtered.isEmpty)
              const VSEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No fee records',
                subtitle: 'Fee records will appear here',
              )
            else
              ...filtered.map((f) {
                final month   = (f['month'] ?? f['period'] ?? f['fee_type'] ?? 'Fee').toString();
                final amount  = (f['amount'] ?? f['total'] ?? 0);
                final status  = (f['status'] ?? 'due').toString();
                final date    = (f['paid_date'] ?? f['due_date'] ?? f['date'] ?? '').toString();
                final fine    = (f['fine'] ?? f['late_fine'] ?? 0);
                final statusLower = status.toLowerCase();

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
                          Text('Paid on $date', style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.sub,
                          )),
                        if (statusLower != 'paid')
                          GestureDetector(
                            onTap: () {},
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: VSColors.orange.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: VSColors.orange.withOpacity(0.3)),
                              ),
                              child: Text('Pay Now', style: GoogleFonts.outfit(
                                fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.orange,
                              )),
                            ),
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
                            color: VSColors.surface.withOpacity(0.5),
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
                                    fontSize: 11, fontWeight: FontWeight.w600, color: VSColors.sub)),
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
      },
    );
  }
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
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withOpacity(0.15)),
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
