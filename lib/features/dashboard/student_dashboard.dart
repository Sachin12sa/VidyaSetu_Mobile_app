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
import '../notices/notice_detail_screen.dart';
import '../notices/notices_screen.dart';
import '../timetable/timetable_screen.dart';
import '../attendance/attendance_screen.dart';
import '../exam_results/exam_results_screen.dart';
import '../library/library_screen.dart';
import '../transport/transport_screen.dart';

class StudentDashboard extends StatelessWidget {
  const StudentDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning 👋';
    if (h < 17) return 'Good afternoon 👋';
    return 'Good evening 👋';
  }

  String _subjectEmoji(String name) {
    final s = name.toLowerCase();
    if (s.contains('math'))      return '📐';
    if (s.contains('science'))   return '🔬';
    if (s.contains('physics'))   return '⚛️';
    if (s.contains('chemistry')) return '🧪';
    if (s.contains('bio'))       return '🌿';
    if (s.contains('english'))   return '📖';
    if (s.contains('nepali'))    return '🇳🇵';
    if (s.contains('hindi'))     return '🔡';
    if (s.contains('social'))    return '🌍';
    if (s.contains('history'))   return '🏛️';
    if (s.contains('geo'))       return '🗺️';
    if (s.contains('computer'))  return '💻';
    if (s.contains('art'))       return '🎨';
    if (s.contains('music'))     return '🎵';
    if (s.contains('sport') || s.contains('pe') || s.contains('physical')) return '⚽';
    if (s.contains('account'))   return '📊';
    if (s.contains('econom'))    return '💹';
    if (s.contains('chinese'))   return '🈶';
    if (s.contains('electric') || s.contains('elec')) return '⚡';
    if (s.contains('business'))  return '💼';
    if (s.contains('culture'))   return '🎭';
    return '📚';
  }

  static const _subjectColors = [
    VSColors.teal, VSColors.blue, VSColors.orange,
    VSColors.green, VSColors.red, VSColors.purple, VSColors.yellow,
  ];

  void _showSubjectDetail(BuildContext context, Map subject, int index,
      String className, String sectionName) {
    final name = (subject['subject_name'] ?? subject['name'] ?? 'Subject').toString();
    final code = (subject['subject_code'] ?? subject['code'] ?? '').toString();
    final c    = _subjectColors[index % _subjectColors.length];

    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          // Handle bar
          Container(width: 40, height: 4,
            decoration: BoxDecoration(
              color: VSColors.border, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          // Subject icon
          Container(
            width: 64, height: 64,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.withValues(alpha: 0.3)),
            ),
            alignment: Alignment.center,
            child: Text(_subjectEmoji(name), style: const TextStyle(fontSize: 28)),
          ),
          const SizedBox(height: 14),
          Text(name, style: GoogleFonts.outfit(
            fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
          ), textAlign: TextAlign.center),
          if (code.isNotEmpty) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: c.withValues(alpha: 0.3)),
              ),
              child: Text(code, style: GoogleFonts.outfit(
                fontSize: 11, fontWeight: FontWeight.w700, color: c,
              )),
            ),
          ],
          const SizedBox(height: 20),
          Container(height: 1, color: VSColors.border),
          const SizedBox(height: 16),
          // Class / Section info
          Row(children: [
            _SubjectInfoTile(icon: Icons.class_outlined, label: 'Class', value: className.isNotEmpty ? className : '—', color: c),
            const SizedBox(width: 12),
            _SubjectInfoTile(icon: Icons.groups_outlined, label: 'Section', value: sectionName.isNotEmpty ? sectionName : '—', color: c),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            _SubjectInfoTile(icon: Icons.code_outlined, label: 'Code / Type', value: code.isNotEmpty ? code : '—', color: c),
            const SizedBox(width: 12),
            _SubjectInfoTile(icon: Icons.menu_book_outlined, label: 'Subject', value: 'Core', color: c),
          ]),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: c,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Close', style: GoogleFonts.outfit(
                fontWeight: FontWeight.w700, fontSize: 14,
              )),
            ),
          ),
        ]),
      ),
    );
  }

  void _showAllSubjects(BuildContext context, List subjects,
      String className, String sectionName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VSColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DraggableScrollableSheet(
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        minChildSize: 0.4,
        expand: false,
        builder: (ctx, ctrl) => Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
            child: Column(children: [
              Container(width: 40, height: 4,
                decoration: BoxDecoration(
                  color: VSColors.border, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('My Subjects', style: GoogleFonts.outfit(
                    fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.text,
                  )),
                  if (className.isNotEmpty || sectionName.isNotEmpty)
                    Text(
                      [if (className.isNotEmpty) className, if (sectionName.isNotEmpty) sectionName].join(' · '),
                      style: GoogleFonts.outfit(fontSize: 12, color: VSColors.sub),
                    ),
                ])),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: VSColors.teal.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(99),
                    border: Border.all(color: VSColors.teal.withValues(alpha: 0.3)),
                  ),
                  child: Text('${subjects.length} Subjects', style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w700, color: VSColors.teal,
                  )),
                ),
              ]),
              const SizedBox(height: 12),
              Container(height: 1, color: VSColors.border),
            ]),
          ),
          Expanded(
            child: ListView.separated(
              controller: ctrl,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: subjects.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final s    = subjects[i] as Map;
                final name = (s['subject_name'] ?? s['name'] ?? 'Subject').toString();
                final code = (s['subject_code'] ?? s['code'] ?? '').toString();
                final c    = _subjectColors[i % _subjectColors.length];
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(ctx);
                    _showSubjectDetail(context, s, i, className, sectionName);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: VSColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: c.withValues(alpha: 0.25)),
                    ),
                    child: Row(children: [
                      Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(
                          color: c.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        alignment: Alignment.center,
                        child: Text(_subjectEmoji(name), style: const TextStyle(fontSize: 20)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: GoogleFonts.outfit(
                          fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text,
                        )),
                        if (code.isNotEmpty)
                          Text(code, style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.sub,
                          )),
                      ])),
                      Icon(Icons.chevron_right, size: 18, color: VSColors.muted),
                    ]),
                  ),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;
    final features = VSScope.of(context).features;
    final hasHostel   = features['hostel']   == true;
    final hasHealth   = features['health']   == true;
    final hasLibrary  = features['library']  != false; // on by default
    final hasTransport = features['transport'] == true;

    return VSFutureScreen<Map<String, dynamic>>(
      future: () => client.dashboard(),
      skeletonRows: 6,
      builder: (res) {
        final d      = (res['data'] ?? {}) as Map<String, dynamic>;
        final stats  = (d['stats'] ?? {}) as Map<String, dynamic>;
        final attPct = stats['attendance_percentage'] ?? 0;
        final presentDays = stats['present_days'] ?? 0;
        final totalDays   = stats['total_days'] ?? 0;
        final pendingFee  = stats['pending_fee_total'] ?? 0;
        final notices   = (d['recent_notices']    ?? []) as List;
        final events    = (d['upcoming_events']   ?? []) as List;
        final timetable = (d['today_timetable']   ?? d['timetable'] ?? []) as List;
        final exams     = (d['upcoming_exams']    ?? d['exams'] ?? []) as List;
        final hostelInfo = d['hostel'] as Map<String, dynamic>?;
        final healthInfo = (d['health_records']   ?? d['health'] ?? []) as List;
        final libraryBooks = (d['issued_books']   ?? d['library'] ?? []) as List;
        final subjects  = (d['subjects']          ?? []) as List;

        // Welcome card extra info — API returns student info under data.student (UserResource)
        final studentInfo  = (d['student'] as Map<String, dynamic>?) ?? {};
        final sectionName  = (stats['section_name']    ?? studentInfo['section_name']    ?? d['section_name']    ?? '').toString();
        final categoryName = (stats['category']        ?? studentInfo['category_name']   ?? d['category_name']   ?? '').toString();
        final admNo        = (studentInfo['admission_number'] ?? stats['admission_number'] ?? d['admission_number'] ?? '').toString();
        final rollNo       = studentInfo['roll_number'] ?? stats['roll_number'];
        final className    = studentInfo['class_name']  ?? stats['class_name']  ?? d['class_name'];
        final pendingHw    = d['pending_homework_count'] ?? stats['pending_homework'] ?? 0;

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Welcome GlowCard ─────────────────────────────────────
            VSGlowCard(
              color: VSColors.teal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(_greeting, style: GoogleFonts.outfit(
                        fontSize: 13, color: VSColors.sub,
                      )),
                      const SizedBox(height: 2),
                      Text(user.name, style: GoogleFonts.outfit(
                        fontSize: 20, fontWeight: FontWeight.w800, color: VSColors.text,
                      )),
                      const SizedBox(height: 8),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        if (className != null)
                          VSPill(label: '🎓 $className'),
                        if (sectionName.isNotEmpty)
                          VSPill(label: 'Sec. $sectionName', color: VSColors.blue),
                        if (rollNo != null)
                          VSPill(label: 'Roll #$rollNo', color: VSColors.yellow),
                        if (categoryName.isNotEmpty)
                          VSPill(label: categoryName, color: VSColors.orange),
                        if (admNo.isNotEmpty)
                          VSPill(label: 'Adm. $admNo', color: VSColors.muted),
                      ]),
                    ]),
                  ),
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF1A3A5C), Color(0xFF2A6A9C)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    alignment: Alignment.center,
                    child: Text(user.initials, style: GoogleFonts.outfit(
                      fontSize: 18, fontWeight: FontWeight.w800, color: VSColors.teal,
                    )),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Stats ─────────────────────────────────────────────────
            const VSSectionLabel(label: "Today's Overview"),
            Row(children: [
              VSStatBox(
                label: 'Attendance',
                value: '$attPct%',
                color: attPct >= 80 ? VSColors.green : (attPct >= 60 ? VSColors.orange : VSColors.red),
                sub: '$presentDays/$totalDays days',
              ),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Pending Fees',
                value: pendingFee == 0 ? 'Rs. 0' : 'Rs. $pendingFee',
                color: pendingFee == 0 ? VSColors.teal : VSColors.orange,
                sub: pendingFee == 0 ? 'All paid' : 'Overdue',
              ),
              const SizedBox(width: 10),
              VSStatBox(
                label: 'Homework',
                value: '$pendingHw',
                color: VSColors.orange,
                sub: 'Pending',
              ),
            ]),
            const SizedBox(height: 20),

            // ── Quick Actions (row 1) ─────────────────────────────────
            const VSSectionLabel(label: 'Quick Actions'),
            VSCard(
              padding: const EdgeInsets.all(16),
              child: Column(children: [
                Row(children: [
                  VSQuickAction(
                    icon: Icons.checklist_outlined,
                    label: 'Attendance',
                    color: VSColors.teal,
                    onTap: () => VSScope.pushPage(
                      context, 'Attendance', const AttendanceScreen(role: 'student')),
                  ),
                  VSQuickAction(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Fees',
                    color: VSColors.green,
                    // Fees is a tab in student nav — switch to it directly
                    onTap: () => VSScope.switchTab(context, 'fees'),
                  ),
                  VSQuickAction(
                    icon: Icons.calendar_month_outlined,
                    label: 'Timetable',
                    color: VSColors.blue,
                    // Timetable is now a bottom tab — switch to it directly
                    onTap: () => VSScope.switchTab(context, 'timetable'),
                  ),
                  VSQuickAction(
                    icon: Icons.description_outlined,
                    label: 'Tasks',
                    color: VSColors.orange,
                    // Homework is a tab in student nav — switch to it directly
                    onTap: () => VSScope.switchTab(context, 'homework'),
                  ),
                ]),
                const SizedBox(height: 14),
                Row(children: [
                  VSQuickAction(
                    icon: Icons.assignment_outlined,
                    label: 'Exams',
                    color: VSColors.purple,
                    onTap: () => VSScope.pushPage(
                      context, 'Exam Results', const ExamResultsScreen()),
                  ),
                  if (hasLibrary)
                    VSQuickAction(
                      icon: Icons.menu_book_outlined,
                      label: 'Library',
                      color: VSColors.blue,
                      onTap: () => VSScope.pushPage(
                        context, 'Library', const LibraryScreen()),
                    )
                  else
                    const _EmptyAction(),
                  if (hasTransport)
                    VSQuickAction(
                      icon: Icons.directions_bus_outlined,
                      label: 'Transport',
                      color: VSColors.teal,
                      onTap: () => VSScope.pushPage(
                        context, 'Transport', const TransportScreen()),
                    )
                  else
                    const _EmptyAction(),
                  VSQuickAction(
                    icon: Icons.campaign_outlined,
                    label: 'Notices',
                    color: VSColors.red,
                    onTap: () => VSScope.pushPage(
                      context, 'Notices', const NoticesScreen(role: 'student')),
                  ),
                ]),
              ]),
            ),
            const SizedBox(height: 20),

            // ── My Subjects strip ─────────────────────────────────────
            if (subjects.isNotEmpty) ...[
              VSSectionLabel(label: 'My Subjects', action: 'All',
                onAction: () => _showAllSubjects(context, subjects, className?.toString() ?? '', sectionName)),
              SizedBox(
                height: 104,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.only(bottom: 2),
                  itemCount: subjects.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, i) {
                    final s = subjects[i] as Map;
                    final name = (s['subject_name'] ?? s['name'] ?? 'Subject').toString();
                    final code = (s['subject_code'] ?? s['code'] ?? '').toString();
                    final colors = [VSColors.teal, VSColors.blue, VSColors.orange,
                      VSColors.green, VSColors.red, VSColors.purple, VSColors.yellow];
                    final c = colors[i % colors.length];
                    return GestureDetector(
                      onTap: () => _showSubjectDetail(context, s, i, className?.toString() ?? '', sectionName),
                      child: Container(
                        width: 96,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                        decoration: BoxDecoration(
                          color: VSColors.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 36, height: 36,
                              decoration: BoxDecoration(
                                color: c.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(11),
                              ),
                              alignment: Alignment.center,
                              child: Text(_subjectEmoji(name), style: const TextStyle(fontSize: 17)),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              name,
                              style: GoogleFonts.outfit(
                                fontSize: 10, fontWeight: FontWeight.w700,
                                color: VSColors.text,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                            if (code.isNotEmpty)
                              Text(code, style: GoogleFonts.outfit(
                                fontSize: 8, color: VSColors.muted,
                              ), maxLines: 1, overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
            ],

            // ── Today's Classes (timeline) ────────────────────────────
            if (timetable.isNotEmpty) ...[
              VSSectionLabel(label: "Today's Classes", action: 'See all',
                onAction: () => VSScope.pushPage(context, 'Timetable', const TimetableScreen())),
              ...timetable.asMap().entries.map((entry) {
                final i = entry.key;
                final p = entry.value as Map;
                final subject = (p['subject_name'] ?? p['subject'] ?? 'Class').toString();
                final teacher = (p['teacher_name'] ?? p['teacher'] ?? '').toString();
                final room    = (p['room'] ?? p['room_number'] ?? '').toString();
                final start   = (p['start_time'] ?? p['time'] ?? '').toString();
                final end     = (p['end_time'] ?? '').toString();

                final apiStatus = (p['status'] ?? '').toString();
                final statusColor = apiStatus == 'done'
                    ? VSColors.muted
                    : apiStatus == 'now' || apiStatus == 'live'
                        ? VSColors.green
                        : i == 0 ? VSColors.teal : VSColors.blue;
                final statusLabel = apiStatus == 'done' ? 'Done'
                    : apiStatus == 'now' || apiStatus == 'live' ? 'Now'
                    : i == 0 ? 'Next' : '';

                final cardColors = [VSColors.teal, VSColors.blue, VSColors.green, VSColors.orange, VSColors.red];
                final accentColor = apiStatus == 'done' ? VSColors.muted : cardColors[i % cardColors.length];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 44,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        const SizedBox(height: 12),
                        Text(
                          start.isNotEmpty ? start : '${i + 6}:00',
                          style: GoogleFonts.outfit(
                            fontSize: 11, fontWeight: FontWeight.w700,
                            color: apiStatus == 'now' || apiStatus == 'live'
                                ? VSColors.teal : VSColors.muted,
                          ),
                        ),
                        if (end.isNotEmpty)
                          Text(end, style: GoogleFonts.outfit(
                            fontSize: 9, color: VSColors.muted,
                          )),
                      ]),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: apiStatus == 'now' || apiStatus == 'live'
                              ? accentColor.withValues(alpha: 0.1)
                              : VSColors.card,
                          border: Border(
                            left: BorderSide(color: accentColor, width: 3),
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
                            Text(subject, style: GoogleFonts.outfit(
                              fontSize: 13, fontWeight: FontWeight.w700,
                              color: apiStatus == 'done' ? VSColors.muted : VSColors.text,
                            )),
                            if (teacher.isNotEmpty || room.isNotEmpty)
                              Text(
                                [if (teacher.isNotEmpty) teacher, if (room.isNotEmpty) room].join(' · '),
                                style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                              ),
                          ])),
                          if (statusLabel.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: statusColor.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(color: statusColor.withValues(alpha: 0.3)),
                              ),
                              child: Text(statusLabel, style: GoogleFonts.outfit(
                                fontSize: 10, fontWeight: FontWeight.w700, color: statusColor,
                              )),
                            ),
                        ]),
                      ),
                    ),
                  ]),
                );
              }),
              const SizedBox(height: 8),
            ],

            // ── Upcoming Exams ────────────────────────────────────────
            if (exams.isNotEmpty) ...[
              VSSectionLabel(label: 'Upcoming Exams', action: 'See all',
                onAction: () => VSScope.pushPage(context, 'Exam Results', const ExamResultsScreen())),
              ...exams.take(3).map((ex) {
                final name    = (ex['name'] ?? ex['exam_name'] ?? ex['title'] ?? 'Exam').toString();
                final date    = (ex['exam_date'] ?? ex['date'] ?? ex['start_date'] ?? '').toString();
                final subject = (ex['subject_name'] ?? ex['subject'] ?? '').toString();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: VSColors.purple.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(child: Text('📝', style: TextStyle(fontSize: 16))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(name, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        )),
                        if (subject.isNotEmpty || date.isNotEmpty)
                          Text(
                            [if (subject.isNotEmpty) subject, if (date.isNotEmpty) date].join(' · '),
                            style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub),
                          ),
                      ])),
                      const VSPill(label: 'Exam', color: VSColors.purple),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],

            // ── Library — Issued Books ────────────────────────────────
            if (hasLibrary && libraryBooks.isNotEmpty) ...[
              VSSectionLabel(label: 'My Library Books', action: 'See all',
                onAction: () => VSScope.pushPage(context, 'Library', const LibraryScreen())),
              ...libraryBooks.take(2).map((b) {
                final title  = (b['book_title'] ?? b['title'] ?? b['book_name'] ?? 'Book').toString();
                final due    = (b['return_date'] ?? b['due_date'] ?? '').toString();
                final isOverdue = b['is_overdue'] == true;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: VSColors.blue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Center(child: Text('📚', style: TextStyle(fontSize: 16))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        )),
                        if (due.isNotEmpty)
                          Text('Due: $due', style: GoogleFonts.outfit(
                            fontSize: 11,
                            color: isOverdue ? VSColors.red : VSColors.sub,
                          )),
                      ])),
                      if (isOverdue) const VSPill(label: 'Overdue', color: VSColors.red),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],

            // ── Hostel Info ───────────────────────────────────────────
            if (hasHostel && hostelInfo != null) ...[
              const VSSectionLabel(label: 'Hostel'),
              VSCard(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: VSColors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Center(child: Text('🏠', style: TextStyle(fontSize: 18))),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        (hostelInfo['hostel_name'] ?? hostelInfo['name'] ?? 'Hostel').toString(),
                        style: GoogleFonts.outfit(fontSize: 14, fontWeight: FontWeight.w700, color: VSColors.text),
                      ),
                      if (hostelInfo['room_number'] != null)
                        Text('Room ${hostelInfo['room_number']}', style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.sub,
                        )),
                    ])),
                    VSPill(
                      label: (hostelInfo['status'] ?? 'Active').toString(),
                      color: VSColors.green,
                    ),
                  ]),
                  if (hostelInfo['warden_name'] != null) ...[
                    const Divider(color: VSColors.border, height: 20),
                    _HostelInfoRow(icon: Icons.person_outline, label: 'Warden',
                      value: hostelInfo['warden_name'].toString()),
                  ],
                  if (hostelInfo['monthly_fee'] != null)
                    _HostelInfoRow(icon: Icons.currency_rupee, label: 'Monthly Fee',
                      value: 'Rs. ${hostelInfo['monthly_fee']}'),
                  if (hostelInfo['mess_type'] != null)
                    _HostelInfoRow(icon: Icons.restaurant_outlined, label: 'Mess',
                      value: hostelInfo['mess_type'].toString()),
                ]),
              ),
              const SizedBox(height: 20),
            ],

            // ── Health Records ────────────────────────────────────────
            if (hasHealth && healthInfo.isNotEmpty) ...[
              const VSSectionLabel(label: 'Health Records'),
              VSCard(
                padding: const EdgeInsets.all(14),
                child: Column(children: [
                  ...healthInfo.take(2).map((h) {
                    final type = (h['checkup_type'] ?? h['type'] ?? h['title'] ?? 'Health Check').toString();
                    final date = (h['checkup_date'] ?? h['date'] ?? '').toString();
                    final note = (h['notes'] ?? h['remarks'] ?? '').toString();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Container(
                          width: 34, height: 34,
                          decoration: BoxDecoration(
                            color: VSColors.green.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Center(child: Text('❤️', style: TextStyle(fontSize: 14))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(type, style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                          )),
                          if (note.isNotEmpty)
                            Text(note, style: GoogleFonts.outfit(fontSize: 11, color: VSColors.sub)),
                        ])),
                        if (date.isNotEmpty)
                          Text(date, style: GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
                      ]),
                    );
                  }),
                ]),
              ),
              const SizedBox(height: 20),
            ],

            // ── Upcoming Events ───────────────────────────────────────
            if (events.isNotEmpty) ...[
              const VSSectionLabel(label: 'Upcoming Events'),
              ...events.take(3).map((ev) {
                final title = ev['title'] ?? ev['name'] ?? '';
                final date  = ev['date'] ?? ev['event_date'] ?? '';
                final type  = ev['type'] ?? 'event';
                final isHoliday = type.toString().toLowerCase() == 'holiday';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: VSCard(
                    child: Row(children: [
                      Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: isHoliday ? VSColors.orangeBg : VSColors.tealBg,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Center(child: Text(isHoliday ? '🏖' : '🎉',
                          style: const TextStyle(fontSize: 16))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title.toString(), style: GoogleFonts.outfit(
                          fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                        )),
                        Text(date.toString(), style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.sub,
                        )),
                      ])),
                    ]),
                  ),
                );
              }),
              const SizedBox(height: 12),
            ],

            // ── Recent Notices ────────────────────────────────────────
            VSSectionLabel(label: 'Recent Notices', action: 'See all',
              onAction: () => VSScope.pushPage(context, 'Notices', const NoticesScreen(role: 'student'))),
            if (notices.isEmpty)
              const VSEmptyState(
                icon: Icons.notifications_none_outlined,
                title: 'No notices yet',
                subtitle: 'Notices from your school will appear here',
              )
            else
              ...notices.take(4).map((n) {
                final title    = n['title'] ?? '';
                final date     = n['date'] ?? n['created_at'] ?? '';
                final category = n['category'] ?? n['type'] ?? 'General';
                final urgent   = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                final id       = n['id'];
                return GestureDetector(
                  onTap: id != null ? () {
                    VSScope.push(context,
                      NoticeDetailScreen(noticeId: id as int, title: title.toString()));
                  } : null,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: VSCard(
                      child: Row(children: [
                        Container(
                          width: 36, height: 36,
                          decoration: BoxDecoration(
                            color: urgent ? VSColors.orangeBg : VSColors.tealBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(child: Text(urgent ? '⚠️' : '📢',
                            style: const TextStyle(fontSize: 16))),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(title.toString(), style: GoogleFonts.outfit(
                            fontSize: 13, fontWeight: FontWeight.w600, color: VSColors.text,
                          )),
                          Text('$date · $category', style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.sub,
                          )),
                        ])),
                        if (urgent) const VSPill(label: 'Urgent', color: VSColors.red),
                      ]),
                    ),
                  ),
                );
              }),
          ]),
        );
      },
    );
  }
}

