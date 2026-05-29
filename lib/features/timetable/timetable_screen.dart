import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
import '../../shared/widgets/vs_card.dart';
import '../../shared/widgets/vs_future.dart';

class TimetableScreen extends StatefulWidget {
  final int? studentId; // parent: pass child's student ID
  const TimetableScreen({Key? key, this.studentId}) : super(key: key);

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  // 0 = Monday … 5 = Saturday   (matches weekday - 1 for Mon=1)
  late int _selectedDay;
  int _weekOffset = 0; // 0 = this week, -1 = last week, +1 = next week

  static const _dayShort  = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _dayKeys   = ['monday', 'tuesday', 'wednesday', 'thursday', 'friday', 'saturday', 'sunday'];
  static const _dayColors = [
    VSColors.teal, VSColors.blue, VSColors.purple,
    VSColors.orange, VSColors.green, VSColors.red, VSColors.muted,
  ];

  @override
  void initState() {
    super.initState();
    // Clamp: if today is Sun (6) keep 6; sat=5
    final wd = DateTime.now().weekday; // 1=Mon…7=Sun
    _selectedDay = (wd - 1).clamp(0, 6);
  }

  // ── Week date helpers ─────────────────────────────────────────────────────
  /// Monday of the currently displayed week
  DateTime get _weekStart {
    final today = DateTime.now();
    final monday = today.subtract(Duration(days: today.weekday - 1));
    return monday.add(Duration(days: _weekOffset * 7));
  }

  DateTime _dayDate(int dayIndex) =>
      _weekStart.add(Duration(days: dayIndex));

  bool _isToday(int dayIndex) {
    final d = _dayDate(dayIndex);
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  String _weekLabel() {
    final start = _weekStart;
    final end   = _weekStart.add(const Duration(days: 5)); // Mon–Sat
    final months = ['Jan','Feb','Mar','Apr','May','Jun',
                    'Jul','Aug','Sep','Oct','Nov','Dec'];
    if (start.month == end.month) {
      return '${months[start.month - 1]} ${start.year}';
    }
    return '${months[start.month - 1]} – ${months[end.month - 1]} ${end.year}';
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    final accentColor = _dayColors[_selectedDay];

    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey('$_selectedDay-$_weekOffset'),
      future: () => client.timetable(
        day: _dayKeys[_selectedDay],
        studentId: widget.studentId,
      ),
      skeletonRows: 5,
      builder: (res) {
        // ── Parse schedule ─────────────────────────────────────────────
        final data = res['data'] ?? res;
        List schedule = [];
        if (data is List) {
          schedule = data;
        } else if (data is Map) {
          final raw = data['timetable'];
          if (raw is List) {
            schedule = raw;
          } else if (raw is Map) {
            final key = _dayKeys[_selectedDay];
            final d = raw[key] ?? raw[key[0].toUpperCase() + key.substring(1)];
            if (d is List) schedule = d;
          } else {
            final fallback = data['periods'] ?? data['schedule'];
            if (fallback is List) schedule = fallback;
            if (schedule.isEmpty) {
              final key = _dayKeys[_selectedDay];
              if (data[key] is List) schedule = data[key] as List;
            }
          }
        }

        // ── Stats ──────────────────────────────────────────────────────
        final now = DateTime.now();
        int live = 0, done = 0, upcoming = 0;
        for (final p in schedule) {
          final pm = p as Map;
          final s = (pm['start_time'] ?? pm['time_from'] ?? '').toString();
          final e = (pm['end_time']   ?? pm['time_to']   ?? '').toString();
          try {
            final sP = s.split(':'); final eP = e.split(':');
            if (sP.length >= 2 && eP.length >= 2) {
              final sM = int.parse(sP[0]) * 60 + int.parse(sP[1].split(' ')[0]);
              final eM = int.parse(eP[0]) * 60 + int.parse(eP[1].split(' ')[0]);
              final cM = now.hour * 60 + now.minute;
              final isCurrentDay = _isToday(_selectedDay);
              if (isCurrentDay && cM >= sM && cM < eM) live++;
              else if (isCurrentDay && cM >= eM) done++;
              else if (!isCurrentDay || cM < sM) upcoming++;
            } else {
              upcoming++;
            }
          } catch (_) {
            upcoming++;
          }
        }

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

            // ── Week Header ───────────────────────────────────────────
            Row(children: [
              Text(_weekLabel(), style: GoogleFonts.outfit(
                fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
              )),
              const Spacer(),
              _NavButton(
                icon: Icons.chevron_left,
                onTap: () => setState(() { _weekOffset--; }),
              ),
              const SizedBox(width: 6),
              _NavButton(
                icon: Icons.chevron_right,
                onTap: () => setState(() { _weekOffset++; }),
              ),
            ]),
            const SizedBox(height: 16),

            // ── Day Grid (Mon – Sun) ──────────────────────────────────
            Row(
              children: List.generate(7, (i) {
                final date   = _dayDate(i);
                final active = _selectedDay == i;
                final today  = _isToday(i);
                final c      = _dayColors[i];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedDay = i),
                    child: Column(children: [
                      // Day label
                      Text(_dayShort[i].substring(0, 1),
                        style: GoogleFonts.outfit(
                          fontSize: 10, fontWeight: FontWeight.w600,
                          color: active ? c : VSColors.muted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Day cell
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: active
                              ? c.withValues(alpha: 0.18)
                              : (today ? VSColors.card : Colors.transparent),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: active
                                ? c.withValues(alpha: 0.6)
                                : (today ? c.withValues(alpha: 0.4) : VSColors.border.withValues(alpha: 0.3)),
                            width: active ? 1.5 : 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '${date.day}',
                          style: GoogleFonts.outfit(
                            fontSize: 13,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                            color: active ? c : (today ? c : VSColors.sub),
                          ),
                        ),
                      ),
                    ]),
                  ),
                );
              }),
            ),
            const SizedBox(height: 20),

