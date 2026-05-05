import 'package:dio/dio.dart';
import '../storage/secure_storage.dart';
import 'api_endpoints.dart';

class ApiClient {
  late final Dio _dio;

  ApiClient(String subdomain) {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiEndpoints.baseUrl(subdomain),
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 20),
        headers: {
          'Accept':       'application/json',
          'Content-Type': 'application/json',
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
  }

  // ── Auth ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> login({
    required String login,
    required String password,
    String deviceName = 'vidyasetu_mobile',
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

  // ── Attendance ────────────────────────────────────────────────────
  Future<Map<String, dynamic>> attendance({String? month}) async {
    final res = await _dio.get(
      ApiEndpoints.attendance,
      queryParameters: month != null ? {'month': month} : null,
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

  // ── Fees ──────────────────────────────────────────────────────────
  Future<Map<String, dynamic>> fees() async {
    final res = await _dio.get(ApiEndpoints.fees);
    return res.data as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> feesSummary() async {
    final res = await _dio.get(ApiEndpoints.feesSummary);
    return res.data as Map<String, dynamic>;
  }

  // ── Timetable ─────────────────────────────────────────────────────
  Future<Map<String, dynamic>> timetable({String? day}) async {
    final res = await _dio.get(
      ApiEndpoints.timetable,
      queryParameters: day != null ? {'day': day} : null,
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

  // ── Students ──────────────────────────────────────────────────────
  Future<Map<String, dynamic>> students({int page = 1}) async {
    final res = await _dio.get(ApiEndpoints.students, queryParameters: {'page': page});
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
}
