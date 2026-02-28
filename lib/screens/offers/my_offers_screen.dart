import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'package:part_1/config/api_config.dart';
import 'package:part_1/theme/app_colors.dart';

import 'package:part_1/widgets/base_scaffold.dart';
import 'offer_create_screen.dart';
import 'offer_detail_screen.dart';

class MyOffersScreen extends StatefulWidget {
  const MyOffersScreen({super.key});

  @override
  State<MyOffersScreen> createState() => _MyOffersScreenState();
}

class _MyOffersScreenState extends State<MyOffersScreen> {
  bool _loading = true;
  List<dynamic> _offers = [];
  bool _canEditOffer(String status) {
    return status == 'available';
  }

  String selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _fetchMyOffers();
  }

  // ================= FETCH =================
  Future<void> _fetchMyOffers() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        _snack('Session expired. Please login again.', error: true);
        return;
      }

      final res = await http.get(
        Uri.parse('${ApiConfig.apiBase}/offers/my'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      final data = jsonDecode(res.body);

      if (res.statusCode == 200 && data['success'] == true) {
        setState(() => _offers = data['offers'] ?? []);
      } else {
        _snack(data['message'] ?? 'Failed to load offers', error: true);
      }
    } catch (e) {
      _snack('Error: $e', error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ================= DELETE =================
  Future<void> _deleteOffer(int id) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Delete Offer'),
      content: const Text('Are you sure you want to delete this offer?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  try {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('auth_token');

    if (token == null) {
      _snack('Session expired', error: true);
      return;
    }

    final res = await http.delete(
      Uri.parse('${ApiConfig.apiBase}/offers/$id'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );

    final data = jsonDecode(res.body);

    if (res.statusCode == 200 && data['success'] == true) {
      _snack('Offer deleted');
      _fetchMyOffers();
    } else {
      _snack(data['message'] ?? 'Delete failed', error: true);
    }
  } catch (e) {
    _snack('Error: $e', error: true);
  }
}

  void _snack(String msg, {bool error = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error ? Colors.redAccent : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
Widget _filterBar() {
  return Wrap(
    spacing: 8,
    children: [
      _filterChip('All'),
      _filterChip('available'),
      _filterChip('claimed'),
      _filterChip('completed'),
    ],
  );
}

Widget _filterChip(String label) {
  return ChoiceChip(
    label: Text(_capitalize(label)),
    selected: selectedFilter == label,
    selectedColor: AppColors.primary.withOpacity(0.15),
    onSelected: (_) {
      setState(() => selectedFilter = label);
    },
  );
}

String _capitalize(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}


  // ================= UI =================
  @override
  Widget build(BuildContext context) {
    final filtered = selectedFilter == 'All'
    ? _offers
    : _offers.where((o) =>
        (o['status'] ?? '')
          .toString()
          .toLowerCase() == selectedFilter
      ).toList();

    return BaseScaffold(
      title: 'My Offers', // ✅ NOTIF AUTO MASUK
      body: _loading
    ? const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      )
    : _offers.isEmpty
        ? const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 64,
                  color: AppColors.textMuted,
                ),
                SizedBox(height: 12),
                Text(
                  'You haven’t created any offers yet.',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          )
        : Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ================= FILTER =================
                _filterBar(),

                const SizedBox(height: 16),

                // ================= LIST =================
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final o = filtered[i];
                      final id = o['offer_id'] ?? o['id'];

                      final title = o['item_name'] ?? '-';
                      final desc = o['description'] ?? '';
                      final status =
                          (o['status'] ?? 'available').toString().toLowerCase();

                      final img = o['image'];
                      final imgUrl =
                          img != null && img.toString().isNotEmpty
                              ? '${ApiConfig.baseUrl}/storage/$img'
                              : null;

                      final canEdit = _canEditOffer(status);

                      Color badge;
                      switch (status) {
                        case 'claimed':
                          badge = AppColors.warning;
                          break;
                        case 'completed':
                          badge = AppColors.success;
                          break;
                        default:
                          badge = AppColors.primary;
                      }

                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  OfferDetailScreen(offer: o),
                            ),
                          );
                        },
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                blurRadius: 10,
                                color: Colors.black.withOpacity(0.06),
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // ================= IMAGE =================
                              ClipRRect(
                                borderRadius: BorderRadius.circular(14),
                                child: imgUrl != null
                                    ? CachedNetworkImage(
                                        imageUrl: imgUrl,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                      )
                                    : Container(
                                        width: 56,
                                        height: 56,
                                        color: AppColors.accent,
                                        child: Icon(
                                          Icons.inventory_2_outlined,
                                          color: badge,
                                        ),
                                      ),
                              ),

                              const SizedBox(width: 14),

                              // ================= CONTENT =================
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      desc,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: badge.withOpacity(0.15),
                                        borderRadius:
                                            BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        _capitalize(status),
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: badge,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),

                              // ================= ACTION =================
                              canEdit
                                  ? PopupMenuButton<String>(
                                      onSelected: (value) async {
                                        if (value == 'edit') {
                                          final r =
                                              await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  OfferCreateScreen(
                                                offer: o,
                                              ),
                                            ),
                                          );
                                          if (r == true) {
                                            _fetchMyOffers();
                                          }
                                        } else if (value == 'delete') {
                                          if (id != null) {
                                            _deleteOffer(id);
                                          }
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text('Edit'),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text('Delete'),
                                        ),
                                      ],
                                    )
                                  : Tooltip(
                                      message:
                                          'This offer has already been claimed and cannot be edited.',
                                      child: const Icon(
                                        Icons.lock_outline,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      }
    }