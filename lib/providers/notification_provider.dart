/// Notification Provider
///
/// Riverpod provider for notification service singleton.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/notifications/notification_service.dart';

/// Provider for notification service singleton
final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService.instance;
});
