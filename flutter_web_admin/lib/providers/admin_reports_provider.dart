import 'package:flutter/material.dart';
import '../models/waste_report.dart';
import '../services/admin_api_service.dart';
import '../services/socket_service.dart';

class AdminReportsProvider with ChangeNotifier {
  List<WasteReport> _reports = [];
  bool _isLoading = false;
  String? _error;
  final AdminApiService _apiService = AdminApiService();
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

  Future<bool> updateReportStatus(int reportId, String status) async {
    try {
      final updatedReport = await _apiService.updateReportStatus(reportId, status);
      _updateReport(updatedReport);
      return true;
    } catch (e) {
      _error = 'Failed to update report status';
      notifyListeners();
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

  @override
  void dispose() {
    _socketService.disconnect();
    super.dispose();
  }
}