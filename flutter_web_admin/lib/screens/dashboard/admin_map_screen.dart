// lib/screens/dashboard/admin_map_screen.dart
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';
import '../../models/waste_report.dart';
import '../../providers/admin_reports_provider.dart';
import '../../utils/app_theme.dart';
import 'package:intl/intl.dart';
import 'dart:collection'; // Needed for HashMap

class AdminMapScreen extends StatefulWidget {
  const AdminMapScreen({super.key});

  @override
  State<AdminMapScreen> createState() => _AdminMapScreenState();
}

class _AdminMapScreenState extends State<AdminMapScreen> {
  @override
  Widget build(BuildContext context) {
    return Consumer<AdminReportsProvider>(
      builder: (context, reportsProvider, _) {
        if (reportsProvider.isLoading && reportsProvider.reports.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        final reports = reportsProvider.reports;
        late final CameraPosition initialPosition;

        // 1. Group reports by their unique location (LatLng)
        final groupedReports = _groupReportsByLocation(reports);

        if (reports.isNotEmpty) {
          final latestReport = reports.first;
          initialPosition = CameraPosition(
            target: LatLng(latestReport.latitude, latestReport.longitude),
            zoom: 15.0,
          );
        } else {
          initialPosition = const CameraPosition(
            target: LatLng(20.5937, 78.9629),
            zoom: 5,
          );
        }

        return GoogleMap(
          initialCameraPosition: initialPosition,
          // 2. Build markers from the new grouped locations map
          markers: _buildMarkers(groupedReports),
          myLocationEnabled: true,
          myLocationButtonEnabled: true,
          zoomControlsEnabled: true,
        );
      },
    );
  }

  // Helper method to group reports
  Map<LatLng, List<WasteReport>> _groupReportsByLocation(List<WasteReport> reports) {
    final Map<LatLng, List<WasteReport>> grouped = HashMap();
    for (final report in reports) {
      final location = LatLng(report.latitude, report.longitude);
      if (grouped[location] == null) {
        grouped[location] = [];
      }
      grouped[location]!.add(report);
    }
    return grouped;
  }

  // Rewritten method to build one marker per location
  Set<Marker> _buildMarkers(Map<LatLng, List<WasteReport>> groupedReports) {
    return groupedReports.entries.map((entry) {
      final location = entry.key;
      final reportsForLocation = entry.value;
      final newestReport = reportsForLocation.first; // Reports are pre-sorted

      // Determine marker color based on the newest report's status
      BitmapDescriptor markerColor;
      switch (newestReport.status) {
        case 'Reported':
          markerColor = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
          break;
        case 'In Progress':
          markerColor = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueOrange);
          break;
        case 'Resolved':
          markerColor = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen);
          break;
        default:
          markerColor = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
      }

      return Marker(
        markerId: MarkerId(location.toString()),
        position: location,
        icon: markerColor,
        infoWindow: InfoWindow(
          title: 'Reports at this location',
          snippet: '${reportsForLocation.length} report(s) found. Click to view.',
        ),
        // 3. New onTap action shows a list of reports
        onTap: () => _showReportListForLocation(context, reportsForLocation),
      );
    }).toSet();
  }

  // 4. New function to show a list of reports in a bottom sheet
  void _showReportListForLocation(BuildContext context, List<WasteReport> reports) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${reports.length} Reports at this Location',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Divider(height: 24),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    return ListTile(
                      leading: Icon(_getStatusIcon(report.status), color: _getStatusColor(report.status)),
                      title: Text('Report #${report.id} by ${report.reporterName}'),
                      subtitle: Text('Status: ${report.status}'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: () {
                        Navigator.pop(context); // Close the list sheet
                        _showReportDetails(report); // Show the specific details
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // This function is now used to show details when a user taps an item from the list
  void _showReportDetails(WasteReport report) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Report #${report.id} Details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            // ... your existing details rows
             Row(
              children: [
                const Icon(Icons.person, color: AppTheme.neutralGray),
                const SizedBox(width: 8),
                Text('Reporter: ${report.reporterName}'),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.access_time, color: AppTheme.neutralGray),
                const SizedBox(width: 8),
                Text('Reported: ${_formatDate(report.reportedAt)}'),
              ],
            ),
            if (report.resolvedAt != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.check_circle, color: AppTheme.successGreen),
                  const SizedBox(width: 8),
                  Text('Resolved: ${_formatDate(report.resolvedAt!)}'),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  // Helper methods for styling
  String _formatDate(DateTime? date) {
    if (date == null) return 'N/A';
    return DateFormat('MM/dd/yy hh:mm a').format(date);
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Reported': return AppTheme.errorRed;
      case 'In Progress': return AppTheme.warningYellow;
      case 'Resolved': return AppTheme.successGreen;
      default: return AppTheme.neutralGray;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'Reported': return Icons.report_problem;
      case 'In Progress': return Icons.hourglass_empty;
      case 'Resolved': return Icons.check_circle;
      default: return Icons.help_outline;
    }
  }
}