import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';
import '../../shared/widgets/vs_section_label.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({Key? key}) : super(key: key);

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  int _selectedDay = DateTime.now().weekday - 1; // 0=Mon
  static const _days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
  static const _dayNames = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday'];

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.timetable(day: _dayNames[_selectedDay]),
      skeletonRows: 5,
      key: ValueKey(_selectedDay),
      builder: (res) {
        final data = res['data'] ?? res;
        List schedule = [];
        if (data is List) {
          schedule = data;
        } else if (data is Map) {
          schedule = (data['periods'] ?? data['timetable'] ?? data['schedule'] ?? []) as List;
          // Some APIs return day-keyed maps: data['monday'] = [...]
          if (schedule.isEmpty) {
            final dayKey = _dayNames[_selectedDay];
            if (data[dayKey] is List) schedule = data[dayKey] as List;
          }
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const VSSectionLabel(label: 'Timetable'),

            // Day selector
            SizedBox(
              height: 52,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _days.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (ctx, i) {
                  final active = _selectedDay == i;
                  final isToday = i == DateTime.now().weekday - 1;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedDay = i),
                    child: Container(
                      width: 54,
                      decoration: BoxDecoration(
                        color: active ? VSColors.teal.withOpacity(0.15) : VSColors.card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: active ? VSColors.teal.withOpacity(0.5) : VSColors.border,
                          width: isToday ? 1.5 : 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(_days[i], style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w700,
                          color: active ? VSColors.teal : VSColors.muted,
                        )),
                        if (isToday)
                          Container(
                            width: 5, height: 5, margin: const EdgeInsets.only(top: 3),
                            decoration: BoxDecoration(
                              color: active ? VSColors.teal : VSColors.blue,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ]),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 20),

            if (schedule.isEmpty)
              VSCard(
                padding: const EdgeInsets.all(24),
                child: Center(child: Text('No classes on ${_days[_selectedDay]} 🎉',
                  style: GoogleFonts.outfit(fontSize: 14, color: VSColors.muted),
                )),
              )
            else
              ...schedule.asMap().entries.map((e) {
                final i   = e.key;
                final p   = e.value as Map;
                final subject  = (p['subject_name'] ?? p['subject'] ?? 'Class').toString();
                final teacher  = (p['teacher_name'] ?? p['teacher'] ?? '').toString();
                final room     = (p['room'] ?? p['room_number'] ?? '').toString();
                final startStr = (p['start_time'] ?? p['time_from'] ?? '').toString();
                final endStr   = (p['end_time']   ?? p['time_to']   ?? '').toString();

                // Parse times for live detection
                final now = TimeOfDay.now();
                bool isNow  = false;
                bool isPast = false;
                try {
                  final sParts = startStr.split(':');
                  final eParts = endStr.split(':');
                  if (sParts.length >= 2 && eParts.length >= 2) {
                    final sMin = int.parse(sParts[0]) * 60 + int.parse(sParts[1].split(' ')[0]);
                    final eMin = int.parse(eParts[0]) * 60 + int.parse(eParts[1].split(' ')[0]);
                    final curMin = now.hour * 60 + now.minute;
                    isNow  = curMin >= sMin && curMin < eMin && _selectedDay == DateTime.now().weekday - 1;
                    isPast = curMin >= eMin  && _selectedDay == DateTime.now().weekday - 1;
                  }
                } catch (_) {}

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    // Time column
                    SizedBox(
                      width: 52,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(startStr, style: GoogleFonts.outfit(
                            fontSize: 11, fontWeight: FontWeight.w700,
                            color: isNow ? VSColors.teal : VSColors.muted,
                          )),
                          if (endStr.isNotEmpty)
                            Text(endStr, style: GoogleFonts.outfit(
                              fontSize: 10, color: VSColors.muted.withOpacity(0.6),
                            )),
                        ]),
                      ),
                    ),
                    // Timeline indicator
                    Column(children: [
                      Container(
                        width: 10, height: 10,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isNow ? VSColors.teal : (isPast ? VSColors.green : VSColors.muted.withOpacity(0.3)),
                          border: isNow ? Border.all(color: VSColors.teal.withOpacity(0.4), width: 3) : null,
                        ),
                      ),
                      if (i < schedule.length - 1)
                        Container(width: 1.5, height: 50, color: VSColors.border),
                    ]),
                    const SizedBox(width: 12),
                    // Card
                    Expanded(child: Container(
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: isNow ? VSColors.teal.withOpacity(0.08) : VSColors.card,
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isNow ? VSColors.teal.withOpacity(0.3) : VSColors.border,
                        ),
                      ),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          Expanded(child: Text(subject, style: GoogleFonts.outfit(
                            fontSize: 14, fontWeight: FontWeight.w700,
                            color: isPast ? VSColors.muted : VSColors.text,
                          ))),
                          if (isNow)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: VSColors.teal.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text('● Live', style: GoogleFonts.outfit(
                                fontSize: 10, fontWeight: FontWeight.w700, color: VSColors.teal,
                              )),
                            ),
                          if (isPast && !isNow)
                            Text('Done', style: GoogleFonts.outfit(
                              fontSize: 10, color: VSColors.green,
                            )),
                        ]),
                        if (teacher.isNotEmpty || room.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            [if (teacher.isNotEmpty) teacher, if (room.isNotEmpty) room].join(' · '),
                            style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                          ),
                        ],
                      ]),
                    )),
                  ]),
                );
              }),
          ]),
        );
      },
    );
  }
}
