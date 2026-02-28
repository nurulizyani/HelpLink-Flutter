import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:part_1/config/api_config.dart';
import 'package:part_1/screens/chat/chat_room_screen.dart';
import 'package:part_1/screens/chat/chat_api_service.dart';
import 'package:part_1/theme/app_colors.dart';

class HelpResponseDetailScreen extends StatelessWidget {
  final Map<String, dynamic> claim;

  const HelpResponseDetailScreen({
    super.key,
    required this.claim,
  });

  // ================= IMAGE NORMALIZER (STANDARD) =================
  String? _resolveImage(Map<String, dynamic> request) {
    final raw =
        request['image_url'] ??
        request['image'] ??
        (request['images'] is List && request['images'].isNotEmpty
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

  int? _asInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    return int.tryParse(v.toString());
  }

  @override
  Widget build(BuildContext context) {
    final Map<String, dynamic> request =
        claim['request'] is Map
            ? Map<String, dynamic>.from(claim['request'])
            : {};

    final String title =
        request['item_name'] ?? 'Untitled Request';
    final String desc =
        request['description'] ?? 'No description provided';
    final String address =
        request['address'] ?? 'No location provided';
    final String category =
        request['category'] ?? 'Others';

    final String status =
        (claim['status'] ?? 'active').toString().toLowerCase();

    final double? lat = request['latitude'] != null
        ? double.tryParse(request['latitude'].toString())
        : null;

    final double? lng = request['longitude'] != null
        ? double.tryParse(request['longitude'].toString())
        : null;

    final String? imageUrl = _resolveImage(request);

    final int? otherUserId = _asInt(request['user_id']);
    final int? requestId = _asInt(request['id']);

    final chatApi = ChatApiService();

    final Color statusColor =
        status == 'completed'
            ? AppColors.success
            : AppColors.warning;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Help Request Details'),
        centerTitle: true,
      ),

      // ================= STACK =================
      body: Stack(
        children: [

          // ================= SCROLL CONTENT =================
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [

                // ================= IMAGE =================
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: imageUrl != null
                      ? Image.network(
                          imageUrl,
                          height: 240,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _imagePlaceholder(),
                        )
                      : _imagePlaceholder(),
                ),

                const SizedBox(height: 18),

                // ================= STATUS + CATEGORY =================
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    _statusChip(status, statusColor),
                    _categoryChip(category),
                  ],
                ),

                const SizedBox(height: 18),

                // ================= TITLE =================
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                // ================= DESCRIPTION =================
                Text(
                  desc,
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.45,
                    color: AppColors.textSecondary,
                  ),
                ),

                const SizedBox(height: 26),

                // ================= INFO CARD =================
                _infoCard(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [

                      _infoRow(
                        icon:
                            Icons.location_on_outlined,
                        label: 'Address',
                        value: address,
                        lat: lat,
                        lng: lng,
                      ),

                      if (lat != null && lng != null) ...[
                        const SizedBox(height: 14),
                        GestureDetector(
                          onTap: () =>
                              _openMap(lat, lng),
                          child: ClipRRect(
                            borderRadius:
                                BorderRadius.circular(14),
                            child: SizedBox(
                              height: 180,
                              child: FlutterMap(
                                options: MapOptions(
                                  initialCenter:
                                      LatLng(lat, lng),
                                  initialZoom: 13,
                                  interactiveFlags:
                                      InteractiveFlag.none,
                                ),
                                children: [
                                  TileLayer(
                                    urlTemplate:
                                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                    userAgentPackageName:
                                        'com.example.part_1',
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      Marker(
                                        point:
                                            LatLng(lat, lng),
                                        width: 40,
                                        height: 40,
                                        child: const Icon(
                                          Icons.location_pin,
                                          color: Colors.red,
                                          size: 40,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 40),
              ],
            ),
          ),

          // ================= FIXED CHAT BUTTON =================
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: ElevatedButton.icon(
                icon: const Icon(
                    Icons.chat_bubble_outline),
                label: const Text('Chat about this request'),
                onPressed: () async {
                  if (otherUserId == null ||
                      requestId == null) {
                    _snack(
                      context,
                      'Invalid request data',
                      error: true,
                    );
                    return;
                  }

                  try {
                    final chat =
                        await chatApi
                            .getOrCreateConversation(
                      otherUserId: otherUserId,
                      requestId: requestId,
                    );

                    final int? convoId =
                        _asInt(chat['id']);

                    if (convoId == null) {
                      _snack(
                        context,
                        'Chat error',
                        error: true,
                      );
                      return;
                    }

                    if (!context.mounted) return;

                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ChatRoomScreen(
                          conversationId: convoId,
                          otherUserName:
                              request['user_name'] ??
                                  'User',
                        ),
                      ),
                    );
                  } catch (_) {
                    _snack(
                      context,
                      'Failed to open chat',
                      error: true,
                    );
                  }
                },
                style:
                    ElevatedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(
                          vertical: 16),
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= HELPERS =================

  Future<void> _openMap(
      double lat, double lng) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=$lat,$lng',
    );
    await launchUrl(
      uri,
      mode: LaunchMode.externalApplication,
    );
  }

  Widget _infoCard({required Widget child}) =>
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius:
              BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color:
                  Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset:
                  const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );

  Widget _infoRow({
    required IconData icon,
    required String label,
    required String value,
    double? lat,
    double? lng,
  }) =>
      GestureDetector(
        onTap: lat != null && lng != null
            ? () => _openMap(lat, lng)
            : null,
        child: Row(
          crossAxisAlignment:
              CrossAxisAlignment.start,
          children: [
            Icon(icon,
                color: AppColors.primary,
                size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment:
                    CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12,
                      color:
                          AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    style: TextStyle(
                      color: lat != null &&
                              lng != null
                          ? AppColors.primary
                          : AppColors
                              .textPrimary,
                      decoration: lat != null &&
                              lng != null
                          ? TextDecoration
                              .underline
                          : null,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _imagePlaceholder() => Container(
        height: 240,
        decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius:
              BorderRadius.circular(18),
        ),
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_not_supported,
          size: 60,
          color: Colors.white70,
        ),
      );

  Widget _categoryChip(String category) =>
      Chip(
        label: Text(category),
        backgroundColor:
            AppColors.primary.withOpacity(0.12),
      );

  Widget _statusChip(
          String status, Color color) =>
      Chip(
        label: Text(
          status.toUpperCase(),
          style: const TextStyle(
              color: Colors.white),
        ),
        backgroundColor: color,
      );

  void _snack(BuildContext context,
      String msg,
      {bool error = false}) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: error
            ? AppColors.error
            : AppColors.success,
      ),
    );
  }
}
