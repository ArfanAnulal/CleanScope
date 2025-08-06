// lib/services/api_service.dart

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http_parser/http_parser.dart';

import '../models/user.dart';
import '../models/waste_report.dart';

class ApiService {
  // Use 10.0.2.2 for the Android emulator to connect to your local machine's localhost.
  // For a physical device, use your computer's network IP address.
  static const String baseUrl = 'http://10.0.2.2:3000';
  late final Dio _dio;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  ApiService() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));

    // Add an interceptor to automatically attach the JWT token to every request.
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: 'jwt_token');
        if (token != null) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
    ));
  }

  // --- Authentication ---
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

  // --- User Operations ---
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

  /// Sends a request to the backend to claim a reward.
  ///
  /// The backend should verify the user has enough points, deduct them,
  /// and return the updated user object.
  Future<User> claimReward(String rewardTitle, int pointsCost) async {
    try {
      final response = await _dio.post(
        '/users/claim-reward', // NOTE: You must create this endpoint on your backend server.
        data: {
          'rewardTitle': rewardTitle,
          'pointsCost': pointsCost,
        },
      );
      // The server should return the full, updated user object upon success.
      return User.fromJson(response.data);
    } catch (e) {
      // Rethrow the error to be handled by the calling UI component.
      rethrow;
    }
  }

  // --- Report Operations ---
  Future<WasteReport> createReport(String imagePath, double longitude, double latitude) async {
    FormData formData = FormData.fromMap({
      'image': await MultipartFile.fromFile(
        imagePath,
        filename: imagePath.split('/').last,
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
  
  // --- Secure Storage Helpers ---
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