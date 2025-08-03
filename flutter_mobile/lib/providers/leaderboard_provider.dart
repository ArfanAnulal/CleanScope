import 'package:flutter/material.dart';
import '../models/user.dart';
import '../services/api_service.dart';

class LeaderboardProvider with ChangeNotifier {
  List<LeaderboardUser> _leaderboard = [];
  bool _isLoading = false;
  String? _error;
  final ApiService _apiService = ApiService();

  List<LeaderboardUser> get leaderboard => _leaderboard;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> fetchLeaderboard() async {
    _setLoading(true);
    try {
      _leaderboard = await _apiService.getLeaderboard();
      _error = null;
    } catch (e) {
      _error = 'Failed to load leaderboard';
    }
    _setLoading(false);
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }
}