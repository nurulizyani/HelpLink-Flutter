import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'offers/offer_list_screen.dart';
import 'requests/help_requests_list.dart';

import 'package:part_1/config/api_config.dart';
import 'package:part_1/theme/app_colors.dart';
import 'package:part_1/widgets/base_scaffold.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  User? user;

  int myOffers = 0;
  int myRequests = 0;
  int myResponses = 0;

  bool loadingSummary = true;
  Timer? _pollingTimer;

  @override
  void initState() {
    super.initState();
    user = FirebaseAuth.instance.currentUser;

    _fetchDashboardSummary();

    _pollingTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _fetchDashboardSummary(),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  // =========================
  // FETCH DASHBOARD SUMMARY
  // =========================
  Future<void> _fetchDashboardSummary() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null || token.isEmpty) return;

      final res = await http.get(
        Uri.parse('${ApiConfig.apiBase}/dashboard/summary'),
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (!mounted) return;

        setState(() {
          myOffers = data['my_offers'] ?? 0;
          myRequests = data['my_requests'] ?? 0;
          myResponses = data['my_responses'] ?? 0;
          loadingSummary = false;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return BaseScaffold(
      title: 'Dashboard',
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _greeting(text),

            const SizedBox(height: 24),

            // =========================
            // SUMMARY
            // =========================
            LayoutBuilder(
              builder: (context, constraints) {
                final gap = 12.0;
                final cardW = ((constraints.maxWidth - (gap * 2)) / 3);

                return Row(
                  children: [
                    SizedBox(
                      width: cardW,
                      child: _summaryCardUI(
                        text,
                        icon: Icons.volunteer_activism_outlined,
                        label: 'Active\nOffers',
                        count: myOffers,
                        loading: loadingSummary,
                        highlight: false,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const OfferListScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: cardW,
                      child: _summaryCardUI(
                        text,
                        icon: Icons.help_outline,
                        label: 'Active\nRequests',
                        count: myRequests,
                        loading: loadingSummary,
                        highlight: false,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const HelpRequestsListScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      width: cardW,
                      child: _summaryCardUI(
                        text,
                        icon: Icons.handshake_outlined,
                        label: 'Action\nNeeded',
                        count: myResponses,
                        loading: loadingSummary,
                        highlight: myResponses > 0,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const HelpRequestsListScreen(),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),

            const SizedBox(height: 34),

            // =========================
            // QUICK ACTIONS
            // =========================
            Text(
              'Quick Actions',
              style: text.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),

            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.1,
              children: [
                _actionTile(
                  icon: Icons.volunteer_activism_outlined,
                  title: 'Browse Offers',
                  subtitle: 'See available items',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OfferListScreen(),
                      ),
                    );
                  },
                ),
                _actionTile(
                  icon: Icons.handshake_outlined,
                  title: 'Browse Requests',
                  subtitle: 'Find people to help',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const HelpRequestsListScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),

            const SizedBox(height: 28),

            // =========================
            // INFO CARDS (YANG KAU MAKSUDKAN)
            // =========================
            _infoCard(
              icon: Icons.wifi_tethering_outlined,
              title: 'Community is active',
              desc:
                  'New offers and requests are updated automatically from the system.',
            ),
            _infoCard(
              icon: Icons.refresh_outlined,
              title: 'Live dashboard',
              desc:
                  'This dashboard refreshes every 15 seconds to reflect the latest data.',
            ),
          ],
        ),
      ),
    );
  }
        Future<Map<String, dynamic>> _fetchProfileForGreeting() async {
        final prefs = await SharedPreferences.getInstance();
        final token = prefs.getString('auth_token');

        final res = await http.get(
          Uri.parse('${ApiConfig.apiBase}/profile'),
          headers: {
            'Authorization': 'Bearer $token',
            'Accept': 'application/json',
          },
        );

        if (res.statusCode != 200) {
          throw Exception('Failed to load profile');
        }

        final decoded = jsonDecode(res.body);
        return decoded['data'];
      }
  // =========================
  // GREETING
  // =========================
  Widget _greeting(TextTheme text) {
  return FutureBuilder<Map<String, dynamic>>(
    future: _fetchProfileForGreeting(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const SizedBox(height: 48);
      }

      final data = snapshot.data!;
      final fullName = (data['name'] ?? '').toString().trim();
      final photoUrl = (data['profile_image'] ?? '').toString().trim();

      final parts =
          fullName.split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
      final displayName = parts.isEmpty
          ? 'there'
          : (parts.length >= 2
              ? '${parts[0]} ${parts[1]}'
              : parts[0]);

      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, $displayName',
                  style: text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Let’s help each other today.',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          CircleAvatar(
            radius: 18,
            backgroundColor: AppColors.primary.withOpacity(0.15),
            backgroundImage:
                photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
            child: photoUrl.isEmpty
                ? const Icon(Icons.person,
                    color: AppColors.primary, size: 20)
                : null,
          ),
        ],
      );
    },
  );
}
  // =========================
  // UI COMPONENTS
  // =========================
  Widget _summaryCardUI(
    TextTheme text, {
    required IconData icon,
    required String label,
    required int count,
    required VoidCallback onTap,
    required bool loading,
    required bool highlight,
  }) {
    final borderColor =
        highlight ? AppColors.primary.withOpacity(0.55) : Colors.transparent;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 112),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: borderColor, width: 1.2),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: AppColors.primary.withOpacity(0.85), size: 22),
            const SizedBox(height: 8),
            loading
                ? Container(
                    width: 26,
                    height: 18,
                    decoration: BoxDecoration(
                      color:
                          AppColors.textSecondary.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  )
                : Text(
                    count.toString(),
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
            const SizedBox(height: 4),
            Text(
              label,
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(
                color: AppColors.textSecondary,
                height: 1.15,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppColors.primary, size: 30),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
