import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_pill.dart';
import '../../shared/widgets/vs_section_label.dart';

class PayslipScreen extends StatelessWidget {
  const PayslipScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'Salary Slips'),
        VSFutureScreen<Map<String, dynamic>>(
          future: client.payslipList,
          skeletonRows: 5,
          builder: (res) {
            final rawPay = res['data'];
            final list = (rawPay is List
                ? rawPay
                : (rawPay is Map ? (rawPay['payslips'] ?? rawPay['data'] ?? []) : [])) as List;
            if (list.isEmpty) {
              return const VSEmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'No payslips yet',
                subtitle: 'Your salary slips will appear here once processed',
              );
            }
            return Column(
              children: list.map((item) {
                final p = Map<String, dynamic>.from(item as Map);
                final month      = (p['month_label'] ?? '').toString();
                final net        = p['net_salary'] ?? 0;
                final earnings   = p['total_earnings'] ?? 0;
                final deductions = p['total_deductions'] ?? 0;
                final status     = (p['status'] ?? 'generated').toString();
                final id         = p['id'] as int?;

                Color statusColor = VSColors.teal;
                if (status == 'paid') statusColor = VSColors.green;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: id != null ? () => _showDetail(context, id, month) : null,
                    child: VSCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(children: [
                        Container(
                          width: 42, height: 42,
                          decoration: BoxDecoration(
                            color: VSColors.teal.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.receipt_outlined, color: VSColors.teal, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(month, style: GoogleFonts.outfit(
                            fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text,
                          )),
                          Row(children: [
                            Text('Gross: Rs.$earnings', style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                            const SizedBox(width: 8),
                            Text('Deductions: Rs.$deductions', style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted)),
                          ]),
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text('Rs. $net', style: GoogleFonts.outfit(
                            fontSize: 15, fontWeight: FontWeight.w800, color: VSColors.green,
                          )),
                          const SizedBox(height: 4),
                          VSPill(label: status.toUpperCase(), color: statusColor),
                        ]),
                      ]),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ]),
    );
  }

  void _showDetail(BuildContext context, int id, String month) {
    final client = VSScope.of(context).client;
    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _PayslipDetailSheet(id: id, month: month),
    );
  }
}

class _PayslipDetailSheet extends StatelessWidget {
  const _PayslipDetailSheet({required this.id, required this.month});
  final int id;
  final String month;

  @override
  Widget build(BuildContext context) {
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => VSScope.of(context).client.payslipDetail(id),
      skeletonRows: 5,
      builder: (res) {
        final d    = (res['data'] ?? {}) as Map<String, dynamic>;
        final items = (d['items'] ?? []) as List;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: VSColors.border, borderRadius: BorderRadius.circular(2)),
            )),
            const SizedBox(height: 16),
            Center(child: Text(month, style: GoogleFonts.outfit(
              fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text,
            ))),
            Center(child: Text('Salary Slip', style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted))),
            const SizedBox(height: 20),

            // Summary row
            Row(children: [
              _summaryBox('Gross Earnings', 'Rs. ${d['total_earnings'] ?? 0}', VSColors.green),
              const SizedBox(width: 10),
              _summaryBox('Deductions', 'Rs. ${d['total_deductions'] ?? 0}', VSColors.red),
              const SizedBox(width: 10),
              _summaryBox('Net Pay', 'Rs. ${d['net_salary'] ?? 0}', VSColors.teal),
            ]),
            const SizedBox(height: 20),

            // Line items
            if (items.isNotEmpty) ...[
              Text('Breakdown', style: GoogleFonts.outfit(
                fontSize: 12, fontWeight: FontWeight.w700, color: VSColors.sub,
                letterSpacing: 0.6,
              )),
              const SizedBox(height: 10),
              ...items.map((item) {
                final m = Map<String, dynamic>.from(item as Map);
                final type   = (m['type'] ?? 'earning').toString();
                final label  = (m['label'] ?? '').toString();
                final amount = m['amount'] ?? 0;
                final isDeduction = type == 'deduction';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(children: [
                    Container(
                      width: 6, height: 6,
                      decoration: BoxDecoration(
                        color: isDeduction ? VSColors.red : VSColors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Text(label, style: GoogleFonts.outfit(
                      fontSize: 13, color: VSColors.text,
                    ))),
                    Text(
                      '${isDeduction ? '-' : '+'}Rs. $amount',
                      style: GoogleFonts.outfit(
                        fontSize: 13, fontWeight: FontWeight.w600,
                        color: isDeduction ? VSColors.red : VSColors.green,
                      ),
                    ),
                  ]),
                );
              }),
            ],
          ]),
        );
      },
    );
  }

  Widget _summaryBox(String label, String value, Color color) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        Text(value, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w800, color: color,
        )),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.outfit(fontSize: 9, color: VSColors.muted),
          textAlign: TextAlign.center),
      ]),
    ),
  );
}
