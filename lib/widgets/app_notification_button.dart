import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../screens/notification_screen.dart';
import '../services/notification_badge_service.dart';

class AppNotificationButton extends StatefulWidget {
  const AppNotificationButton({super.key});

  @override
  State<AppNotificationButton> createState() => _AppNotificationButtonState();
}

class _AppNotificationButtonState extends State<AppNotificationButton> {
  int unreadCount = 0;
  Timer? _timer;

  late StreamSubscription _badgeSub;

@override
void initState() {
  super.initState();
  _fetchUnread();

  _timer = Timer.periodic(
    const Duration(seconds: 10),
    (_) => _fetchUnread(),
  );

  // INI YANG BUAT REALTIME
  _badgeSub = NotificationBadgeService()
      .stream
      .listen((_) => _fetchUnread());
}

  @override
  void dispose() {
    _badgeSub.cancel();
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchUnread() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token == null) return;

      final res = await http.get(
        Uri.parse('${ApiConfig.apiBase}/notifications/unread-count'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        if (!mounted) return;

        setState(() {
          unreadCount = data['count'] ?? 0;
        });
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_none),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const NotificationScreen(),
              ),
            );

            // refresh balik lepas buka notification page
            _fetchUnread();
          },
        ),

        if (unreadCount > 0)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              width: 10,
              height: 10,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}