            // ── Stats Row ─────────────────────────────────────────────
            Row(children: [
              _StatBox(value: '${schedule.length}', label: 'Periods',
                  color: accentColor),
              const SizedBox(width: 10),
              _StatBox(value: '$done',     label: 'Done',
                  color: VSColors.green),
              const SizedBox(width: 10),
              _StatBox(value: '$live',     label: 'Live',
                  color: VSColors.red),
              const SizedBox(width: 10),
              _StatBox(value: '$upcoming', label: 'Upcoming',
                  color: VSColors.orange),
            ]),
            const SizedBox(height: 20),

            // ── Selected day label ────────────────────────────────────
            Row(children: [
              Container(
                width: 4, height: 18,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _isToday(_selectedDay)
                    ? "Today's Classes"
                    : "${_dayShort[_selectedDay]}, ${_dayDate(_selectedDay).day} — Classes",
                style: GoogleFonts.outfit(
                  fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text,
                ),
              ),
            ]),
            const SizedBox(height: 12),

            // ── Schedule List ─────────────────────────────────────────
            if (schedule.isEmpty)
              _EmptyDay(day: _dayShort[_selectedDay], isToday: _isToday(_selectedDay))
            else
              ...schedule.asMap().entries.map((e) {
                final i = e.key;
                final p = e.value as Map;
                return _PeriodCard(
                  period: p,
                  index: i,
                  isCurrentDay: _isToday(_selectedDay),
                  accentColor: accentColor,
                  isLast: i == schedule.length - 1,
                );
              }),
          ]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Stat Box
// ─────────────────────────────────────────────────────────────────────────────

class _StatBox extends StatelessWidget {
  const _StatBox({required this.value, required this.label, required this.color});
  final String value, label;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Text(value, style: GoogleFonts.outfit(
          fontSize: 22, fontWeight: FontWeight.w900, color: color,
        )),
        const SizedBox(height: 2),
        Text(label, style: GoogleFonts.outfit(
          fontSize: 10, fontWeight: FontWeight.w500, color: color.withValues(alpha: 0.7),
        )),
      ]),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Nav Button  < >
// ─────────────────────────────────────────────────────────────────────────────

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: 32, height: 32,
      decoration: BoxDecoration(
        color: VSColors.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: VSColors.border),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 18, color: VSColors.sub),
    ),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Period Card
