// lib/screens/clean_map_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:collection'; // Needed for HashMap

import '../../providers/reports_provider.dart';
import '../../models/waste_report.dart';
import '../../utils/app_theme.dart';

class CleanMapScreen extends StatefulWidget {
  const CleanMapScreen({super.key});

  @override
  State<CleanMapScreen> createState() => _CleanMapScreenState();
}

class _CleanMapScreenState extends State<CleanMapScreen> {
  GoogleMapController? _mapController;
  int _currentIndex = 1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ReportsProvider>(context, listen: false).initialize();
    });
  }
  
  // Method to get user location and center the map
  Future<void> _centerOnUserLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission != LocationPermission.whileInUse && permission != LocationPermission.always) {
          return; // User denied permissions
        }
      }
      
      final Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(position.latitude, position.longitude),
          15.0,
        ),
      );
    } catch (e) {
      print("Error getting location: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CleanMap'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/home'),
        ),
      ),
      body: Consumer<ReportsProvider>(
        builder: (context, reportsProvider, _) {
          if (reportsProvider.isLoading && reportsProvider.reports.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final groupedReports = _groupReportsByLocation(reportsProvider.reports);

          return Column(
            children: [
              // Status legend
              Container(
                padding: const EdgeInsets.all(16),
                color: Colors.white,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildLegendItem('Reported', Colors.red),
                    _buildLegendItem('In Progress', Colors.orange),
                    _buildLegendItem('Resolved', Colors.green),
                  ],
                ),
              ),
              
              // Map
              Expanded(
                child: GoogleMap(
                  onMapCreated: (GoogleMapController controller) {
                    _mapController = controller;
                    _centerOnUserLocation();
                  },
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(20.5937, 78.9629), // Fallback location (India)
                    zoom: 5,
                  ),
                  markers: _buildMarkers(groupedReports),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() => _currentIndex = index);
          switch (index) {
            case 0:
              context.go('/home');
              break;
            case 1:
              // Already here
              break;
            case 2:
              context.go('/leaderboard');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: 'CleanMap'),
          BottomNavigationBarItem(icon: Icon(Icons.leaderboard), label: 'Leaderboard'),
        ],
      ),
    );
  }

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

  Set<Marker> _buildMarkers(Map<LatLng, List<WasteReport>> groupedReports) {
    return groupedReports.entries.map((entry) {
      final location = entry.key;
      final reportsForLocation = entry.value;
      // Sort by date to get the newest report for marker color
      reportsForLocation.sort((a, b) => b.reportedAt.compareTo(a.reportedAt));
      final newestReport = reportsForLocation.first;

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
          title: '${reportsForLocation.length} report(s) here',
          snippet: 'Status: ${newestReport.status}. Click for list.',
        ),
        onTap: () => _showReportListForLocation(context, reportsForLocation),
      );
    }).toSet();
  }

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
                      title: Text('Report by ${report.reporterName}'),
                      subtitle: Text('Status: ${report.status} on ${_formatDate(report.reportedAt)}'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: () {
                        Navigator.pop(context); // Close the list sheet
                        _showReportDetails(report); // Open the details sheet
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

  // --- CORRECTED FUNCTION ---
  void _showReportDetails(WasteReport report) {
    showModalBottomSheet(
      context: context,
      // 1. Allow the sheet to be scrollable and take up more height
      isScrollControlled: true,
      builder: (context) {
        // Use a Wrap with a SingleChildScrollView for better responsiveness
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Report Details',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                ),
                const Divider(height: 24),

                _buildDetailRow(context, Icons.confirmation_number, 'Report ID', '#${report.id}'),
                _buildDetailRow(
                  context,
                  _getStatusIcon(report.status),
                  'Status',
                  report.status,
                  statusColor: _getStatusColor(report.status),
                ),
                _buildDetailRow(context, Icons.person, 'Reported By', report.reporterName),
                _buildDetailRow(context, Icons.calendar_today, 'Date', _formatDate(report.reportedAt)),
                const SizedBox(height: 16),
                
                if (report.imageUrl != null && report.imageUrl!.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.network(
                      report.imageUrl!,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, loadingProgress) {
                        if (loadingProgress == null) return child;
                        return const Center(child: CircularProgressIndicator());
                      },
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.broken_image, 
                        size: 50, 
                        color: Colors.grey
                      ),
                    ),
                  )
                else
                  Container(
                    height: 150,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Center(
                      child: Text('No Image Available', style: TextStyle(color: Colors.grey)),
                    ),
                  ),

                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('CLOSE'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // --- NEW HELPER WIDGET ---
  Widget _buildDetailRow(BuildContext context, IconData icon, String label, String value, {Color? statusColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: statusColor ?? Theme.of(context).primaryColor, size: 20),
          const SizedBox(width: 16),
          Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: TextStyle(color: statusColor ?? Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  // --- EXISTING HELPER METHODS ---
  Widget _buildLegendItem(String status, Color color) {
    return Row(
      children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(status, style: const TextStyle(fontSize: 12)),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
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