/// Placeholder Expanded widget to keep grid alignment when an action is hidden.
class _EmptyAction extends StatelessWidget {
  const _EmptyAction();
  @override
  Widget build(BuildContext context) => const Expanded(child: SizedBox());
}

class _SubjectInfoTile extends StatelessWidget {
  const _SubjectInfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String label, value;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.18)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(label, style: GoogleFonts.outfit(
            fontSize: 10, color: color, fontWeight: FontWeight.w600,
          )),
        ]),
        const SizedBox(height: 4),
        Text(value, style: GoogleFonts.outfit(
          fontSize: 13, fontWeight: FontWeight.w700, color: VSColors.text,
        ), maxLines: 1, overflow: TextOverflow.ellipsis),
      ]),
    ),
  );
}

class _HostelInfoRow extends StatelessWidget {
  const _HostelInfoRow({required this.icon, required this.label, required this.value});
  final IconData icon;
  final String label, value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(children: [
      Icon(icon, size: 14, color: VSColors.muted),
      const SizedBox(width: 6),
      Text('$label: ', style: GoogleFonts.outfit(fontSize: 12, color: VSColors.muted)),
      Text(value, style: GoogleFonts.outfit(fontSize: 12, color: VSColors.text, fontWeight: FontWeight.w600)),
    ]),
  );
}
