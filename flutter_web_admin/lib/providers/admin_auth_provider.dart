import 'package:flutter/material.dart';
import '../services/admin_api_service.dart';

class AdminAuthProvider with ChangeNotifier {
  String? _adminEmail;
  bool _isLoading = false;
  String? _error;
  final AdminApiService _apiService = AdminApiService();

  String? get adminEmail => _adminEmail;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _adminEmail != null;

  Future<void> checkAuthStatus() async {
    _setLoading(true);
    try {
      final token = await _apiService.getAdminToken();
      if (token != null) {
        _adminEmail = 'admin@cleanscope.com'; // Mock admin email
      }
    } catch (e) {
      await _apiService.clearAdminToken();
    }
    _setLoading(false);
  }

  Future<bool> login(String email, String password) async {
    _setLoading(true);
    _error = null;

    try {
      final response = await _apiService.adminLogin(email, password);
      await _apiService.saveAdminToken(response['token']);
      _adminEmail = response['admin']['email'];
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Invalid admin credentials';
      _setLoading(false);
      notifyListeners();
      return false;
    }
  }

  Future<void> logout() async {
    await _apiService.clearAdminToken();
    _adminEmail = null;
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}