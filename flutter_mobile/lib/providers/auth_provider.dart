import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';
import 'package:dio/dio.dart'; 

class AuthProvider with ChangeNotifier {
  User? _user;
  bool _isLoading = false;
  String? _error;
  final ApiService _apiService = ApiService();

  User? get user => _user;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _user != null;

  Future<void> checkAuthStatus() async {
    _setLoading(true);
    try {
      final token = await _apiService.getToken();
      if (token != null) {
        _user = await _apiService.getCurrentUser();
      }
    } catch (e) {
      await _apiService.clearToken();
    }
    _setLoading(false);
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _error = null;

    try {
      final response = await _apiService.login(email, password);
      await _apiService.saveToken(response['token']);
      _user = User.fromJson(response['user']);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Invalid email or password';
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

 Future<bool> register(String displayName, String email, String password) async {
  _setLoading(true);
  _error = null;
  notifyListeners();

  try {
    final response = await _apiService.register(displayName, email, password);
    await _apiService.saveToken(response['token']);
    _user = User.fromJson(response['user']);
    _setLoading(false);
    notifyListeners();
    return true;
  } on DioException catch (e) {
    // ---- START DEBUGGING ----
    // Add these print statements to see the raw error
    print('DioException caught: $e');
    print('Response data: ${e.response?.data}');
    // ---- END DEBUGGING ----

    if (e.response?.data != null && e.response!.data is Map && e.response!.data['error'] is String) {
      _error = e.response!.data['error'];
    } else {
      _error = 'An unexpected network error occurred.';
    }
    _setLoading(false);
    notifyListeners();
    return false;
  } catch (e) {
    print('Generic exception caught: $e'); // Also good to log other errors
    _error = 'Registration failed due to an unknown error.';
    _setLoading(false);
    notifyListeners();
    return false;
  }
}

  Future<void> logout() async {
    await _apiService.clearToken();
    _user = null;
    notifyListeners();
  }

  Future<void> refreshUser() async {
    try {
      _user = await _apiService.getCurrentUser();
      notifyListeners();
    } catch (e) {
      // Handle error silently
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}