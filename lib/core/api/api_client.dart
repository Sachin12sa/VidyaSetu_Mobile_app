import 'dart:io';
import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter/foundation.dart';
import '../storage/secure_storage.dart';
import 'api_endpoints.dart';

class ApiClient {
  late final Dio _dio;

  ApiClient(String subdomain) {
    // When hitting the server by raw IP (physical device on WiFi), we must
    // pass a Host header so Herd routes to the correct virtual host and
    // stancl/tenancy can resolve the tenant by domain.
    final extraHeaders = ApiEndpoints.kUseLocalIp
        ? {'Host': '$subdomain.yoursaas.test'}
        : <String, String>{};

    _dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl(subdomain),
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept':       'application/json',
          'Content-Type': 'application/json',
          ...extraHeaders,
        },
      ),
    );

    // ── Auth interceptor — attach Bearer token ────────────────────
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await VSStorage.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          if (error.response?.statusCode == 401) {
            await VSStorage.deleteToken();
          }
          handler.next(error);
        },
      ),
    );

    // ── Local dev SSL bypass ───────────────────────────────────────
    // When using a raw IP address (kUseLocalIp = true), Herd's SSL cert
    // is issued for *.yoursaas.test, not the IP — so the handshake fails.
    // We bypass cert validation in debug builds only. NEVER in production.
    if (ApiEndpoints.kUseLocalIp && kDebugMode) {
      (_dio.httpClientAdapter as IOHttpClientAdapter).createHttpClient = () {
        final client = HttpClient();
        client.badCertificateCallback = (cert, host, port) => true;
        return client;
      };
    }
  }

  // ── Auth ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login({
    required String login,
    required String password,
    String deviceName = 'shikshara_mobile',
  }) async {
    final res = await _dio.post(ApiEndpoints.login, data: {
      'login':       login,
      'password':    password,
      'device_name': deviceName,
    });
    return res.data as Map<String, dynamic>;
  }

  Future<void> logout() async {
    try { await _dio.post(ApiEndpoints.logout); } catch (_) {}
  }

  Future<void> updateFcmToken(String token) async {
    try {
      await _dio.post(ApiEndpoints.updateFcm, data: {'fcm_token': token});
    } catch (_) {} // silently ignore — non-critical
  }

  Future<Map<String, dynamic>> me() async {
    final res = await _dio.get(ApiEndpoints.me);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String newPasswordConfirmation,
  }) async {
    final res = await _dio.post(ApiEndpoints.changePassword, data: {
      'current_password':              currentPassword,
      'new_password':                  newPassword,
      'new_password_confirmation':     newPasswordConfirmation,
    });
    return res.data as Map<String, dynamic>;
  }

  // ── Dashboard ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> dashboard() async {
    final res = await _dio.get(ApiEndpoints.dashboard);
    return res.data as Map<String, dynamic>;
  }

  // ── Notices ───────────────────────────────────────────────────────
  Future<Map<String, dynamic>> notices({int page = 1}) async {
    final res = await _dio.get(ApiEndpoints.notices, queryParameters: {'page': page});
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> noticeDetail(int id) async {
    final res = await _dio.get(ApiEndpoints.notice(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> postNotice({
    required String title,
    required String message,
    String? category,
    bool isUrgent  = false,
    String? target,          // 'all' | 'students' | 'parents' | 'teachers' | comma-list
  }) async {
    final res = await _dio.post(ApiEndpoints.notices, data: {
      'title':     title,
      'message':   message,
      if (category != null) 'category': category,
      'is_urgent': isUrgent,
      if (target != null && target.isNotEmpty) 'target': target,
    });
    return res.data as Map<String, dynamic>;
  }

  Future<void> deleteNotice(int id) async {
    await _dio.delete(ApiEndpoints.notice(id));
  }

  // ── Attendance ────────────────────────────────────────────────────
  Future<Map<String, dynamic>> attendance({String? month, int? studentId}) async {
    final params = <String, dynamic>{};
    if (month     != null) params['month']      = month;
    if (studentId != null) params['student_id'] = studentId;
    final res = await _dio.get(
      ApiEndpoints.attendance,
      queryParameters: params.isNotEmpty ? params : null,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> attendanceSummary() async {
    final res = await _dio.get(ApiEndpoints.attendanceSummary);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> markAttendance(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.attendanceMark, data: data);
    return res.data as Map<String, dynamic>;
  }

  /// Admin/Principal — school-wide attendance for a given date (no class_id required).
  Future<Map<String, dynamic>> attendanceOverview({String? date}) async {
    try {
      final params = date != null ? <String, dynamic>{'date': date} : null;
      final res = await _dio.get(ApiEndpoints.attendanceOverview, queryParameters: params);
      return res.data as Map<String, dynamic>;
    } catch (_) {
      return {'data': {}};
    }
  }

  // ── Fees ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> fees({int? studentId}) async {
    final res = await _dio.get(
      ApiEndpoints.fees,
      queryParameters: studentId != null ? {'student_id': studentId} : null,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> feesSummary() async {
    final res = await _dio.get(ApiEndpoints.feesSummary);
    return res.data as Map<String, dynamic>;
  }

  // ── Timetable ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> timetable({String? day, int? studentId}) async {
    final params = <String, dynamic>{};
    if (day       != null) params['day']        = day;
    if (studentId != null) params['student_id'] = studentId;
    final res = await _dio.get(
      ApiEndpoints.timetable,
      queryParameters: params.isNotEmpty ? params : null,
    );
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> timetableToday() async {
    final res = await _dio.get(ApiEndpoints.timetableToday);
    return res.data as Map<String, dynamic>;
  }

  // ── Exams & Results ───────────────────────────────────────────────
  Future<Map<String, dynamic>> exams() async {
    final res = await _dio.get(ApiEndpoints.exams);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> examResults({int? examId}) async {
    final params = examId != null ? {'exam_id': examId} : null;
    final res = await _dio.get(ApiEndpoints.examResults, queryParameters: params);
    return res.data as Map<String, dynamic>;
  }

  // ── Homework ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> homework({int page = 1}) async {
    final res = await _dio.get(ApiEndpoints.homework, queryParameters: {'page': page});
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> homeworkDetail(int id) async {
    final res = await _dio.get(ApiEndpoints.hwDetail(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> assignHomework(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.homeworkCreate, data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitHomework(int id, Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.hwSubmit(id), data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> homeworkSubmissions(int id) async {
    final res = await _dio.get(ApiEndpoints.hwSubmissions(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> gradeSubmission(int hwId, int subId, Map<String, dynamic> data) async {
    final res = await _dio.put(ApiEndpoints.hwGrade(hwId, subId), data: data);
    return res.data as Map<String, dynamic>;
  }

  // ── Assignments ───────────────────────────────────────────────────
  Future<Map<String, dynamic>> assignments({int page = 1}) async {
    final res = await _dio.get(ApiEndpoints.assignments, queryParameters: {'page': page});
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> assignmentDetail(int id) async {
    final res = await _dio.get(ApiEndpoints.asnDetail(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> createAssignment(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.assignmentsCreate, data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> submitAssignment(int id, Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.asnSubmit(id), data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> assignmentSubmissions(int id) async {
    final res = await _dio.get(ApiEndpoints.asnSubmissions(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> gradeAssignment(int aId, int subId, Map<String, dynamic> data) async {
    final res = await _dio.put(ApiEndpoints.asnGrade(aId, subId), data: data);
    return res.data as Map<String, dynamic>;
  }

  // ── Students ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> students({
    int page = 1,
    int perPage = 500,   // admin needs all students, not just 10
    int? classId,
    int? sectionId,
    String? name,
  }) async {
    final params = <String, dynamic>{'page': page, 'per_page': perPage};
    if (classId   != null) params['class_id']   = classId;
    if (sectionId != null) params['section_id'] = sectionId;
    if (name != null && name.isNotEmpty) params['name'] = name;
    final res = await _dio.get(ApiEndpoints.students, queryParameters: params);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> classesList() async {
    final res = await _dio.get(ApiEndpoints.classes);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> studentDetail(int id) async {
    final res = await _dio.get(ApiEndpoints.student(id));
    return res.data as Map<String, dynamic>;
  }

  // ── Calendar ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> calendar() async {
    final res = await _dio.get(ApiEndpoints.calendar);
    return res.data as Map<String, dynamic>;
  }

  // ── Profile ───────────────────────────────────────────────────────
  Future<Map<String, dynamic>> profile() async {
    final res = await _dio.get(ApiEndpoints.profile);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.profileUpdate, data: data);
    return res.data as Map<String, dynamic>;
  }

  // ── QR Attendance ─────────────────────────────────────────────────
  /// Look up a student by admission_number or id (printed on their QR card).
  Future<Map<String, dynamic>> qrLookup(String code) async {
    final res = await _dio.get(ApiEndpoints.qrLookup(code));
    return res.data as Map<String, dynamic>;
  }

  /// Today's QR-scanned attendance records for the authenticated user.
  Future<Map<String, dynamic>> qrRecentScans() async {
    final res = await _dio.get(ApiEndpoints.qrRecent);
    return res.data as Map<String, dynamic>;
  }

  /// Mark a single student's attendance via QR.
  /// [data] must contain: student_id, class_id, section_id (nullable), date, type
  Future<Map<String, dynamic>> qrMark(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.qrMark, data: data);
    return res.data as Map<String, dynamic>;
  }

  // ── Leave ─────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> leaveList() async {
    final res = await _dio.get(ApiEndpoints.leave);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> leaveCategories() async {
    final res = await _dio.get(ApiEndpoints.leaveCategories);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> leaveApply(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.leaveApply, data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> leavePending() async {
    final res = await _dio.get('${ApiEndpoints.leave}/pending');
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> leaveUpdateStatus(int id, String status, {String? comments}) async {
    final res = await _dio.put(
      '${ApiEndpoints.leave}/$id/status',
      data: {'status': status, if (comments != null) 'comments': comments},
    );
    return res.data as Map<String, dynamic>;
  }

  // ── Library ───────────────────────────────────────────────────────
  Future<Map<String, dynamic>> libraryMyBooks() async {
    final res = await _dio.get(ApiEndpoints.libraryMyBooks);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> librarySearch(String query) async {
    final res = await _dio.get(ApiEndpoints.librarySearch, queryParameters: {'q': query});
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> libraryCatalog({String? q}) async {
    final res = await _dio.get(ApiEndpoints.libraryCatalog,
        queryParameters: q != null && q.isNotEmpty ? {'q': q} : null);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> libraryIssued() async {
    final res = await _dio.get(ApiEndpoints.libraryIssued);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> libraryIssueBook(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.libraryIssue, data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> libraryReturnBook(int issueId) async {
    final res = await _dio.post(ApiEndpoints.libraryReturn(issueId));
    return res.data as Map<String, dynamic>;
  }

  // ── Payslip ───────────────────────────────────────────────────────
  Future<Map<String, dynamic>> payslipList() async {
    final res = await _dio.get(ApiEndpoints.payslip);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> payslipDetail(int id) async {
    final res = await _dio.get(ApiEndpoints.payslipDetail(id));
    return res.data as Map<String, dynamic>;
  }

  // ── Notifications ─────────────────────────────────────────────────
  Future<Map<String, dynamic>> notificationsList() async {
    final res = await _dio.get(ApiEndpoints.notifications);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> notificationsUnreadCount() async {
    final res = await _dio.get(ApiEndpoints.notifUnreadCount);
    return res.data as Map<String, dynamic>;
  }

  // ── Student detail ────────────────────────────────────────────────
  Future<Map<String, dynamic>> studentAttendance(int id) async {
    final res = await _dio.get(ApiEndpoints.studentAttendance(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> studentFeeDetail(int id) async {
    final res = await _dio.get(ApiEndpoints.studentFees(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> fetchFeatures() async {
    final res = await _dio.get(ApiEndpoints.features);
    return res.data as Map<String, dynamic>;
  }

  /// Teacher only — returns assigned subjects + class/section combos.
  Future<Map<String, dynamic>> teachingContext() async {
    final res = await _dio.get(ApiEndpoints.teachingContext);
    return res.data as Map<String, dynamic>;
  }

  // ── Transport ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> transportMyBus() async {
    final res = await _dio.get(ApiEndpoints.transportMyBus);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> transportRoutes() async {
    final res = await _dio.get(ApiEndpoints.transportRoutes);
    return res.data as Map<String, dynamic>;
  }

  // ── Fee Collection ────────────────────────────────────────────────
  Future<Map<String, dynamic>> collectFee(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.feesCollect, data: data);
    return res.data as Map<String, dynamic>;
  }

  // ── Visitors ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> visitorsList() async {
    final res = await _dio.get(ApiEndpoints.visitors);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> logVisitor(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.visitors, data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> checkoutVisitor(int id) async {
    final res = await _dio.put(ApiEndpoints.visitorCheckout(id));
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> visitorPurposes() async {
    final res = await _dio.get(ApiEndpoints.visitorPurposes);
    return res.data as Map<String, dynamic>;
  }

  // ── Admin: Staff management ───────────────────────────────────
  Future<Map<String, dynamic>> staffList({
    int page = 1,
    String? q,
    String? designation,
  }) async {
    final params = <String, dynamic>{'page': page, 'per_page': 200};
    if (q           != null && q.isNotEmpty)           params['q']           = q;
    if (designation != null && designation.isNotEmpty) params['designation'] = designation;

    try {
      // Primary endpoint: /api/v1/staff (added to backend)
      final res = await _dio.get(ApiEndpoints.staff, queryParameters: params);
      return res.data as Map<String, dynamic>;
    } catch (_) {
      // Fallback — some older builds may not have the staff route yet
      return {'data': {'staff': []}};
    }
  }

  Future<Map<String, dynamic>> staffDetail(int id) async {
    final res = await _dio.get(ApiEndpoints.staffMember(id));
    return res.data as Map<String, dynamic>;
  }

  Future<void> staffDelete(int id) async {
    await _dio.delete(ApiEndpoints.staffDelete(id));
  }

  // ── Admin: Broadcast notice ───────────────────────────────────
  Future<Map<String, dynamic>> broadcastNotice(Map<String, dynamic> data) async {
    // Try admin broadcast endpoint; fall back to notices POST (with is_urgent flag)
    try {
      final res = await _dio.post(ApiEndpoints.adminBroadcast, data: data);
      return res.data as Map<String, dynamic>;
    } catch (_) {
      final res = await _dio.post(ApiEndpoints.notices, data: data);
      return res.data as Map<String, dynamic>;
    }
  }

  // ── Admin: Today's KPI ────────────────────────────────────────
  Future<Map<String, dynamic>> adminKpi() async {
    try {
      final res = await _dio.get(ApiEndpoints.adminKpi);
      return res.data as Map<String, dynamic>;
    } catch (_) {
      return {'data': {}};
    }
  }

  // ── Higher Education ──────────────────────────────────────────
  Future<Map<String, dynamic>> higherEdOverview() async {
    try {
      final res = await _dio.get(ApiEndpoints.higherEdOverview);
      return res.data as Map<String, dynamic>;
    } catch (_) {
      return {'data': {}};
    }
  }

  Future<Map<String, dynamic>> higherEdEnrollments({
    int page = 1,
    int? programId,
    int? batchId,
    String? status,
    String? search,
  }) async {
    try {
      final params = <String, dynamic>{'page': page, 'per_page': 30};
      if (programId != null) params['program_id'] = programId;
      if (batchId   != null) params['batch_id']   = batchId;
      if (status    != null && status.isNotEmpty) params['status']  = status;
      if (search    != null && search.isNotEmpty) params['search']  = search;
      final res = await _dio.get(ApiEndpoints.higherEdEnrollments, queryParameters: params);
      return res.data as Map<String, dynamic>;
    } catch (_) {
      return {'data': {'enrollments': []}};
    }
  }

  // ── Chat ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> chatThreads() async {
    final res = await _dio.get(ApiEndpoints.chatThreads);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> chatCreateThread(Map<String, dynamic> data) async {
    final res = await _dio.post(ApiEndpoints.chatThreads, data: data);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> chatMessages(int threadId, {int? beforeId}) async {
    final params = beforeId != null ? {'before_id': beforeId} : null;
    final res = await _dio.get(ApiEndpoints.chatMessages(threadId), queryParameters: params);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> chatSend(int threadId, String message) async {
    final res = await _dio.post(ApiEndpoints.chatSend(threadId), data: {'message': message});
    return res.data as Map<String, dynamic>;
  }

  Future<void> chatMarkRead(int threadId) async {
    try { await _dio.post(ApiEndpoints.chatRead(threadId)); } catch (_) {}
  }

  Future<Map<String, dynamic>> chatUsers({String? q}) async {
    final res = await _dio.get(ApiEndpoints.chatUsers,
        queryParameters: q != null && q.isNotEmpty ? {'q': q} : null);
    return res.data as Map<String, dynamic>;
  }
}
