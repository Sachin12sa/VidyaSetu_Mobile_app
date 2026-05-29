class ApiEndpoints {
  ApiEndpoints._();

  static String baseUrl(String subdomain) {
    // Herd/Valet serves *.yoursaas.test over HTTPS only.
    // When testing on an emulator or physical device by raw IP:
    //   - We hit https://{IP}:443 (HTTPS, same port Herd uses)
    //   - The Host header tells Herd which virtual host to serve
    //   - SSL cert won't match the IP — ApiClient bypasses that in debug mode
    if (kUseLocalIp) {
      return 'https://$kLocalIp:$kLocalPort/api/v1/';
    }
    // Local dev (Herd): https://{school}.yoursaas.test/api/v1/
    // Production:       https://{school}.yoursaas.com/api/v1/
    const host = kIsProduction ? 'yoursaas.com' : 'yoursaas.test';
    return 'https://$subdomain.$host/api/v1/';
  }

  // ── Dev flags — edit these when switching environments ──────────
  static const bool kIsProduction = false;   // ← flip to true before app store release
  static const bool kUseLocalIp   = true;    // ← true when testing on emulator or physical device
  // 10.0.2.2  = Android emulator special address → maps to host machine (use this for emulator)
  // 192.168.1.176 = Mac's WiFi LAN IP (use this for a real device on the same WiFi)
  static const String kLocalIp    = '10.0.2.2';
  static const int    kLocalPort  = 443;     // Herd serves HTTPS on port 443

  // ── Auth ──────────────────────────────────────────────────────
  static const login          = 'auth/login';
  static const logout         = 'auth/logout';
  static const me             = 'auth/me';
  static const updateFcm      = 'auth/update-fcm';
  static const changePassword = 'auth/change-password';

  // ── Dashboard ─────────────────────────────────────────────────
  static const dashboard = 'dashboard';

  // ── Notices ───────────────────────────────────────────────────
  static const notices  = 'notices';
  static String notice(int id) => 'notices/$id';

  // ── Attendance ────────────────────────────────────────────────
  static const attendance         = 'attendance';
  static const attendanceSummary  = 'attendance/summary';
  static const attendanceMark     = 'attendance/mark';
  static const attendanceOverview = 'attendance/overview';

  // ── Fees ──────────────────────────────────────────────────────
  static const fees        = 'fees';
  static const feesSummary = 'fees/summary';

  // ── Timetable ─────────────────────────────────────────────────
  static const timetable      = 'timetable';
  static const timetableToday = 'timetable/today';

  // ── Exams ─────────────────────────────────────────────────────
  static const exams        = 'exams';
  static const examResults  = 'exams/results';

  // ── Homework ──────────────────────────────────────────────────
  static const homework         = 'homework';
  static const homeworkCreate   = 'homework';                            // POST
  static String hwDetail(int id)              => 'homework/$id';
  static String hwSubmit(int id)              => 'homework/$id/submit';
  static String hwSubmissions(int id)         => 'homework/$id/submissions';
  static String hwGrade(int hwId, int subId)  => 'homework/$hwId/submissions/$subId/grade';

  // ── Assignments ───────────────────────────────────────────────
  static const assignments         = 'assignments';
  static const assignmentsCreate   = 'assignments';                          // POST
  static String asnDetail(int id)              => 'assignments/$id';
  static String asnSubmit(int id)              => 'assignments/$id/submit';
  static String asnSubmissions(int id)         => 'assignments/$id/submissions';
  static String asnGrade(int aId, int subId)   => 'assignments/$aId/submissions/$subId/grade';

  // ── Calendar ──────────────────────────────────────────────────
  static const calendar = 'calendar';

  // ── Students ──────────────────────────────────────────────────
  static const students = 'students';
  static const classes  = 'classes';
  static String student(int id) => 'students/$id';

  // ── Profile ───────────────────────────────────────────────────
  static const profile          = 'profile';
  static const profileUpdate    = 'profile/update';
  static const teachingContext  = 'me/teaching-context';

  // ── QR Attendance ─────────────────────────────────────────────
  static const qrRecent = 'qr/recent';
  static const qrMark   = 'qr/mark';
  static String qrLookup(String code) => 'qr/$code';

  // ── Leave Management ──────────────────────────────────────────
  static const leave           = 'leave';
  static const leaveApply      = 'leave/apply';
  static const leaveCategories = 'leave/categories';

  // ── Library ───────────────────────────────────────────────────
  static const libraryMyBooks  = 'library';
  static const librarySearch   = 'library/search';
  static const libraryCatalog  = 'library/catalog';
  static const libraryIssued   = 'library/issued';
  static const libraryIssue    = 'library/issue';
  static String libraryReturn(int id) => 'library/return/$id';

  // ── Visitors (receptionist) ───────────────────────────────────
  static const visitors          = 'visitors';
  static const visitorPurposes   = 'visitors/purposes';
  static String visitorCheckout(int id) => 'visitors/$id/checkout';

  // ── Fee collection ────────────────────────────────────────────
  static const feesCollect = 'fees/collect';

  // ── Payslip ───────────────────────────────────────────────────
  static const payslip = 'payslip';
  static String payslipDetail(int id) => 'payslip/$id';

  // ── Notifications ─────────────────────────────────────────────
  static const notifications      = 'notifications';
  static const notifUnreadCount   = 'notifications/unread-count';

  // ── Student detail ────────────────────────────────────────────
  static String studentAttendance(int id) => 'students/$id/attendance';
  static String studentFees(int id)       => 'students/$id/fees';

  // ── Transport ─────────────────────────────────────────────────
  static const transportMyBus = 'transport/my-bus';
  static const transportRoutes = 'transport/routes';

  // ── Features & capabilities ───────────────────────────────────
  static const features = 'features';

  // ── Admin (KPI + Staff + Broadcast) ───────────────────────────
  static const adminKpi       = 'admin/kpi';
  static const adminBroadcast = 'admin/broadcast';
  static const staff          = 'staff';
  static String staffMember(int id) => 'staff/$id';
  static String staffDelete(int id)  => 'staff/$id';

  // ── Higher Education ──────────────────────────────────────────
  static const higherEdOverview     = 'higher-ed/overview';
  static const higherEdEnrollments  = 'higher-ed/enrollments';

  // ── Chat ──────────────────────────────────────────────────────
  static const chatThreads   = 'chat/threads';
  static const chatUsers     = 'chat/users';
  static String chatMessages(int threadId)  => 'chat/threads/$threadId/messages';
  static String chatSend(int threadId)      => 'chat/threads/$threadId/messages';
  static String chatRead(int threadId)      => 'chat/threads/$threadId/read';
}
