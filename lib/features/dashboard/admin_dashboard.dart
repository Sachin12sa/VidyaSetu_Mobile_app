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
import '../admin/admin_broadcast_screen.dart';
import '../attendance/attendance_screen.dart';
import '../calendar/calendar_screen.dart';
import '../exams/exam_list_screen.dart';
import '../fees/fees_screen.dart';
import '../higher_ed/higher_ed_screen.dart';
import '../homework/homework_screen.dart';
import '../library/library_screen.dart';
import '../notices/notice_detail_screen.dart';
import '../qr_scanner/qr_scanner_screen.dart';
import '../settings/settings_screen.dart';
import '../timetable/timetable_screen.dart';
import '../transport/transport_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key, required this.user}) : super(key: key);
  final UserModel user;

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _refreshKey = 0;

  // Pending leaves — loaded separately so Approve/Reject works without
  // re-fetching the entire dashboard.
  List           _pendingLeaves    = [];
  bool           _leavesLoaded     = false;
  final Set<int> _processingLeaves = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLeaves());
  }

  Future<void> _loadLeaves() async {
    if (!mounted) return;
    try {
      final res  = await VSScope.of(context).client.leavePending();
      final raw  = res['data'] ?? res;
      final list = (raw is List ? raw : (raw['leaves'] ?? raw['data'] ?? [])) as List;
      if (mounted) setState(() { _pendingLeaves = list; _leavesLoaded = true; });
    } catch (_) {
      if (mounted) setState(() => _leavesLoaded = true);
    }
  }

  Future<void> _handleLeave(int id, String status) async {
    if (_processingLeaves.contains(id)) return;
    setState(() => _processingLeaves.add(id));
    try {
      await VSScope.of(context).client.leaveUpdateStatus(id, status);
      if (!mounted) return;
      setState(() {
        _pendingLeaves.removeWhere((l) => l['id'] == id);
        _processingLeaves.remove(id);
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(status == 'approved' ? '✓ Leave approved' : '✗ Leave rejected'),
        backgroundColor: status == 'approved' ? VSColors.green : VSColors.red,
        behavior: SnackBarBehavior.floating,
      ));
    } catch (_) {
      if (mounted) setState(() => _processingLeaves.remove(id));
    }
  }

  void _refresh() {
    setState(() {
      _refreshKey++;
      _leavesLoaded  = false;
      _pendingLeaves = [];
    });
    _loadLeaves();
  }

  @override
  Widget build(BuildContext context) {
    final client = VSScope.of(context).client;

    return VSFutureScreen<Map<String, dynamic>>(
      key: ValueKey(_refreshKey),
      // Safe future: always succeeds — returns empty data if backend is down
      future: () async {
        try {
          return await client.dashboard();
        } catch (_) {
          return <String, dynamic>{'data': {}};
        }
      },
      skeletonRows: 7,
      builder: (res) {
        final d               = (res['data'] ?? res) as Map<String, dynamic>;
        final stats           = (d['stats']            ?? {}) as Map<String, dynamic>;
        final notices         = (d['recent_notices']   ?? []) as List;
        final recentStudents  = (d['recent_students']  ?? []) as List;
        final recentEmployees = (d['recent_employees'] ?? d['recent_staff'] ?? []) as List;

        final totalStudents = stats['total_students']  ?? 0;
        final totalStaff    = stats['total_teachers']  ?? stats['total_employees'] ?? 0;
        final totalParents  = stats['total_parents']   ?? 0;
        final totalClasses  = stats['total_classes']   ?? 0;
        final totalSections = stats['total_sections']  ?? 0;
        final totalAdmins   = stats['total_admins']    ?? 0;
        final monthlyCol    = stats['monthly_collection'] ?? stats['total_collection'] ?? 0;
        final pendingFees   = stats['pending_fees']    ?? 0;
        final todayCol      = stats['today_collection'] ?? 0;
        final stuAttPct     = stats['today_student_attendance'] ?? stats['attendance_percentage'];
        final staffAttPct   = stats['today_staff_attendance'];
        final session       = (stats['academic_session'] ?? d['academic_session'] ?? '').toString();

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // ── 1. Welcome card ──────────────────────────────────
              VSGlowCard(
                color: VSColors.red,
                child: Row(children: [
                  Container(
                    width: 52, height: 52,
                    decoration: BoxDecoration(
                      color: VSColors.red.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: VSColors.red.withValues(alpha: 0.28)),
                    ),
                    alignment: Alignment.center,
                    child: Text(widget.user.initials,
                        style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: VSColors.red)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                    Text('Admin Dashboard',
                        style: GoogleFonts.outfit(
                            fontSize: 11, color: VSColors.sub)),
                    Text(widget.user.name,
                        style: GoogleFonts.outfit(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: VSColors.text)),
                    const SizedBox(height: 6),
                    Row(children: [
                      const VSPill(label: '🛡 Admin', color: VSColors.red),
                      if (session.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        VSPill(label: session, color: VSColors.blue),
                      ],
                    ]),
                  ])),
                  GestureDetector(
                    onTap: _refresh,
                    child: Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(
                        color: VSColors.red.withValues(alpha: 0.09),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.refresh_outlined,
                          color: VSColors.red, size: 16),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 20),

              // ── 2. KPI strip ────────────────────────────────────
              const VSSectionLabel(label: 'Today at a Glance'),
              SizedBox(
                height: 96,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _KpiCard(
                      emoji: '🎓', label: 'Students',
                      value: stuAttPct != null ? '$stuAttPct%' : '--',
                      sub: 'present today', color: VSColors.teal,
                    ),
                    _KpiCard(
                      emoji: '👥', label: 'Staff',
                      value: staffAttPct != null ? '$staffAttPct%' : '--',
                      sub: 'present today', color: VSColors.blue,
                    ),
                    _KpiCard(
                      emoji: '💰', label: 'Collected',
                      value: 'Rs.$todayCol',
                      sub: 'fees today', color: VSColors.green,
                    ),
                    _KpiCard(
                      emoji: '⏳', label: 'Approvals',
                      value: _leavesLoaded
                          ? '${_pendingLeaves.length}'
                          : '…',
                      sub: 'pending leaves', color: VSColors.orange,
                      onTap: () =>
                          VSScope.switchTab(context, 'admin_leave'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // ── 3. School Overview grid ──────────────────────────
              const VSSectionLabel(label: 'School Overview'),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 2.6,
                children: [
                  _StatCard(label: 'Students',  value: '$totalStudents', icon: '🎓', color: VSColors.teal),
                  _StatCard(label: 'Staff',     value: '$totalStaff',    icon: '👥', color: VSColors.blue),
                  _StatCard(label: 'Parents',   value: '$totalParents',  icon: '👪', color: VSColors.green),
                  _StatCard(label: 'Classes',   value: '$totalClasses',  icon: '🏫', color: VSColors.orange),
                  _StatCard(label: 'Sections',  value: '$totalSections', icon: '📚', color: VSColors.yellow),
                  _StatCard(label: 'Admins',    value: '$totalAdmins',   icon: '🛡', color: VSColors.red),
                ],
              ),
              const SizedBox(height: 20),

              // ── 4. Fee Summary ───────────────────────────────────
              const VSSectionLabel(label: 'Fee Summary'),
              Row(children: [
                Expanded(child: _FeeChip(
                  label: 'Monthly Collected', value: 'Rs. $monthlyCol',
                  color: VSColors.green,
                  icon: Icons.arrow_upward_rounded,
                )),
                const SizedBox(width: 10),
                Expanded(child: _FeeChip(
                  label: 'Pending', value: 'Rs. $pendingFees',
                  color: VSColors.orange,
                  icon: Icons.hourglass_top_rounded,
                )),
              ]),
              const SizedBox(height: 20),

              // ── 5. Quick Actions ─────────────────────────────────
              const VSSectionLabel(label: 'Quick Actions'),
              VSCard(
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  // Row 1
                  Row(children: [
                    VSQuickAction(
                      icon: Icons.people_outline, label: 'Students',
                      color: VSColors.teal,
                      onTap: () => VSScope.switchTab(context, 'students'),
                    ),
                    VSQuickAction(
                      icon: Icons.badge_outlined, label: 'Staff',
                      color: VSColors.blue,
                      onTap: () => VSScope.switchTab(context, 'admin_people'),
                    ),
                    VSQuickAction(
                      icon: Icons.checklist_outlined, label: 'Attendance',
                      color: VSColors.green,
                      onTap: () => VSScope.pushPage(context, 'Attendance',
                          const AttendanceScreen(role: 'admin'), scrollable: false),
                    ),
                    VSQuickAction(
                      icon: Icons.campaign_outlined, label: 'Notices',
                      color: VSColors.orange,
                      onTap: () => VSScope.switchTab(context, 'admin_notices'),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  // Row 2
                  Row(children: [
                    VSQuickAction(
                      icon: Icons.campaign_rounded, label: 'Broadcast',
                      color: VSColors.red,
                      onTap: () => _openBroadcast(context, client),
                    ),
                    VSQuickAction(
                      icon: Icons.fact_check_outlined, label: 'Approvals',
                      color: VSColors.purple,
                      onTap: () => VSScope.switchTab(context, 'admin_leave'),
                    ),
                    VSQuickAction(
                      icon: Icons.qr_code_scanner_rounded, label: 'QR Scan',
                      color: VSColors.teal,
                      onTap: () => VSScope.pushPage(context, 'QR Check-in',
                          const QRScannerScreen()),
                    ),
                    VSQuickAction(
                      icon: Icons.settings_outlined, label: 'Settings',
                      color: VSColors.sub,
                      onTap: () => VSScope.pushPage(context, 'Settings',
                          SettingsScreen(user: widget.user)),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  // Row 3
                  Row(children: [
                    VSQuickAction(
                      icon: Icons.payments_outlined, label: 'Fees',
                      color: VSColors.green,
                      onTap: () => VSScope.pushPage(context, 'Fees',
                          const FeesScreen(role: 'admin')),
                    ),
                    VSQuickAction(
                      icon: Icons.calendar_month_outlined, label: 'Calendar',
                      color: VSColors.blue,
                      onTap: () => VSScope.pushPage(context, 'Calendar',
                          const CalendarScreen()),
                    ),
                    VSQuickAction(
                      icon: Icons.directions_bus_outlined, label: 'Transport',
                      color: VSColors.orange,
                      onTap: () => VSScope.pushPage(context, 'Transport',
                          const TransportScreen()),
                    ),
                    VSQuickAction(
                      icon: Icons.library_books_outlined, label: 'Library',
                      color: VSColors.violet,
                      onTap: () => VSScope.pushPage(context, 'Library',
                          const LibraryScreen()),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  // Row 4
                  Row(children: [
                    VSQuickAction(
                      icon: Icons.school_outlined, label: 'Higher Ed',
                      color: VSColors.violet,
                      onTap: () => VSScope.pushPage(context, 'Higher Education',
                          const HigherEdScreen(), scrollable: false),
                    ),
                    VSQuickAction(
                      icon: Icons.schedule_outlined, label: 'Timetable',
                      color: VSColors.teal,
                      onTap: () => VSScope.pushPage(context, 'Timetable',
                          const TimetableScreen()),
                    ),
                    VSQuickAction(
                      icon: Icons.assignment_outlined, label: 'Homework',
                      color: VSColors.blue,
                      onTap: () => VSScope.pushPage(context, 'Homework',
                          const HomeworkScreen(role: 'admin')),
                    ),
                    VSQuickAction(
                      icon: Icons.quiz_outlined, label: 'Exams',
                      color: VSColors.amber,
                      onTap: () => VSScope.pushPage(context, 'Exams',
                          const ExamListScreen()),
                    ),
                  ]),
                ]),
              ),
              const SizedBox(height: 20),

              // ── 6. Pending Leave Pipeline ────────────────────────
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(children: [
                  Text('⚡ PENDING APPROVALS',
                      style: GoogleFonts.outfit(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: VSColors.sub,
                          letterSpacing: 0.8)),
                  if (_leavesLoaded && _pendingLeaves.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: VSColors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text('${_pendingLeaves.length}',
                          style: GoogleFonts.outfit(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: VSColors.orange)),
                    ),
                  ],
                  const Spacer(),
                  GestureDetector(
                    onTap: () => VSScope.switchTab(context, 'admin_leave'),
                    child: Text('See all →',
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: VSColors.teal,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
              if (!_leavesLoaded)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: Center(
                      child: SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: VSColors.teal))),
                )
              else if (_pendingLeaves.isEmpty)
                const VSEmptyState(
                  icon: Icons.event_available_outlined,
                  title: 'No pending approvals',
                  subtitle: 'All leave requests are processed',
                )
              else
                ..._pendingLeaves.take(3).map((leave) {
                  final id    = (leave['id'] as int?) ?? 0;
                  final name  = (leave['employee_name'] ??
                      leave['user_name'] ?? leave['name'] ?? 'Staff').toString();
                  final desig = (leave['designation'] ?? leave['role'] ?? 'Staff').toString();
                  final cat   = (leave['category'] ??
                      leave['leave_type'] ?? leave['type'] ?? 'Leave').toString();
                  final from  = (leave['from_date'] ?? leave['start_date'] ?? '').toString();
                  final to    = (leave['to_date']   ?? leave['end_date']   ?? from).toString();
                  final days  = leave['days'] ?? leave['total_days'];
                  final reason= (leave['reason'] ?? leave['description'] ?? '').toString();
                  final ini   = name.trim().split(' ').take(2)
                      .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
                  final proc  = _processingLeaves.contains(id);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: VSColors.card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: VSColors.orange.withValues(alpha: 0.22)),
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Row(children: [
                          Container(
                            width: 38, height: 38,
                            decoration: BoxDecoration(
                              color: VSColors.orange.withValues(alpha: 0.13),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            alignment: Alignment.center,
                            child: Text(ini,
                                style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: VSColors.orange)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(name,
                                style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: VSColors.text)),
                            Text('$desig · $cat',
                                style: GoogleFonts.outfit(
                                    fontSize: 11, color: VSColors.sub)),
                          ])),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: VSColors.orange.withValues(alpha: 0.11),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              from == to
                                  ? from
                                  : '$from–$to${days != null ? ' (${days}d)' : ''}',
                              style: GoogleFonts.outfit(
                                  fontSize: 10,
                                  color: VSColors.orange,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ]),
                        if (reason.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            '"${reason.length > 90 ? '${reason.substring(0, 90)}…' : reason}"',
                            style: GoogleFonts.outfit(
                                fontSize: 11,
                                color: VSColors.sub,
                                fontStyle: FontStyle.italic),
                          ),
                        ],
                        const SizedBox(height: 10),
                        proc
                            ? const Center(
                                child: SizedBox(
                                    width: 18, height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: VSColors.teal)))
                            : Row(children: [
                                _InlineBtn(
                                  label: '✓ Approve',
                                  color: VSColors.green,
                                  onTap: () => _handleLeave(id, 'approved'),
                                ),
                                const SizedBox(width: 8),
                                _InlineBtn(
                                  label: '✗ Reject',
                                  color: VSColors.red,
                                  onTap: () => _handleLeave(id, 'rejected'),
                                ),
                              ]),
                      ]),
                    ),
                  );
                }),

              const SizedBox(height: 20),

              // ── 7. Recent People ─────────────────────────────────
              if (recentStudents.isNotEmpty || recentEmployees.isNotEmpty) ...[
                Row(children: [
                  const Expanded(
                      child: VSSectionLabel(label: 'Recent People')),
                  GestureDetector(
                    onTap: () => VSScope.switchTab(context, 'students'),
                    child: Text('All →',
                        style: GoogleFonts.outfit(
                            fontSize: 12,
                            color: VSColors.teal,
                            fontWeight: FontWeight.w600)),
                  ),
                ]),
                VSCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 4, vertical: 8),
                  child: Column(children: [
                    ...recentStudents.take(2).map((s) {
                      final nm  = (s['name'] ?? 'Student').toString();
                      final cls = (s['class_name'] ?? s['class'] ?? 'Student').toString();
                      final ini = nm.trim().split(' ').take(2)
                          .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
                      return _PersonTile(
                          initials: ini, name: nm, sub: cls,
                          color: VSColors.teal);
                    }),
                    ...recentEmployees.take(2).map((e) {
                      final nm   = (e['name'] ?? 'Employee').toString();
                      final role = (e['designation'] ?? 'Employee').toString();
                      final ini  = nm.trim().split(' ').take(2)
                          .map((w) => w.isNotEmpty ? w[0] : '').join().toUpperCase();
                      return _PersonTile(
                          initials: ini, name: nm, sub: role,
                          color: VSColors.blue);
                    }),
                  ]),
                ),
                const SizedBox(height: 20),
              ],

              // ── 8. Recent Notices ────────────────────────────────
              Row(children: [
                const Expanded(
                    child: VSSectionLabel(label: 'Recent Notices')),
                GestureDetector(
                  onTap: () =>
                      VSScope.switchTab(context, 'admin_notices'),
                  child: Text('Post →',
                      style: GoogleFonts.outfit(
                          fontSize: 12,
                          color: VSColors.teal,
                          fontWeight: FontWeight.w600)),
                ),
              ]),
              if (notices.isEmpty)
                const VSEmptyState(
                  icon: Icons.campaign_outlined,
                  title: 'No notices yet',
                  subtitle: 'Tap "Post →" to publish the first notice',
                )
              else
                ...notices.take(3).map((n) {
                  final title  = (n['title'] ?? '').toString();
                  final date   = (n['notice_date'] ?? n['date'] ??
                          n['created_at'] ?? '')
                      .toString();
                  final cat    = (n['category'] ?? n['type'] ?? 'General').toString();
                  final urgent = (n['is_urgent'] ?? n['urgent'] ?? false) == true;
                  final id     = n['id'];
                  final short  = date.length > 10 ? date.substring(0, 10) : date;

                  return GestureDetector(
                    onTap: id != null
                        ? () => VSScope.push(context,
                            NoticeDetailScreen(
                                noticeId: id as int, title: title))
                        : null,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: VSCard(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        child: Row(children: [
                          Container(
                            width: 36, height: 36,
                            decoration: BoxDecoration(
                              color: (urgent
                                      ? VSColors.orange
                                      : VSColors.teal)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Center(child: Text(
                                urgent ? '⚠️' : '📢',
                                style: const TextStyle(fontSize: 16))),
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(title,
                                style: GoogleFonts.outfit(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: VSColors.text)),
                            Text('$short · $cat',
                                style: GoogleFonts.outfit(
                                    fontSize: 11, color: VSColors.sub)),
                          ])),
                          if (urgent)
                            const VSPill(label: 'Urgent', color: VSColors.red),
                          const Icon(Icons.chevron_right_rounded,
                              color: VSColors.muted, size: 16),
                        ]),
                      ),
                    ),
                  );
                }),
            ],
          ),
        );
      },
    );
  }

  void _openBroadcast(BuildContext context, dynamic client) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VSColors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => AdminBroadcastSheet(client: client),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Private widgets
