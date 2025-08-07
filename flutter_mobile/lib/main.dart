import 'package:cleanscope_mobile/screens/claim_rewards_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'providers/auth_provider.dart';
import 'providers/reports_provider.dart';
import 'providers/leaderboard_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/signup_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/reports/report_waste_screen.dart';
import 'screens/map/clean_map_screen.dart';
import 'screens/leaderboard/leaderboard_screen.dart';
import 'services/api_service.dart';
import 'services/socket_service.dart';
import 'utils/app_theme.dart';

void main() {
  runApp(const CleanScopeApp());
}

class CleanScopeApp extends StatelessWidget {
  const CleanScopeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ReportsProvider()),
        ChangeNotifierProvider(create: (_) => LeaderboardProvider()),
        Provider(create: (_) => ApiService()),
        Provider(create: (_) => SocketService()),
      ],
      child: Consumer<AuthProvider>(
        builder: (context, authProvider, _) {
          return MaterialApp.router(
            title: 'CleanScope',
            theme: AppTheme.lightTheme,
            routerConfig: _createRouter(authProvider),
            debugShowCheckedModeBanner: false,
          );
        },
      ),
    );
  }

  GoRouter _createRouter(AuthProvider authProvider) {
    return GoRouter(
      initialLocation: authProvider.isAuthenticated ? '/home' : '/login',
      redirect: (context, state) {
        final isLoggedIn = authProvider.isAuthenticated;
        final isLoggingIn = state.matchedLocation == '/login' || state.matchedLocation == '/signup';

        if (!isLoggedIn && !isLoggingIn) {
          return '/login';
        }
        if (isLoggedIn && isLoggingIn) {
          return '/home';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/signup',
          builder: (context, state) => const SignupScreen(),
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const HomeScreen(),
        ),
        GoRoute(
          path: '/report-waste',
          builder: (context, state) => const ReportWasteScreen(),
        ),
        GoRoute(
          path: '/clean-map',
          builder: (context, state) => const CleanMapScreen(),
        ),
        GoRoute(
          path: '/leaderboard',
          builder: (context, state) => const LeaderboardScreen(),
        ),
        GoRoute(
          path: '/claim-rewards',
          builder: (context, state) => const ClaimRewardsScreen(),
        ),
      ], 
    );
  }
}