import 'dart:async';

class NotificationBadgeService {
  static final NotificationBadgeService _instance =
      NotificationBadgeService._internal();

  factory NotificationBadgeService() => _instance;

  NotificationBadgeService._internal();

  final StreamController<void> _controller =
      StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void refresh() {
    _controller.add(null);
  }

  void dispose() {
    _controller.close();
  }
}
