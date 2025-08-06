import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:go_router/go_router.dart';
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
                  },
                  initialCameraPosition: const CameraPosition(
                    target: LatLng(37.4220, -122.0840), // San Francisco
                    zoom: 12,
                  ),
                  markers: _buildMarkers(reportsProvider.reports),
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
              context.go('/clean-map');
              break;
            case 2:
              context.go('/leaderboard');
              break;
          }
        },
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.map),
            label: 'CleanMap',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.leaderboard),
            label: 'Leaderboard',
          ),
        ],
      ),
    );
  }

  Widget _buildLegendItem(String status, Color color) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          status,
          style: const TextStyle(fontSize: 12),
        ),
      ],
    );
  }

  Set<Marker> _buildMarkers(List<WasteReport> reports) {
    return reports.map((report) {
      Color markerColor;
      switch (report.status) {
        case 'Reported':
          markerColor = Colors.red;
          break;
        case 'In Progress':
          markerColor = Colors.orange;
          break;
        case 'Resolved':
          markerColor = Colors.green;
          break;
        default:
          markerColor = Colors.red;
      }

      return Marker(
        markerId: MarkerId(report.id.toString()),
        position: LatLng(report.latitude, report.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          markerColor == Colors.red ? BitmapDescriptor.hueRed :
          markerColor == Colors.orange ? BitmapDescriptor.hueOrange :
          BitmapDescriptor.hueGreen,
        ),
        infoWindow: InfoWindow(
          title: 'Report by ${report.reporterName}',
          snippet: '${report.status} - ${_formatDate(report.reportedAt)}',
        ),
        onTap: () => _showReportDetails(report),
      );
    }).toSet();
  }

  void _showReportDetails(WasteReport report) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Waste Report Details',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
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
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  Icons.circle,
                  color: report.status == 'Reported' ? Colors.red :
                         report.status == 'In Progress' ? Colors.orange : Colors.green,
                ),
                const SizedBox(width: 8),
                Text('Status: ${report.status}'),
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

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}