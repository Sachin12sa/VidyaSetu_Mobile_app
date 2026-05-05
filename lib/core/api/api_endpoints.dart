class ApiEndpoints {
  ApiEndpoints._();

  static String baseUrl(String subdomain) {
    // Herd/Valet serves *.yoursaas.test over HTTPS — must use https://
    // For direct-IP device testing, set kUseLocalIp = true below
    if (kUseLocalIp) {
      return 'http://$kLocalIp:$kLocalPort/api/v1/';
    }
    // Local dev (Herd): https://{school}.yoursaas.test/api/v1/
    // Production:       https://{school}.yoursaas.com/api/v1/
    const host = kIsProduction ? 'yoursaas.com' : 'yoursaas.test';
    return 'https://$subdomain.$host/api/v1/';
  }

  // ── Dev flags — edit these when switching environments ──────────
  static const bool kIsProduction = false;   // ← flip to true before app store release
  static const bool kUseLocalIp   = false;   // ← true when testing on a physical device over WiFi
  static const String kLocalIp    = '192.168.1.100'; // ← your Mac's WiFi IP (ifconfig | grep "inet ")
  static const int    kLocalPort  = 8000;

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
  static const attendance        = 'attendance';
  static const attendanceSummary = 'attendance/summary';
  static const attendanceMark    = 'attendance/mark';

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
  static const homework       = 'homework';
  static String hwDetail(int id) => 'homework/$id';

  // ── Calendar ──────────────────────────────────────────────────
  static const calendar = 'calendar';

  // ── Students ──────────────────────────────────────────────────
  static const students = 'students';
  static String student(int id) => 'students/$id';

  // ── Profile ───────────────────────────────────────────────────
  static const profile       = 'profile';
  static const profileUpdate = 'profile/update';
}
