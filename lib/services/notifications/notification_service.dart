/// Notification Service
///
/// Handles local notification scheduling, cancellation, and permission management.
/// Supports sticky notifications for urgent/high-priority tasks with action buttons.
library;

import 'dart:developer' as developer;
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../../models/models.dart';
import '../settings_service.dart';
import 'background_notification_handler.dart';
import 'notification_channels.dart';
import 'notification_payload.dart';
import 'notification_navigation_service.dart';
import 'quiet_hours_service.dart';
// import 'notification_frequency_manager.dart'; // Removed
import 'notification_analytics_service.dart';

/// Service for managing local notifications
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Global navigator key for handling notification taps
  static GlobalKey<NavigatorState>? navigatorKey;

  /// Initialize notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      // Initialize timezones
      tz.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('UTC')); // Default to UTC

      developer.log('Timezone initialized to UTC', name: 'NotificationService');

      // Note: SQLite initialization happens in background handler when needed
      // No more Hive initialization required here!

      // Android initialization settings
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/launcher_icon');

      // iOS initialization settings with categories
      final DarwinInitializationSettings iosSettings =
          DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
            notificationCategories: NotificationChannels.getAllIOSCategories(),
          );

      final InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      // Initialize plugin with action handling
      await _notificationsPlugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: _onNotificationResponse,
        onDidReceiveBackgroundNotificationResponse: onNotificationResponse,
      );

      // Create Android notification channels
      await _createAllNotificationChannels();

      _isInitialized = true;
      developer.log(
        'Notification service initialized',
        name: 'NotificationService',
      );
    } catch (e, stackTrace) {
      developer.log(
        'Failed to initialize notifications',
        name: 'NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Create all Android notification channels
  Future<void> _createAllNotificationChannels() async {
    final androidPlugin = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();

    if (androidPlugin == null) return;

    // Create all channels
    for (final channel in NotificationChannels.getAllAndroidChannels()) {
      await androidPlugin.createNotificationChannel(channel);
      developer.log(
        'Created channel: ${channel.name}',
        name: 'NotificationService',
      );
    }
  }

  /// Handle notification response (foreground)
  void _onNotificationResponse(NotificationResponse response) {
    developer.log(
      'Notification response (foreground): action=${response.actionId}',
      name: 'NotificationService',
    );

    // For reschedule action while app is in foreground, store intent for HomeScreen to pick up
    if (response.actionId == 'reschedule_task' && response.payload != null) {
      try {
        final payload = NotificationPayload.fromJson(response.payload!);
        // Store intent - HomeScreen will check on next lifecycle event
        NotificationNavigationService.instance.storeRescheduleIntent(payload.taskId);
        developer.log(
          'Reschedule intent stored (foreground) for task: ${payload.taskId}',
          name: 'NotificationService',
        );
        return;
      } catch (e) {
        developer.log('Failed to parse payload: $e', name: 'NotificationService');
      }
    }

    // Handle other actions
    BackgroundNotificationHandler.instance.handleNotificationAction(response);
  }

  /// Determine if task should use sticky notification
  /// Uses QuietHoursService to respect user's sticky mode settings
  @pragma('vm:entry-point')
  bool shouldUseSticky(Task task) {
    // Delegate to QuietHoursService which checks user settings
    return QuietHoursService.instance.shouldUseSticky(task);
  }

  /// Get notification channel type for a task
  NotificationChannelType _getChannelType(Task task) {
    if (task.priority == TaskPriority.urgent || task.isOverdue) {
      return NotificationChannelType.urgent;
    } else if (task.priority == TaskPriority.high) {
      return NotificationChannelType.highPriority;
    } else {
      return NotificationChannelType.regular;
    }
  }

  /// Request notification permissions
  Future<bool> requestPermissions() async {
    try {
      // Android 13+ requires runtime permission
      if (Platform.isAndroid) {
        // Request notification permission
        final status = await Permission.notification.request();

        if (!status.isGranted) {
          developer.log(
            'Notification permission denied',
            name: 'NotificationService',
          );
          return false;
        }

        // Android 12+ requires exact alarm permission
        try {
          final scheduleStatus = await Permission.scheduleExactAlarm.request();
          if (!scheduleStatus.isGranted) {
            developer.log(
              '⚠️ Exact alarm permission denied - notifications may not appear on time',
              name: 'NotificationService',
            );
            // Continue anyway - some devices may still work
          } else {
            developer.log(
              '✅ Exact alarm permission granted',
              name: 'NotificationService',
            );
          }
        } catch (e) {
          developer.log(
            'Exact alarm permission not available on this device',
            name: 'NotificationService',
          );
        }

        developer.log(
          '✅ Notification permission granted',
          name: 'NotificationService',
        );
        return true;
      }

      // iOS permissions
      if (Platform.isIOS) {
        final granted = await _notificationsPlugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);

        developer.log(
          'iOS notification permission: ${granted ?? false}',
          name: 'NotificationService',
        );
        return granted ?? false;
      }

      return true;
    } catch (e) {
      developer.log(
        'Error requesting permissions',
        name: 'NotificationService',
        error: e,
      );
      return false;
    }
  }

  /// Check if permissions are granted
  Future<bool> arePermissionsGranted() async {
    if (Platform.isAndroid) {
      return await Permission.notification.isGranted;
    }

    // iOS - check via plugin
    final result = await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.checkPermissions();

    return result?.isAlertEnabled ?? false;
  }

  /// Schedule notification for a task
  Future<void> scheduleTaskNotification(
    Task task, {
    bool vibrationEnabled = true,
    bool soundEnabled = true,
    bool ignoreOffset = false,
  }) async {
    if (!_isInitialized) await initialize();

    if (!_isInitialized) {
      developer.log(
        'Cannot schedule: service not initialized',
        name: 'NotificationService',
      );
      return;
    }

    // Check Quiet Hours first
    if (!QuietHoursService.instance.shouldShowNotification(task)) {
      developer.log(
        'Skipping schedule: blocked by Quiet Hours settings',
        name: 'NotificationService',
      );
      return;
    }



    final settings = SettingsService().settings;
    final effectiveSound = soundEnabled && settings.soundEnabled;
    final effectiveVibration = vibrationEnabled && settings.vibration; // Note: SettingsModel uses 'vibration' field

    // Only schedule if task has a due date and is not completed
    if (task.dueDate == null || task.isCompleted) {
      developer.log(
        'Skipping schedule: no due date or completed',
        name: 'NotificationService',
      );
      return;
    }

    try {
      // Check and request permissions if needed
      var hasPermission = await arePermissionsGranted();
      if (!hasPermission) {
        developer.log(
          'Requesting notification permissions...',
          name: 'NotificationService',
        );
        hasPermission = await requestPermissions();
      }

      if (!hasPermission) {
        developer.log(
          '⚠️ Permission denied - cannot schedule notification',
          name: 'NotificationService',
        );
        return;
      }

      // Determine if sticky notification is needed
      final isSticky = shouldUseSticky(task);
      final channelType = _getChannelType(task);

      // Create scheduled date/time
      // If ignoreOffset is true (testing), use exact task.dueDate including seconds
      
      DateTime scheduledBase;

      if (task.dueTime == null) {
        // No time set: Default to 9 AM
        const hour = 9;
        const minute = 0;
        
        scheduledBase = DateTime(
          task.dueDate!.year, 
          task.dueDate!.month, 
          task.dueDate!.day, 
          hour, 
          minute
        );
      } else {
        // Time set: Use exact due time
        scheduledBase = DateTime(
          task.dueDate!.year, 
          task.dueDate!.month, 
          task.dueDate!.day, 
          task.dueTime!.hour, 
          task.dueTime!.minute
        );
      }

      final scheduledDateTime = ignoreOffset
          ? task.dueDate!
          : scheduledBase;

      final scheduledDateRaw = tz.TZDateTime.from(scheduledDateTime, tz.local);
      
      // Apply offset if enabled
      final scheduledDate = ignoreOffset 
          ? scheduledDateRaw 
          : scheduledDateRaw.subtract(Duration(minutes: settings.notificationMinutes));

      // Don't schedule if in the past
      final nowTZ = tz.TZDateTime.now(tz.local);
      if (scheduledDate.isBefore(nowTZ)) {
        developer.log(
          '⚠️ Skipping past notification for "${task.title}"',
          name: 'NotificationService',
        );
        return;
      }

      developer.log(
        '⏰ Scheduling ${isSticky ? 'STICKY' : 'regular'} notification for "${task.title}"\\n'
        '   Channel: $channelType\\n'
        '   Priority: ${task.priority.name}\\n'
        '   Is Overdue: ${task.isOverdue}\\n'
        '   Is Due Within Hour: ${task.isDueWithinHour}\\n'
        '   Should Use Sticky: $isSticky',
        name: 'NotificationService',
      );

      // Create notification payload
      final payload = NotificationPayload(
        taskId: task.id,
        taskTitle: task.title,
      );

      // Build notification title and body
      final notificationTitle = _buildNotificationTitle(task, channelType);
      final notificationBody = _buildNotificationBody(task);

      developer.log(
        'Notification Content:\\n'
        '   Title: $notificationTitle\\n'
        '   Body: $notificationBody',
        name: 'NotificationService',
      );

      // Get channel configuration
      final channel = NotificationChannels.getAndroidChannel(channelType);

      // Platform-specific details
      final AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: channel.importance,
            priority: isSticky ? Priority.max : Priority.high,
            icon: '@mipmap/launcher_icon',
            playSound: effectiveSound,
            enableVibration: effectiveVibration,
            ongoing: isSticky, // THIS MAKES IT STICKY ON ANDROID
            autoCancel: !isSticky,
            color: Color(NotificationChannels.getPriorityColor(channelType)),
            colorized: isSticky,
            // Disable grouping for sticky notifications so they can't be dismissed via group summary
            groupKey: isSticky ? null : (task.projectId ?? 'c_tasks'), // Group by project
            actions: <AndroidNotificationAction>[
              NotificationChannels.completeAction,
              NotificationChannels.snoozeAction,
              NotificationChannels.rescheduleAction,
            ],
            // Category ALARM is harder to dismiss on some Android versions
            category: isSticky ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
            // Full Screen Intent acts like an alarm (heads-up) and is very persistent
            fullScreenIntent: isSticky,
            styleInformation: BigTextStyleInformation(
              notificationBody,
              contentTitle: notificationTitle,
              summaryText: task.projectId != null ? 'Project task' : null,
            ),
          );

      final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: effectiveSound,
        categoryIdentifier: NotificationChannels.getIOSCategoryId(channelType),
        interruptionLevel: isSticky
            ? InterruptionLevel.timeSensitive
            : InterruptionLevel.active,
      );

      final NotificationDetails notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      // Schedule the notification
      await _notificationsPlugin.zonedSchedule(
        task.id.hashCode,
        notificationTitle,
        notificationBody,
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: payload.toJson(),
      );

      // Record analytics
      await NotificationAnalyticsService.instance.recordNotificationShown(
        taskId: task.id,
        notificationType: isSticky ? 'sticky' : 'regular',
      );

      developer.log(
        '✅ ${isSticky ? 'Sticky' : 'Regular'} notification scheduled successfully!',
        name: 'NotificationService',
      );
    } catch (e, stackTrace) {
      developer.log(
        '❌ Failed to schedule notification for task: ${task.title}',
        name: 'NotificationService',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Build notification title based on priority
  String _buildNotificationTitle(
    Task task,
    NotificationChannelType channelType,
  ) {
    final emoji = NotificationChannels.getPriorityEmoji(channelType);

    if (task.isOverdue) {
      final days = task.daysOverdue;
      return '$emoji OVERDUE - $days ${days == 1 ? 'day' : 'days'}';
    }

    switch (channelType) {
      case NotificationChannelType.urgent:
        return '$emoji URGENT: ${task.title}';
      case NotificationChannelType.highPriority:
        return '$emoji HIGH PRIORITY: ${task.title}';
      case NotificationChannelType.regular:
        return '📋 Task Reminder: ${task.title}';
    }
  }

  /// Build notification body text
  String _buildNotificationBody(Task task) {
    final buffer = StringBuffer();

    // Add task title if not in title already
    if (!task.isOverdue &&
        task.priority != TaskPriority.urgent &&
        task.priority != TaskPriority.high) {
      buffer.write(task.title);
    }

    // Add description if available
    if (task.description != null && task.description!.isNotEmpty) {
      if (buffer.isNotEmpty) buffer.write('\n');
      final description = task.description!.length > 100
          ? '${task.description!.substring(0, 100)}...'
          : task.description!;
      buffer.write(description);
    }

    // Add due time info
    if (task.dueTime != null) {
      if (buffer.isNotEmpty) buffer.write('\n\n');
      buffer.write(
        'Due at ${task.dueTime!.format(navigatorKey!.currentContext!)}',
      );
    }

    return buffer.toString().trim().isEmpty ? task.title : buffer.toString();
  }

  /// Cancel notification for a specific task
  Future<void> cancelTaskNotification(String taskId) async {
    // We used taskId.hashCode as ID
    await _notificationsPlugin.cancel(taskId.hashCode);
    
    developer.log(
      'Cancelled notification for task: $taskId',
      name: 'NotificationService',
    );
  }

  /// Cancel all notifications
  Future<void> cancelAllNotifications() async {
    if (!_isInitialized) return;

    try {
      await _notificationsPlugin.cancelAll();
      developer.log('Cancelled all notifications', name: 'NotificationService');
    } catch (e) {
      developer.log(
        'Failed to cancel all notifications',
        name: 'NotificationService',
        error: e,
      );
    }
  }

  /// Get pending notifications count
  Future<int> getPendingNotificationsCount() async {
    if (!_isInitialized) return 0;

    try {
      final pending = await _notificationsPlugin.pendingNotificationRequests();
      return pending.length;
    } catch (e) {
      developer.log(
        'Failed to get pending notifications',
        name: 'NotificationService',
        error: e,
      );
      return 0;
    }
  }
}
