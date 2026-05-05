import 'package:flutter/material.dart';
import '../../core/api/api_client.dart';
import '../../core/models/user_model.dart';
import '../../core/providers/vs_scope.dart';
import '../../core/theme/vs_colors.dart';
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

  @override
  void initState() {
    super.initState();
    _client = ApiClient(widget.subdomain);
  }

  List<VSTabItem> get _tabs => tabsForRole(widget.user.tabRole);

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
      case 'students':    return const StudentsScreen();
      case 'exams':       return const ExamListScreen();
      case 'profile':     return ProfileScreen(user: widget.user);
      default:            return _buildHomeDashboard();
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
      child: Scaffold(
        backgroundColor: VSColors.bg,
        body: Column(
          children: [
            // App header
            AppHeader(
              schoolName: widget.subdomain.toUpperCase(),
              initials: widget.user.initials,
              notifCount: 3,
              onProfile: () {
                setState(() => _activeIndex =
                    tabs.indexWhere((t) => t.id == 'profile').clamp(0, tabs.length - 1));
              },
            ),
            // Screen content
            Expanded(
              child: SingleChildScrollView(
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
    );
  }
}
