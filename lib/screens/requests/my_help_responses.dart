import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:part_1/config/api_config.dart';
import 'package:part_1/screens/requests/help_response_detail.dart';
import 'package:part_1/theme/app_colors.dart';
import 'package:part_1/widgets/base_scaffold.dart';

class MyHelpResponsesScreen extends StatefulWidget {
  const MyHelpResponsesScreen({super.key});

  @override
  State<MyHelpResponsesScreen> createState() =>
      _MyHelpResponsesScreenState();
}

class _MyHelpResponsesScreenState
    extends State<MyHelpResponsesScreen> {
  bool _loading = true;
  bool _processing = false;
  List<dynamic> _claims = [];
  String _filterStatus = 'all';

  @override
  void initState() {
    super.initState();
    _fetchMyHelpResponses();
  }

  // ================= IMAGE RESOLVER =================
  String? _requestImageUrl(Map<String, dynamic> request) {
    final raw =
        request['image_url'] ??
        request['image'] ??
        (request['images'] is List &&
                request['images'].isNotEmpty
            ? request['images'][0]['image_url']
            : null);

    if (raw == null || raw.toString().isEmpty) return null;

    final path = raw.toString();
    if (path.startsWith('http')) return path;

    final clean = path.startsWith('storage/')
        ? path
        : path.replaceFirst('public/', 'storage/');

    return '${ApiConfig.baseUrl}/$clean';
  }

  // ================= FETCH =================
  Future<void> _fetchMyHelpResponses() async {
    setState(() => _loading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return;

      final uri = Uri.parse(
        '${ApiConfig.apiBase}/claim-requests/my?status=$_filterStatus',
      );

      final response = await http.get(
        uri,
        headers: {
          'Authorization': 'Bearer $token',
          'Accept': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _claims = data['data'] ?? [];
      }
    } catch (_) {
      _showSnack('Failed to load help responses', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _confirmAction({
  required String title,
  required String message,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('No'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Yes'),
            ),
          ],
        ),
      ) ??
      false;
}

  // ================= ACTION =================
  Future<void> _postAction({
  required String endpoint,
  required int claimId,
  required String successMsg,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');
    if (token == null) return;

    final response = await http.post(
      Uri.parse('${ApiConfig.apiBase}$endpoint'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
      body: {
        'claim_id': claimId.toString(),
      },
    );

    final data = jsonDecode(response.body);

    if (response.statusCode == 200 && data['success'] == true) {
      _showSnack(data['message'] ?? successMsg);
      _fetchMyHelpResponses(); 
    } else {
      _showSnack(data['message'] ?? 'Action failed', error: true);
    }
  } catch (e) {
    _showSnack('Action failed', error: true);
  }
}

  void _showSnack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor:
            error ? AppColors.error : AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BaseScaffold(
      title: 'My Help Requests',
      body: Column(
        children: [
          _filterBar(),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _claims.isEmpty
                    ? _emptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _claims.length,
                        itemBuilder: (_, index) {
                          final claim = _claims[index];
                          return _responseCard(claim);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  // ================= FILTER =================
  Widget _filterBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      child: Wrap(
        spacing: 8,
        children: [
          _chip('all', 'All'),
          _chip('active', 'Active'),
          _chip('completed', 'Completed'),
          _chip('cancelled', 'Cancelled'),
        ],
      ),
    );
  }

  Widget _chip(String value, String label) {
    return ChoiceChip(
      label: Text(label),
      selected: _filterStatus == value,
      selectedColor: AppColors.primary.withOpacity(0.15),
      onSelected: (_) {
        setState(() => _filterStatus = value);
        _fetchMyHelpResponses();
      },
    );
  }

  // ================= CARD =================
  Widget _responseCard(Map<String, dynamic> claim) {
    final request = claim['request'] ?? {};
    final status = claim['status'] ?? 'active';
    final claimId = claim['id'];

    final imageUrl = _requestImageUrl(request);

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => HelpResponseDetailScreen(
              claim: claim,
            ),
          ),
        );
      },
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            // IMAGE + TITLE + STATUS
            Row(
              children: [
                _imageThumb(imageUrl),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request['item_name'] ??
                            'Untitled Request',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        status.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: status == 'completed'
                              ? AppColors.success
                              : status == 'cancelled'
                                  ? AppColors.error
                                  : AppColors.warning,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // ACTION BUTTONS
            if (status == 'active')
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final ok = await _confirmAction(
                          title: 'Cancel Help',
                          message:
                              'Are you sure you want to cancel this help request?',
                        );
                        if (ok) {
                          _postAction(
                            endpoint: '/claim-requests/cancel',
                            claimId: claimId,
                            successMsg: 'Help cancelled',
                          );
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.error,
                        side: const BorderSide(color: AppColors.error),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () async {
                        final ok = await _confirmAction(
                          title: 'Complete Help',
                          message:
                              'Confirm that you have completed this help?',
                        );
                        if (ok) {
                          _postAction(
                            endpoint: '/claim-requests/complete',
                            claimId: claimId,
                            successMsg: 'Help marked as completed',
                          );
                        }
                      },
                      child: const Text('Complete'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  // ================= IMAGE THUMB =================
  Widget _imageThumb(String? imageUrl) {
    if (imageUrl == null) {
      return Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.image_outlined,
          color: AppColors.textMuted,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.network(
        imageUrl,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) {
          return Container(
            width: 56,
            height: 56,
            color: AppColors.accent,
            child: const Icon(Icons.broken_image),
          );
        },
      ),
    );
  }

  Widget _emptyState() {
    return const Center(
      child: Text(
        'You have not helped any requests yet.',
        style: TextStyle(color: AppColors.textSecondary),
      ),
    );
  }
}