// ─────────────────────────────────────────────────────────────────────────────

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.emoji,
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
    this.onTap,
  });
  final String emoji, label, value, sub;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          width: 126,
          margin: const EdgeInsets.only(right: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: VSColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.25)),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              Expanded(
                  child: Text(label,
                      style: GoogleFonts.outfit(
                          fontSize: 11, color: VSColors.sub),
                      overflow: TextOverflow.ellipsis)),
            ]),
            const SizedBox(height: 6),
            Text(value,
                style: GoogleFonts.outfit(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: color)),
            Text(sub,
                style:
                    GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
          ]),
        ),
      );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label, value, icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: VSColors.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: VSColors.border),
        ),
        child: Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Center(
                child: Text(icon, style: const TextStyle(fontSize: 15))),
          ),
          const SizedBox(width: 8),
          Expanded(
              child:
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: GoogleFonts.outfit(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: color)),
            Text(label,
                style: GoogleFonts.outfit(
                    fontSize: 9, color: VSColors.sub)),
          ])),
        ]),
      );
}

class _FeeChip extends StatelessWidget {
  const _FeeChip({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });
  final String label, value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Container(
            width: 34, height: 34,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 17),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value,
                style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: color)),
            Text(label,
                style:
                    GoogleFonts.outfit(fontSize: 10, color: VSColors.muted)),
          ])),
        ]),
      );
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({
    required this.initials,
    required this.name,
    required this.sub,
    required this.color,
  });
  final String initials, name, sub;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(children: [
          Container(
            width: 38, height: 38,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: color.withValues(alpha: 0.22)),
            ),
            alignment: Alignment.center,
            child: Text(initials,
                style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: color)),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: VSColors.text)),
            Text(sub,
                style: GoogleFonts.outfit(
                    fontSize: 11, color: VSColors.sub)),
          ])),
          const Icon(Icons.chevron_right_rounded,
              color: VSColors.muted, size: 18),
        ]),
      );
}

class _InlineBtn extends StatelessWidget {
  const _InlineBtn({
    required this.label,
    required this.color,
    required this.onTap,
  });
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: color.withValues(alpha: 0.22)),
            ),
            alignment: Alignment.center,
            child: Text(label,
                style: GoogleFonts.outfit(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: color)),
          ),
        ),
      );
}
