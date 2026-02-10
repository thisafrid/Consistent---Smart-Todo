import 'package:flutter/material.dart';
import 'package:hive/hive.dart';

part 'settings.g.dart';

/// Comprehensive settings model for app preferences
/// 
/// Includes: appearance, notifications, snooze, reschedule, quiet hours, sticky
@HiveType(typeId: 11)
class SettingsModel {
  // ========== Appearance ==========
  @HiveField(0)
  final String themeMode; // 'light', 'dark', 'system'

  @HiveField(17)
  final bool use24HourFormat;

  // ========== General Notifications ==========
  @HiveField(4)
  final bool notificationsEnabled;

  @HiveField(6)
  final bool vibration;

  @HiveField(32)
  final bool soundEnabled;

  @HiveField(8)
  final int notificationMinutes; // Minutes before due time

  // ========== Tasks ==========
  @HiveField(10)
  final String defaultPriority; // 'low', 'medium', 'high'

  @HiveField(11)
  final String defaultProjectId; // UUID of default project

  // ========== Snooze Settings ==========
  @HiveField(20)
  final int morningHour; // Hour for 'Tomorrow Morning' (0-23)

  @HiveField(21)
  final int eveningHour; // Hour for 'This Evening' (0-23)

  @HiveField(22)
  final int defaultSnoozeMinutes; // Default snooze duration

  @HiveField(31)
  final int maxSnoozesPerTask; // 3, 5, 10, -1=unlimited

  // ========== Reschedule Settings ==========
  @HiveField(23)
  final bool showRescheduleSmartTips;

  @HiveField(33)
  final bool warnAfterMultipleReschedules;

  @HiveField(34)
  final int rescheduleWarningThreshold; // 3, 5, 10

  @HiveField(35)
  final bool includeWeekendsInSuggestions;

  // ========== Quiet Hours (DND) ==========
  @HiveField(24)
  final bool quietHoursEnabled;

  @HiveField(25)
  final int quietHoursStart; // Hour (0-23), default 22

  @HiveField(26)
  final int quietHoursEnd; // Hour (0-23), default 8

  @HiveField(27)
  final bool allowUrgentDuringQuiet;

  // ========== Sticky Notification Settings ==========
  @HiveField(28)
  final bool stickyEnabled;

  @HiveField(29)
  final String stickyMode; // 'urgent', 'urgent_high', 'all_overdue'

  @HiveField(30)
  final int maxSimultaneousSticky; // 1-5

  // ========== Context Intelligence ==========
  @HiveField(36)
  final bool enableSmartTimeSuggestions; // "Suggested: 9 AM"

  @HiveField(37)
  final bool enableSmartNotifications; // Adaptive delivery

  @HiveField(38)
  final bool enableSchedulingWarnings; // "You are overloaded"

  // ========== AI Features ==========
  @HiveField(39)
  final bool? enableAIParsing; // Gemini-powered NLP, nullable for migration

  const SettingsModel({
    // Appearance
    this.themeMode = 'system',
    this.use24HourFormat = false,
    // General Notifications
    this.notificationsEnabled = true,
    this.vibration = true,
    this.soundEnabled = true,
    this.notificationMinutes = 10,
    // Tasks
    this.defaultPriority = 'medium',
    this.defaultProjectId = 'inbox',
    // Snooze
    this.morningHour = 9,
    this.eveningHour = 18,
    this.defaultSnoozeMinutes = 15,
    this.maxSnoozesPerTask = 5,
    // Reschedule
    this.showRescheduleSmartTips = true,
    this.warnAfterMultipleReschedules = true,
    this.rescheduleWarningThreshold = 3,
    this.includeWeekendsInSuggestions = true,
    // Quiet Hours
    this.quietHoursEnabled = false,
    this.quietHoursStart = 22,
    this.quietHoursEnd = 8,
    this.allowUrgentDuringQuiet = true,
    // Sticky
    this.stickyEnabled = true,
    this.stickyMode = 'urgent_high',
    this.maxSimultaneousSticky = 3,
    // Context Intelligence
    this.enableSmartTimeSuggestions = true,
    this.enableSmartNotifications = true,
    this.enableSchedulingWarnings = true,
    // AI Features
    this.enableAIParsing = false,
  });

