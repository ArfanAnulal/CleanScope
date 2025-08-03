import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../providers/admin_auth_provider.dart';
import '../../providers/admin_reports_provider.dart';
import '../../models/waste_report.dart';
import '../../utils/app_theme.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminReportsProvider>(context, listen: false).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CleanScope Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<AdminReportsProvider>(context, listen: false).fetchReports();
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final authProvider = Provider.of<AdminAuthProvider>(context, listen: false);
              await authProvider.logout();
              if (mounted) {
                context.go('/login');
              }
            },
          ),
        ],
      ),
      body: Consumer<AdminReportsProvider>(
        builder: (context, reportsProvider, _) {
          if (reportsProvider.isLoading && reportsProvider.reports.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (reportsProvider.error != null) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error, size: 64, color: AppTheme.errorRed),
                  const SizedBox(height: 16),
                  Text(reportsProvider.error!),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => reportsProvider.fetchReports(),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final reports = reportsProvider.reports;

          return Column(
            children: [
              // Stats header
              Container(
                padding: const EdgeInsets.all(24),
                color: Colors.white,
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Total Reports',
                        reports.length.toString(),
                        Icons.report,
                        AppTheme.secondaryBlue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        'Pending',
                        reports.where((r) => r.status == 'Reported').length.toString(),
                        Icons.pending,
                        AppTheme.errorRed,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        'In Progress',
                        reports.where((r) => r.status == 'In Progress').length.toString(),
                        Icons.hourglass_empty,
                        AppTheme.warningYellow,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        'Resolved',
                        reports.where((r) => r.status == 'Resolved').length.toString(),
                        Icons.check_circle,
                        AppTheme.successGreen,
                      ),
                    ),
                  ],
                ),
              ),

              // Reports table
              Expanded(
                child: reports.isEmpty
                    ? const Center(
                        child: Text('No reports yet'),
                      )
                    : SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Container(
                          width: MediaQuery.of(context).size.width,
                          child: DataTable(
                            columns: const [
                              DataColumn(label: Text('ID')),
                              DataColumn(label: Text('Image')),
                              DataColumn(label: Text('Reporter')),
                              DataColumn(label: Text('Location')),
                              DataColumn(label: Text('Status')),
                              DataColumn(label: Text('Reported')),
                              DataColumn(label: Text('Actions')),
                            ],
                            rows: reports
                                .map((report) => _buildReportRow(report, reportsProvider))
                                .toList(),
                          ),
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              value,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.neutralGray,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  DataRow _buildReportRow(WasteReport report, AdminReportsProvider provider) {
    return DataRow(
      cells: [
        DataCell(Text('#${report.id}')),
        DataCell(
          SizedBox(
            width: 60,
            height: 60,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: 'http://localhost:3000${report.imageUrl}',
                fit: BoxFit.cover,
                placeholder: (context, url) => const Center(
                  child: CircularProgressIndicator(),
                ),
                errorWidget: (context, url, error) => const Icon(Icons.error),
              ),
            ),
          ),
        ),
        DataCell(Text(report.reporterName)),
        DataCell(
          Text(
            '${report.latitude.toStringAsFixed(4)}, ${report.longitude.toStringAsFixed(4)}',
          ),
        ),
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: _getStatusColor(report.status),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              report.status,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        DataCell(Text(DateFormat('MM/dd/yy').format(report.reportedAt))),
        DataCell(
          DropdownButton<String>(
            value: report.status,
            onChanged: (String? newStatus) {
              if (newStatus != null && newStatus != report.status) {
                provider.updateReportStatus(report.id, newStatus);
              }
            },
            items: ['Reported', 'In Progress', 'Resolved']
                .map((status) => DropdownMenuItem(
                      value: status,
                      child: Text(status),
                    ))
                .toList(),
          ),
        ),
      ],
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'Reported':
        return AppTheme.errorRed;
      case 'In Progress':
        return AppTheme.warningYellow;
      case 'Resolved':
        return AppTheme.successGreen;
      default:
        return AppTheme.neutralGray;
    }
  }
}