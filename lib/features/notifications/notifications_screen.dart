import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const VSSectionLabel(label: 'Notifications'),
        VSFutureScreen<Map<String, dynamic>>(
          future: client.notificationsList,
          skeletonRows: 6,
          builder: (res) {
            // API: success({notifications:[...], total:N}) → data = {notifications:[...]}
            final rawData = res['data'];
            final list = (rawData is List
                ? rawData
                : (rawData is Map
                    ? (rawData['notifications'] ?? rawData['data'] ?? [])
                    : [])) as List;
            if (list.isEmpty) {
              return const VSEmptyState(
                icon: Icons.notifications_none_outlined,
                title: 'No notifications',
                subtitle: 'School announcements and alerts appear here',
              );
            }

            // Group by today vs earlier
            final today = <Map<String, dynamic>>[];
            final earlier = <Map<String, dynamic>>[];
            final todayStr = DateTime.now().toIso8601String().substring(0, 10);

            for (final item in list) {
              final m = Map<String, dynamic>.from(item as Map);
              final date = (m['publish_date'] ?? '').toString();
              if (date.contains(todayStr) || date.startsWith(todayStr.substring(0, 7))) {
                today.add(m);
              } else {
                earlier.add(m);
              }
            }

            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (today.isNotEmpty) ...[
                _groupHeader('Today'),
                ...today.map((n) => _notifCard(n)),
              ],
              if (earlier.isNotEmpty) ...[
                if (today.isNotEmpty) const SizedBox(height: 8),
                _groupHeader('Earlier'),
                ...earlier.map((n) => _notifCard(n)),
              ],
            ]);
          },
        ),
      ]),
    );
  }

  Widget _groupHeader(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 8, top: 4),
    child: Text(label.toUpperCase(), style: GoogleFonts.outfit(
      fontSize: 10, fontWeight: FontWeight.w700,
      color: VSColors.muted, letterSpacing: 0.8,
    )),
  );

  Widget _notifCard(Map<String, dynamic> n) {
    final title   = (n['title']        ?? 'Notice').toString();
    final message = (n['message']      ?? '').toString();
    final date    = (n['publish_date'] ?? '').toString();
    final type    = (n['type']         ?? 'general').toString();

    Color typeColor = VSColors.blue;
    IconData typeIcon = Icons.campaign_outlined;
    switch (type) {
      case 'urgent':   typeColor = VSColors.red;    typeIcon = Icons.warning_amber_outlined; break;
      case 'exam':     typeColor = VSColors.orange; typeIcon = Icons.quiz_outlined;          break;
      case 'holiday':  typeColor = VSColors.green;  typeIcon = Icons.celebration_outlined;   break;
      case 'fee':      typeColor = VSColors.teal;   typeIcon = Icons.receipt_outlined;       break;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: VSCard(
        padding: const EdgeInsets.all(14),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 36, height: 36,
            decoration: BoxDecoration(
              color: typeColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(typeIcon, color: typeColor, size: 18),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(child: Text(title, style: GoogleFonts.outfit(
                fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
              ))),
              Text(date, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
            ]),
            if (message.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(message, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub),
                maxLines: 2, overflow: TextOverflow.ellipsis),
            ],
          ])),
        ]),
      ),
    );
  }
}