  SettingsModel copyWith({
    String? themeMode,
    bool? use24HourFormat,
    bool? notificationsEnabled,
    bool? vibration,
    bool? soundEnabled,
    int? notificationMinutes,
    String? defaultPriority,
    String? defaultProjectId,
    int? morningHour,
    int? eveningHour,
    int? defaultSnoozeMinutes,
    int? maxSnoozesPerTask,
    bool? showRescheduleSmartTips,
    bool? warnAfterMultipleReschedules,
    int? rescheduleWarningThreshold,
    bool? includeWeekendsInSuggestions,
    bool? quietHoursEnabled,
    int? quietHoursStart,
    int? quietHoursEnd,
    bool? allowUrgentDuringQuiet,
    bool? stickyEnabled,
    String? stickyMode,
    int? maxSimultaneousSticky,
    bool? enableSmartTimeSuggestions,
    bool? enableSmartNotifications,
    bool? enableSchedulingWarnings,
    bool? enableAIParsing,
  }) {
    return SettingsModel(
      themeMode: themeMode ?? this.themeMode,
      use24HourFormat: use24HourFormat ?? this.use24HourFormat,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      vibration: vibration ?? this.vibration,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      notificationMinutes: notificationMinutes ?? this.notificationMinutes,
      defaultPriority: defaultPriority ?? this.defaultPriority,
      defaultProjectId: defaultProjectId ?? this.defaultProjectId,
      morningHour: morningHour ?? this.morningHour,
      eveningHour: eveningHour ?? this.eveningHour,
      defaultSnoozeMinutes: defaultSnoozeMinutes ?? this.defaultSnoozeMinutes,
      maxSnoozesPerTask: maxSnoozesPerTask ?? this.maxSnoozesPerTask,
      showRescheduleSmartTips: showRescheduleSmartTips ?? this.showRescheduleSmartTips,
      warnAfterMultipleReschedules: warnAfterMultipleReschedules ?? this.warnAfterMultipleReschedules,
      rescheduleWarningThreshold: rescheduleWarningThreshold ?? this.rescheduleWarningThreshold,
      includeWeekendsInSuggestions: includeWeekendsInSuggestions ?? this.includeWeekendsInSuggestions,
      quietHoursEnabled: quietHoursEnabled ?? this.quietHoursEnabled,
      quietHoursStart: quietHoursStart ?? this.quietHoursStart,
      quietHoursEnd: quietHoursEnd ?? this.quietHoursEnd,
      allowUrgentDuringQuiet: allowUrgentDuringQuiet ?? this.allowUrgentDuringQuiet,
      stickyEnabled: stickyEnabled ?? this.stickyEnabled,
      stickyMode: stickyMode ?? this.stickyMode,
      maxSimultaneousSticky: maxSimultaneousSticky ?? this.maxSimultaneousSticky,
      enableSmartTimeSuggestions: enableSmartTimeSuggestions ?? this.enableSmartTimeSuggestions,
      enableSmartNotifications: enableSmartNotifications ?? this.enableSmartNotifications,
      enableSchedulingWarnings: enableSchedulingWarnings ?? this.enableSchedulingWarnings,
      enableAIParsing: enableAIParsing ?? this.enableAIParsing,
    );
  }

  // Safe accessor for AI setting
  bool get aiParsingEnabled => enableAIParsing ?? false;

  // Helper to convert String to ThemeMode
  ThemeMode get flutterThemeMode {
    switch (themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  // Helper for quiet hours time display
  String get quietHoursStartFormatted => _formatHour(quietHoursStart);
  String get quietHoursEndFormatted => _formatHour(quietHoursEnd);

  String _formatHour(int hour) {
    if (use24HourFormat) {
      return '${hour.toString().padLeft(2, '0')}:00';
    }
    final h = hour % 12 == 0 ? 12 : hour % 12;
    final amPm = hour < 12 ? 'AM' : 'PM';
    return '$h:00 $amPm';
  }
}

