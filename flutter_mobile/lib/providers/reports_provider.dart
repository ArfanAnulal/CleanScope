import 'package:flutter/material.dart';
import '../models/waste_report.dart';
import '../services/api_service.dart';
import 'package:dio/dio.dart';
import '../services/socket_service.dart';

class ReportsProvider with ChangeNotifier {
  List<WasteReport> _reports = [];
  bool _isLoading = false;
  String? _error;
  final ApiService _apiService = ApiService();
  final SocketService _socketService = SocketService();

  List<WasteReport> get reports => _reports;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void initialize() {
    _socketService.connect();
    _socketService.onNewReport(_addReport);
    _socketService.onReportUpdated(_updateReport);
    fetchReports();
  }

  Future<void> fetchReports() async {
    _setLoading(true);
    try {
      _reports = await _apiService.getReports();
      _error = null;
    } catch (e) {
      _error = 'Failed to load reports';
    }
    _setLoading(false);
  }

  Future<bool> createReport(String imagePath, double longitude, double latitude) async {
  _setLoading(true);
  _error = null; // Clear previous errors
  notifyListeners();

  try {
    final newReport = await _apiService.createReport(imagePath, longitude, latitude);
    _addReport(newReport);
    _setLoading(false);
    return true;
  } on DioException catch (e) {
    // ---- START DEBUGGING ----
    // This debug output is still very important!
    print('DioException caught while creating report: $e');
    print('Server Response Status Code: ${e.response?.statusCode}');
    print('Server Response Data: ${e.response?.data}');
    // ---- END DEBUGGING ----

    // -- REVISED ERROR HANDLING --
    final responseData = e.response?.data;
    if (responseData != null) {
      if (responseData is Map<String, dynamic> && responseData['error'] is String) {
        // Case 1: The server sent a JSON object like { "error": "message" }
        _error = responseData['error'];
      } else if (responseData is String) {
        // Case 2: The server sent a plain text error
        _error = responseData;
      } else {
        // Fallback for other unexpected response formats
        _error = 'Received an unexpected error format from the server.';
      }
    } else {
      // Fallback for when there is no response body (e.g., network timeout)
      _error = 'Failed to create report. No response from the server.';
    }
    
    _setLoading(false);
    return false;
  }
}

  void _addReport(WasteReport report) {
    _reports.insert(0, report);
    notifyListeners();
  }

  void _updateReport(WasteReport updatedReport) {
    final index = _reports.indexWhere((r) => r.id == updatedReport.id);
    if (index != -1) {
      _reports[index] = updatedReport;
      notifyListeners();
    }
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void dispose() {
    _socketService.disconnect();
    super.dispose();
  }
}