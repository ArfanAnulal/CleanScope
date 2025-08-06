// lib/screens/dashboard/admin_home_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../providers/admin_reports_provider.dart';
import 'widgets/admin_nav_rail.dart'; // Import the new nav rail

class AdminHomeScreen extends StatelessWidget {
  final Widget child;

  const AdminHomeScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final currentLocation = GoRouterState.of(context).matchedLocation;
    int selectedIndex = (currentLocation == '/map') ? 1 : 0;
    String title = (selectedIndex == 1) ? 'Reports Map' : 'Admin Dashboard';

    return Scaffold(
      // The AppBar is now simpler
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Refresh Data',
            icon: const Icon(Icons.refresh),
            onPressed: () {
              Provider.of<AdminReportsProvider>(context, listen: false).fetchReports();
            },
          ),
        ],
        automaticallyImplyLeading: false,
      ),
      // The body is now a Row with the nav rail and the content
      body: Row(
        children: [
          // Our persistent side navigation
          AdminNavRail(selectedIndex: selectedIndex),

          // A vertical line to separate nav from content
          const VerticalDivider(thickness: 1, width: 1),

          // The main content area
          Expanded(
            child: child,
          ),
        ],
      ),
    );
  }
}