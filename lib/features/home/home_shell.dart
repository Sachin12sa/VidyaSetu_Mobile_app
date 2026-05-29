import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/services/fcm_service.dart';
import '../../core/storage/secure_storage.dart' show VSStorage;
import '../../core/theme/vs_colors.dart';
import '../../main.dart' show appNavigatorKey;
import '../../shared/widgets/app_header.dart';
import '../../shared/widgets/bottom_tab_bar.dart';
import '../attendance/attendance_screen.dart';
import '../dashboard/student_dashboard.dart';
import '../dashboard/parent_dashboard.dart';
import '../dashboard/teacher_dashboard.dart';
import '../dashboard/admin_dashboard.dart';
import '../dashboard/principal_dashboard.dart';
import '../dashboard/receptionist_dashboard.dart';
import '../dashboard/general_staff_dashboard.dart';
import '../dashboard/librarian_dashboard.dart';
import '../dashboard/accountant_dashboard.dart';
import '../dashboard/super_admin_dashboard.dart';
import '../exam_results/exam_results_screen.dart';
import '../fees/fees_screen.dart';
import '../homework/homework_screen.dart';
import '../notices/notices_screen.dart';
import '../qr_scanner/qr_scanner_screen.dart';
import '../timetable/timetable_screen.dart';
import '../profile/profile_screen.dart';
import '../calendar/calendar_screen.dart';
import '../students/students_screen.dart';
import '../exams/exam_list_screen.dart';
import '../leave/leave_screen.dart';
import '../admin/admin_leave_screen.dart';
import '../admin/admin_notices_screen.dart';
import '../admin/admin_people_screen.dart';
import '../library/library_screen.dart';
import '../payslip/payslip_screen.dart';
import '../notifications/notifications_screen.dart';
import '../settings/settings_screen.dart';
import '../transport/transport_screen.dart';
import '../chat/chat_list_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    Key? key,
    required this.user,
    required this.subdomain,
  }) : super(key: key);

  final UserModel user;
  final String subdomain;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _activeIndex = 0;
  late final ApiClient _client;
  int _notifCount = 0;
  String _schoolName = '';
  Map<String, dynamic> _features     = {};
  Map<String, dynamic> _capabilities = {};

  @override
  void initState() {
    super.initState();
    _client = ApiClient(widget.subdomain);
    // Use school_name from UserModel first (populated at login), else storage
    _schoolName = widget.user.schoolName ?? widget.subdomain.toUpperCase();
    _loadNotifCount();
    _loadFeatures();
    _loadSchoolName();
    _initFcm();
  }

  @override
  void dispose() {
    FcmService.instance.dispose();
    super.dispose();
  }

  void _initFcm() {
    // Initialise push notifications after the first frame so context is ready
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FcmService.instance.init(
        _client,
        navigatorKey: appNavigatorKey,
        onForeground: (title, body, type) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: VSColors.card,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              duration: const Duration(seconds: 4),
              content: Row(children: [
                Container(
                  width: 36, height: 36,
                  decoration: BoxDecoration(
                    color: VSColors.tealBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.notifications_outlined,
                      color: VSColors.teal, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: VSColors.text)),
                    if (body.isNotEmpty)
                      Text(body, style: const TextStyle(
                        fontSize: 11, color: VSColors.sub),
                        maxLines: 2, overflow: TextOverflow.ellipsis),
                  ],
                )),
              ]),
              action: SnackBarAction(
                label: 'View',
                textColor: VSColors.teal,
                onPressed: () {
                  // Bump notif count badge refresh
                  _loadNotifCount();
                },
              ),
            ),
          );
        },
      );
    });
  }

  Future<void> _loadNotifCount() async {
    try {
      final res = await _client.notificationsUnreadCount();
      final count = (res['data']?['count'] ?? 0) as int;
      if (mounted) setState(() => _notifCount = count);
    } catch (_) {}
  }

  Future<void> _loadSchoolName() async {
    try {
      final stored = await VSStorage.getSchoolName();
      if (stored != null && stored.isNotEmpty && mounted) {
        setState(() => _schoolName = stored);
      }
    } catch (_) {}
  }

  Future<void> _loadFeatures() async {
    try {
      final res  = await _client.fetchFeatures();
      final data = (res['data'] ?? {}) as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _features     = Map<String, dynamic>.from(data['features']     ?? {});
          _capabilities = Map<String, dynamic>.from(data['capabilities'] ?? {});
        });
      }
    } catch (_) {
      // Features failed to load — default to open access (don't break the app)
    }
  }

  List<VSTabItem> get _tabs {
    final role = widget.user.tabRole;
    var tabs   = tabsForRole(role);

    // Transport feature: for students, transport is accessible from Quick Actions
    // (no longer replaces a bottom tab — the Timetable tab lives there now).
    // For parents, still replace the chat tab with Bus if transport is enabled.
    if (_features['transport'] == true && role == 'parent') {
      const transportTab = VSTabItem(
        id: 'transport', label: 'Bus', icon: Icons.directions_bus_outlined);
      tabs = tabs.map((t) => t.id == 'chat' ? transportTab : t).toList();
    }
    return tabs;
  }

  Widget _buildHomeDashboard() {
    final u = widget.user;
    switch (u.userType) {
      case 1: return AdminDashboard(user: u);
      case 3: return StudentDashboard(user: u);
      case 4: return ParentDashboard(user: u);
      case 2:
        switch (u.designation) {
          case 'principal':
          case 'vice_principal': return PrincipalDashboard(user: u);
          case 'librarian':      return LibrarianDashboard(user: u);
          case 'accountant':     return AccountantDashboard(user: u);
          case 'receptionist':   return ReceptionistDashboard(user: u);
          default:               return TeacherDashboard(user: u);
        }
      default:
        return StudentDashboard(user: u);
    }
  }

  /// Screens that manage their own scroll via ListView / Expanded — must NOT
  /// be wrapped in SingleChildScrollView or they will throw unbounded height.
  /// Screens that own their own scroll (ListView / TabBarView / Expanded).
  /// These must NOT be wrapped in SingleChildScrollView.
  bool _isExpandedScreen(String tabId) {
    const expandedIds = {
      'chat',
      'admin_leave',
      'admin_people',
      'admin_notices',
      'notifications',
    };
    return expandedIds.contains(tabId);
  }

  Widget _buildScreen(String tabId) {
    switch (tabId) {
      case 'home':        return _buildHomeDashboard();
      case 'attendance':  return AttendanceScreen(role: widget.user.tabRole);
      case 'fees':        return FeesScreen(role: widget.user.tabRole);
      case 'timetable':   return const TimetableScreen();
      case 'notices':     return NoticesScreen(role: widget.user.tabRole);
      case 'homework':    return HomeworkScreen(role: widget.user.tabRole);
      case 'results':     return const ExamResultsScreen();
      case 'qr':          return const QRScannerScreen();
      case 'calendar':    return const CalendarScreen();
      case 'students':      return const StudentsScreen();
      case 'exams':         return const ExamListScreen();
      case 'admin_leave':    return const AdminLeaveScreen();
      case 'admin_people':   return const AdminPeopleScreen();
      case 'admin_notices':  return const AdminNoticesScreen();
      case 'profile':        return ProfileScreen(user: widget.user);
      case 'leave':          return const LeaveScreen();
      case 'library':        return const LibraryScreen();
      case 'payslip':        return const PayslipScreen();
      case 'transport':      return const TransportScreen();
      case 'chat':           return const ChatListScreen();
      case 'notifications':  return const NotificationsScreen();
      case 'settings':       return SettingsScreen(user: widget.user);
      default:               return _buildHomeDashboard();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tabs = _tabs;
    final activeTabId = tabs[_activeIndex].id;

    return VSScope(
      user: widget.user,
      subdomain: widget.subdomain,
      client: _client,
      features:     _features,
      capabilities: _capabilities,
      onTabSwitch: (tabId) {
        final idx = tabs.indexWhere((t) => t.id == tabId);
        if (idx >= 0) setState(() => _activeIndex = idx);
      },
      child: Builder(
        builder: (innerCtx) => Scaffold(
          backgroundColor: VSColors.bg,
          body: Column(
            children: [
              // App header — uses innerCtx so VSScope.of() works inside callbacks
              AppHeader(
                schoolName: _schoolName,
                initials: widget.user.initials,
                notifCount: _notifCount,
                onNotif: () {
                  final notifIdx = tabs.indexWhere((t) => t.id == 'notifications');
                  if (notifIdx >= 0) {
                    setState(() => _activeIndex = notifIdx);
                  } else {
                    VSScope.pushPage(innerCtx, 'Notifications', const NotificationsScreen());
                  }
                },
                onProfile: () {
                  // Avatar opens Settings screen
                  final settingsIdx = tabs.indexWhere((t) => t.id == 'settings');
                  if (settingsIdx >= 0) {
                    setState(() => _activeIndex = settingsIdx);
                  } else {
                    VSScope.pushPage(innerCtx, 'Settings', SettingsScreen(user: widget.user));
                  }
                },
              ),
              // Screen content
              Expanded(
                child: _isExpandedScreen(activeTabId)
                    ? _buildScreen(activeTabId)
                    : SingleChildScrollView(
                        child: _buildScreen(activeTabId),
                      ),
              ),
              // Bottom tab bar
              VSBottomTabBar(
                tabs: tabs,
                activeIndex: _activeIndex,
                onTap: (i) => setState(() => _activeIndex = i),
                accentColor: widget.user.accentColor,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
