import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../models/user.dart';
import '../models/waste_report.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:3000';
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));

    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'jwt_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
    ));
  }

  // Authentication
  Future<Map<String, dynamic>> register(String displayName, String email, String password) async {
    final response = await _dio.post('/auth/register', data: {
      'displayName': displayName,
      'email': email,
      'password': password,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post('/auth/login', data: {
      'email': email,
      'password': password,
    });
    return response.data;
  }

  // User operations
  Future<User> getCurrentUser() async {
    final response = await _dio.get('/users/me');
    return User.fromJson(response.data);
  }

  Future<List<LeaderboardUser>> getLeaderboard() async {
    final response = await _dio.get('/users/leaderboard');
    return (response.data as List)
        .map((json) => LeaderboardUser.fromJson(json))
        .toList();
  }

  // Report operations
  Future<WasteReport> createReport(String imagePath, double longitude, double latitude) async {
    // 2. MODIFY THIS BLOCK
    FormData formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        imagePath,
        // It's good practice to provide the filename
        filename: imagePath.split('/').last,
        // This is the crucial part that solves the error
        contentType: MediaType('image', 'jpeg'),
      ),
      'longitude': longitude.toString(),
      'latitude': latitude.toString(),
    });

    final response = await _dio.post('/reports', data: formData);
    return WasteReport.fromJson(response.data);
  }

  Future<List<WasteReport>> getReports() async {
    final response = await _dio.get('/reports');
    return (response.data as List)
        .map((json) => WasteReport.fromJson(json))
        .toList();
  }

  // Storage helpers
  Future<void> saveToken(String token) async {
    await _storage.write(key: 'jwt_token', value: token);
  }

  Future<String?> getToken() async {
    return await _storage.read(key: 'jwt_token');
  }

  Future<void> clearToken() async {
    await _storage.delete(key: 'jwt_token');
  }
}