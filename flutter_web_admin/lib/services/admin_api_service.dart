import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/waste_report.dart';

class AdminApiService {
  static const String baseUrl = 'http://localhost:3000';
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  AdminApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'admin_jwt_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  // Authentication
  Future<Map<String, dynamic>> adminLogin(String email, String password) async {
    final response = await _dio.post('/admin/login', data: {
      'email': email,
      'password': password,
    });
    return response.data;
  }

  // Report operations
  Future<List<WasteReport>> getReports() async {
    final response = await _dio.get('/reports');
    return (response.data as List)
        .map((json) => WasteReport.fromJson(json))
        .toList();
  }

  Future<WasteReport> updateReportStatus(int reportId, String status) async {
    final response = await _dio.put('/admin/reports/$reportId', data: {
      'status': status,
    });
    return WasteReport.fromJson(response.data);
  }

  // Storage helpers
  Future<void> saveAdminToken(String token) async {
    await _storage.write(key: 'admin_jwt_token', value: token);
  }

  Future<String?> getAdminToken() async {
    return await _storage.read(key: 'admin_jwt_token');
  }

  Future<void> clearAdminToken() async {
    await _storage.delete(key: 'admin_jwt_token');
  }
}