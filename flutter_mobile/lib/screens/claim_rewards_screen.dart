// lib/screens/claim_rewards_screen.dart
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart'; // Import go_router for navigation
import '../models/reward_model.dart';
import '../models/user.dart'; // Import the User model
import '../services/api_service.dart'; // Import the ApiService
import '../utils/app_theme.dart';

class ClaimRewardsScreen extends StatefulWidget {
  const ClaimRewardsScreen({super.key});

  @override
  State<ClaimRewardsScreen> createState() => _ClaimRewardsScreenState();
}

class _ClaimRewardsScreenState extends State<ClaimRewardsScreen> {
  // Use state variables for the ApiService, User data, and loading status
  final ApiService _apiService = ApiService();
  User? _currentUser;
  bool _isLoading = true;
  String? _error;

  // List of available rewards (can still be defined locally or fetched from an API)
  final List<Reward> _rewardsList = [
    Reward(title: 'Sony Headphones', description: 'Premium noise-cancelling headphones.', pointsCost: 2000, icon: Icons.headphones),
    Reward(title: 'Self Heating Coffee Cup', description: 'A stylish, smart coffee cup.', pointsCost: 100, icon: Icons.coffee),
    Reward(title: 'Digital Magazine Subscription', description: '1-year subscription to "Green Living".', pointsCost: 10, icon: Icons.book_online),
    Reward(title: 'Solar Powered Charger', description: 'Charge your devices using the sun.', pointsCost: 5000, icon: Icons.solar_power),
    Reward(title: '₹1000 Flipkart Voucher ', description: 'Get 1000 off on your cart in Flipkart.', pointsCost: 650, icon: Icons.money),
    Reward(title: 'Eco-friendly Tote Bag', description: 'A durable and stylish shopping bag.', pointsCost: 50, icon: Icons.shopping_bag),
  ];

  @override
  void initState() {
    super.initState();
    _fetchUserData();
  }

  // Fetches the user data from the API
  Future<void> _fetchUserData() async {
    try {
      final user = await _apiService.getCurrentUser();
      if (mounted) {
        setState(() {
          _currentUser = user;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load user data. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  // This function now calls the API to claim the reward
  Future<void> _claimReward(Reward reward) async {
    if (_currentUser == null || _currentUser!.ecoPoints < reward.pointsCost) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Not enough EcoPoints to claim this reward.'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
      return;
    }

    try {
      // Call the new API method
      final updatedUser = await _apiService.claimReward(reward.title, reward.pointsCost);

      // Update the state with the new user data from the server
      setState(() {
        _currentUser = updatedUser;
      });

      // Show success dialog
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Reward Claimed!', style: TextStyle(fontWeight: FontWeight.bold)),
          content: Text('You have successfully claimed "${reward.title}".'),
          actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('AWESOME'))],
        ),
      );
    } catch (e) {
      // Show an error message if the API call fails
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to claim reward: ${e.toString()}'),
          backgroundColor: AppTheme.errorRed,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // ### ADD THIS ###
        // The `leading` widget is placed at the start of the AppBar.
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          // Use go_router to ensure consistent navigation back to the home screen.
          onPressed: () => context.go('/home'),
        ),
        title: const Text('Claim Rewards'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoading ? null : _fetchUserData,
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  // Helper method to build the body based on the current state
  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || _currentUser == null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_error ?? 'An unknown error occurred.'),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _fetchUserData, child: const Text('Retry')),
          ],
        ),
      );
    }

    // Main content when data is loaded successfully
    return Column(
      children: [
        _buildPointsHeader(_currentUser!.ecoPoints),
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text('Available Rewards', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            itemCount: _rewardsList.length,
            itemBuilder: (context, index) {
              final reward = _rewardsList[index];
              final bool canClaim = _currentUser!.ecoPoints >= reward.pointsCost;

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8.0),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppTheme.primaryGreen.withOpacity(0.1),
                        foregroundColor: AppTheme.primaryGreen,
                        radius: 24,
                        child: Icon(reward.icon),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(reward.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                            const SizedBox(height: 4),
                            Text(reward.description, style: const TextStyle(color: AppTheme.neutralGray, fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${reward.pointsCost} EP', style: const TextStyle(fontWeight: FontWeight.bold, color: AppTheme.primaryGreen, fontSize: 16)),
                          const SizedBox(height: 4),
                          ElevatedButton(
                            onPressed: canClaim ? () => _claimReward(reward) : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: canClaim ? AppTheme.accentOrange : Colors.grey,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            child: const Text('Claim'),
                          ),
                        ],
                      )
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // This widget now takes the points as a parameter
  Widget _buildPointsHeader(int ecoPoints) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(24.0),
      decoration: BoxDecoration(
        color: AppTheme.secondaryBlue,
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(colors: [AppTheme.primaryGreen, AppTheme.secondaryBlue], begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Column(
        children: [
          const Text('Your EcoPoints Balance', style: TextStyle(color: Colors.white70, fontSize: 16)),
          const SizedBox(height: 8),
          Text('$ecoPoints', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}