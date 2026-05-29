import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';
import '../../shared/widgets/vs_pill.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.calendar(),
      skeletonRows: 6,
      builder: (data) => _CalendarBody(data: data),
    );
  }
}

class _CalendarBody extends StatefulWidget {
  const _CalendarBody({required this.data});
  final Map<String, dynamic> data;

  @override
  State<_CalendarBody> createState() => _CalendarBodyState();
}

class _CalendarBodyState extends State<_CalendarBody> {
  int _filter = 0; // 0=all, 1=holiday, 2=exam, 3=event

  static const _filters = ['All', 'Holiday', 'Exam', 'Event'];
  static const _filterColors = [
    VSColors.teal,
    VSColors.red,
    VSColors.blue,
    VSColors.green,
  ];

  List<dynamic> get _events {
    // API: success({from,to,events:[...],categories:[]}) → data = {events:[...]}
    final rawData = widget.data['data'];
    final List<dynamic> all = rawData is List
        ? rawData
        : (rawData is Map
            ? (rawData['events'] ?? rawData['data'] ?? []) as List
            : (widget.data['events'] ?? []) as List);
    if (_filter == 0) return all;
    final type = _filters[_filter].toLowerCase();
    // API uses 'category'; also accept 'type' for backwards compat
    return all.where((e) {
      final cat = (e['category'] ?? e['type'] ?? '').toString().toLowerCase();
      return cat == type;
    }).toList();
  }

  Color _colorFor(String? type) {
    switch (type?.toLowerCase()) {
      case 'holiday': return VSColors.red;
      case 'exam':    return VSColors.blue;
      case 'event':   return VSColors.green;
      default:        return VSColors.teal;
    }
  }

  IconData _iconFor(String? type) {
    switch (type?.toLowerCase()) {
      case 'holiday': return Icons.celebration_outlined;
      case 'exam':    return Icons.assignment_outlined;
      case 'event':   return Icons.event_outlined;
      default:        return Icons.calendar_today_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final events = _events;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 4),
        const VSSectionLabel(label: 'SCHOOL CALENDAR'),
        const SizedBox(height: 12),

        // Filter tabs
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_filters.length, (i) {
              final active = _filter == i;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _filter = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                    decoration: BoxDecoration(
                      color: active ? _filterColors[i].withValues(alpha: 0.15) : VSColors.card,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: active ? _filterColors[i].withValues(alpha: 0.5) : VSColors.border,
                      ),
                    ),
                    child: Text(_filters[i], style: GoogleFonts.outfit(
                      fontSize: 12, fontWeight: FontWeight.w600,
                      color: active ? _filterColors[i] : VSColors.sub,
                    )),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 16),

        if (events.isEmpty)
          const VSEmptyState(
            icon: Icons.calendar_month_outlined,
            title: 'No events found',
            subtitle: 'Check back later for upcoming events',
          )
        else
          ...events.map((e) {
          final cat = (e['category'] ?? e['type'] ?? '').toString();
          return _EventCard(event: e, color: _colorFor(cat), icon: _iconFor(cat));
        }),
      ]),
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.color, required this.icon});
  final dynamic event;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final title    = event['title'] ?? event['name'] ?? 'Event';
    final dateFrom = event['start_date'] ?? event['date_from'] ?? event['date'] ?? '';
    final dateTo   = event['end_date']   ?? event['date_to']   ?? '';
    final type     = event['category']   ?? event['type']      ?? 'event';
    final desc     = event['description'] ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: VSColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: VSColors.border),
      ),
      child: Row(
        children: [
          // Color stripe
          Container(
            width: 4,
            height: 72,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                bottomLeft: Radius.circular(14),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // Icon
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          // Content
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: GoogleFonts.outfit(
                    fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
                  ), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text(
                    dateTo.isNotEmpty ? '$dateFrom → $dateTo' : dateFrom,
                    style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                  ),
                  if (desc.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(desc, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.muted),
                        maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: VSPill(label: type.toUpperCase(), color: color),
          ),
        ],
      ),
    );
  }
}