// ─────────────────────────────────────────────────────────────────────────────

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({
    required this.period,
    required this.index,
    required this.isCurrentDay,
    required this.accentColor,
    required this.isLast,
  });

  final Map period;
  final int  index;
  final bool isCurrentDay;
  final Color accentColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final subject  = (period['subject_name'] ?? period['subject'] ?? 'Class').toString();
    final teacher  = (period['teacher_name'] ?? period['teacher'] ?? '').toString();
    final room     = (period['room'] ?? period['room_number'] ?? '').toString();
    final startStr = (period['start_time'] ?? period['time_from'] ?? '').toString();
    final endStr   = (period['end_time']   ?? period['time_to']   ?? '').toString();
    final periodNo = period['period_number'] ?? period['period'] ?? (index + 1);

    // Live / done detection
    final now = DateTime.now();
    bool isNow = false, isPast = false;
    try {
      final sP = startStr.split(':'); final eP = endStr.split(':');
      if (sP.length >= 2 && eP.length >= 2) {
        final sM = int.parse(sP[0]) * 60 + int.parse(sP[1].split(' ')[0]);
        final eM = int.parse(eP[0]) * 60 + int.parse(eP[1].split(' ')[0]);
        final cM = now.hour * 60 + now.minute;
        isNow  = isCurrentDay && cM >= sM && cM < eM;
        isPast = isCurrentDay && cM >= eM;
      }
    } catch (_) {}

    // Subject-based color
    final subjectColors = [
      accentColor, VSColors.blue, VSColors.purple, VSColors.orange,
      VSColors.green, VSColors.red, VSColors.teal,
    ];
    Color cardColor = subjectColors[index % subjectColors.length];
    if (subject.toLowerCase().contains('math'))     cardColor = VSColors.blue;
    if (subject.toLowerCase().contains('science'))  cardColor = VSColors.green;
    if (subject.toLowerCase().contains('english'))  cardColor = VSColors.orange;
    if (subject.toLowerCase().contains('nepali'))   cardColor = VSColors.teal;
    if (subject.toLowerCase().contains('social'))   cardColor = VSColors.purple;
    if (subject.toLowerCase().contains('computer')) cardColor = VSColors.red;
    if (subject.toLowerCase().contains('hindi'))    cardColor = VSColors.yellow;
    if (isPast) cardColor = VSColors.muted;

    final subjectEmoji = _subjectEmoji(subject);

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Time column
        SizedBox(
          width: 50,
          child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const SizedBox(height: 10),
            Text(
              startStr.isNotEmpty ? _fmt12(startStr) : 'P$periodNo',
              style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: FontWeight.w700,
                color: isNow ? VSColors.teal : (isPast ? VSColors.muted : VSColors.sub),
              ),
            ),
            if (endStr.isNotEmpty)
              Text(
                _fmt12(endStr),
                style: GoogleFonts.outfit(
                  fontSize: 9, color: VSColors.muted.withValues(alpha: 0.6),
                ),
              ),
          ]),
        ),
        const SizedBox(width: 10),
        // Timeline dot + line
        Column(children: [
          const SizedBox(height: 12),
          Container(
            width: 12, height: 12,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isNow
                  ? VSColors.teal
                  : (isPast ? cardColor.withValues(alpha: 0.4) : cardColor),
              boxShadow: isNow ? [BoxShadow(
                color: VSColors.teal.withValues(alpha: 0.5),
                blurRadius: 8, spreadRadius: 2,
              )] : null,
            ),
          ),
          if (!isLast)
            Container(
              width: 2, height: 46,
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    cardColor.withValues(alpha: isPast ? 0.15 : 0.3),
                    Colors.transparent,
                  ],
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
        ]),
        const SizedBox(width: 12),
        // Period card
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isNow
                  ? cardColor.withValues(alpha: 0.12)
                  : (isPast ? VSColors.card.withValues(alpha: 0.5) : VSColors.card),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isNow
                    ? cardColor.withValues(alpha: 0.5)
                    : (isPast ? VSColors.border.withValues(alpha: 0.5) : cardColor.withValues(alpha: 0.25)),
                width: isNow ? 1.5 : 1,
              ),
              boxShadow: isNow ? [BoxShadow(
                color: cardColor.withValues(alpha: 0.08),
                blurRadius: 12, offset: const Offset(0, 4),
              )] : null,
            ),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Subject icon box
              Container(
                width: 40, height: 40,
                decoration: BoxDecoration(
                  color: cardColor.withValues(alpha: isPast ? 0.06 : 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                alignment: Alignment.center,
                child: Text(subjectEmoji, style: const TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 12),
              // Subject info
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  subject,
                  style: GoogleFonts.outfit(
                    fontSize: 14, fontWeight: FontWeight.w800,
                    color: isPast ? VSColors.muted : VSColors.text,
                    decoration: isPast ? TextDecoration.none : null,
                  ),
                ),
                if (teacher.isNotEmpty || room.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    [if (teacher.isNotEmpty) '👤 $teacher',
                     if (room.isNotEmpty)    '🚪 $room'].join('  '),
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: isPast ? VSColors.muted.withValues(alpha: 0.6) : VSColors.sub,
                    ),
                  ),
                ],
              ])),
              const SizedBox(width: 8),
              // Status badge
              if (isNow)
                _Badge('● Live', VSColors.teal)
              else if (isPast)
                _Badge('Done ✓', VSColors.muted)
              else if (index == 0 || _isNext(index))
                _Badge('Next', cardColor),
            ]),
          ),
        ),
      ]),
    );
  }

  bool _isNext(int i) => i == 0; // first upcoming period

  String _fmt12(String t) {
    // Convert 24h "14:30" → "2:30 PM"
    try {
      final parts = t.replaceAll(' ', '').split(':');
      if (parts.length < 2) return t;
      var h = int.parse(parts[0]);
      final m = parts[1].padLeft(2, '0');
      if (h == 0)  return '12:$m AM';
      if (h < 12)  return '$h:$m AM';
      if (h == 12) return '12:$m PM';
      return '${h - 12}:$m PM';
    } catch (_) { return t; }
  }

  String _subjectEmoji(String subject) {
    final s = subject.toLowerCase();
    if (s.contains('math'))     return '📐';
    if (s.contains('science'))  return '🔬';
    if (s.contains('physics'))  return '⚛️';
    if (s.contains('chemistry'))return '🧪';
    if (s.contains('bio'))      return '🌿';
    if (s.contains('english'))  return '📖';
    if (s.contains('nepali'))   return '🇳🇵';
    if (s.contains('hindi'))    return '🔡';
    if (s.contains('social'))   return '🌍';
    if (s.contains('history'))  return '🏛️';
    if (s.contains('geo'))      return '🗺️';
    if (s.contains('computer')) return '💻';
    if (s.contains('art'))      return '🎨';
    if (s.contains('music'))    return '🎵';
    if (s.contains('sport') || s.contains('pe') || s.contains('physical')) return '⚽';
    if (s.contains('account'))  return '📊';
    if (s.contains('econom'))   return '💹';
    if (s.contains('moral'))    return '🙏';
    return '📚';
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Status Badge
// ─────────────────────────────────────────────────────────────────────────────

class _Badge extends StatelessWidget {
  const _Badge(this.label, this.color);
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.15),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: color.withValues(alpha: 0.3)),
    ),
    child: Text(label, style: GoogleFonts.outfit(
      fontSize: 10, fontWeight: FontWeight.w700, color: color,
    )),
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Empty state
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.day, required this.isToday});
  final String day;
  final bool isToday;

  @override
  Widget build(BuildContext context) => VSCard(
    padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
    child: Column(children: [
      Container(
        width: 64, height: 64,
        decoration: BoxDecoration(
          color: VSColors.teal.withValues(alpha: 0.08),
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(isToday ? '🎉' : '📅',
            style: const TextStyle(fontSize: 28)),
      ),
      const SizedBox(height: 14),
      Text(
        isToday ? 'No classes today!' : 'No classes on $day',
        style: GoogleFonts.outfit(
          fontSize: 15, fontWeight: FontWeight.w700, color: VSColors.text,
        ),
      ),
      const SizedBox(height: 4),
      Text(
        isToday ? 'Enjoy your free day ✨' : 'Check another day',
        style: GoogleFonts.outfit(fontSize: 13, color: VSColors.muted),
      ),
    ]),
  );
}
