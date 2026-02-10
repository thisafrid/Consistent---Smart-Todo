/// Notification Payload Model
///
/// Contains data passed with notifications for proper handling and navigation.
library;

import 'dart:convert';

/// Payload data for notifications
class NotificationPayload {
  final String taskId;
  final String taskTitle;

  const NotificationPayload({required this.taskId, required this.taskTitle});

  /// Convert to JSON string for notification payload
  String toJson() {
    return jsonEncode({'taskId': taskId, 'taskTitle': taskTitle});
  }

  /// Parse from JSON string
  factory NotificationPayload.fromJson(String jsonStr) {
    final map = jsonDecode(jsonStr) as Map<String, dynamic>;
    return NotificationPayload(
      taskId: map['taskId'] as String,
      taskTitle: map['taskTitle'] as String,
    );
  }

  @override
  String toString() =>
      'NotificationPayload(taskId: $taskId, taskTitle: $taskTitle)';
}
