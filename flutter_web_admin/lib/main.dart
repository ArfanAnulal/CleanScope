// lib/main.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'providers/admin_auth_provider.dart';
import 'providers/admin_reports_provider.dart';
import 'screens/auth/admin_login_screen.dart';
import 'screens/dashboard/admin_dashboard_screen.dart';
// Import new screens
import 'screens/dashboard/admin_home_screen.dart';
import 'screens/dashboard/admin_map_screen.dart';
import 'services/admin_api_service.dart';
import 'services/socket_service.dart';
import 'utils/app_theme.dart';

void main() {
  runApp(const CleanScopeAdminApp());
}

class CleanScopeAdminApp extends StatelessWidget {
  const CleanScopeAdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AdminAuthProvider()),
        ChangeNotifierProvider(create: (_) => AdminReportsProvider()),
        Provider(create: (_) => AdminApiService()),
        Provider(create: (_) => SocketService()),
      ],
      child: Consumer<AdminAuthProvider>(
        builder: (context, authProvider, _) {
          return MaterialApp.router(
            title: 'CleanScope Admin',
            theme: AppTheme.lightTheme,
            routerConfig: _createRouter(authProvider),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }

  GoRouter _createRouter(AdminAuthProvider authProvider) {
    return GoRouter(
      initialLocation: authProvider.isAuthenticated ? '/dashboard' : '/login',
      redirect: (context, state) {
        final isLoggedIn = authProvider.isAuthenticated;
        final isLoggingIn = state.matchedLocation == '/login';

        if (!isLoggedIn && !isLoggingIn) {
          return '/login';
        }
        if (isLoggedIn && isLoggingIn) {
          return '/dashboard';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const AdminLoginScreen(),
        ),
        // *** NEW: ShellRoute for dashboard and map ***
        ShellRoute(
          builder: (context, state, child) {
            // AdminHomeScreen provides the Scaffold with BottomNavBar
            return AdminHomeScreen(child: child);
          },
          routes: [
            GoRoute(
              path: '/dashboard',
              builder: (context, state) => const AdminDashboardScreen(),
            ),
            GoRoute(
              path: '/map',
              builder: (context, state) => const AdminMapScreen(),
            ),
          ],
        ),
      ],
    );
  }
}