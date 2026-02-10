/// Notification Settings Screen
/// 
/// Comprehensive settings for notification behavior including:
/// - General notification settings
/// - Sticky notification settings
/// - Quiet hours / DND
/// - Snooze settings
/// - Reschedule settings
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../providers/settings_provider.dart';
import '../../models/settings.dart';
import '../../services/notifications/quiet_hours_service.dart';
import '../../services/notifications/notification_service.dart';
// import 'notification_analytics_screen.dart'; // Removed
import 'notification_testing_screen.dart';
import 'notification_channels_screen.dart';

/// Notification settings screen with comprehensive controls
class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
      ),
      body: settingsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (settings) => _buildSettingsList(context, ref, settings, colorScheme),
      ),
    );
  }

  Widget _buildSettingsList(
    BuildContext context, 
    WidgetRef ref, 
    SettingsModel settings,
    ColorScheme colorScheme,
  ) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        // ========== General Section ==========
        _SectionHeader(title: 'General', icon: Icons.notifications_outlined),
        
        _SettingsTile(
          icon: Icons.notifications_active_outlined,
          title: 'Enable Notifications',
          subtitle: 'Receive reminders for your tasks',
          trailing: Switch(
            value: settings.notificationsEnabled,
            onChanged: (value) => ref.read(settingsProvider.notifier)
                .updateSettings(settings.copyWith(notificationsEnabled: value)),
          ),
        ),
        
        _SettingsTile(
          icon: Icons.timer_outlined,
          title: 'Reminder Time',
          subtitle: '${settings.notificationMinutes} minutes before',
          onTap: () => _showReminderTimeDialog(context, ref, settings.notificationMinutes),
          enabled: settings.notificationsEnabled,
        ),
        
        _SettingsTile(
          icon: Icons.volume_up_outlined,
          title: 'Sound',
          subtitle: 'Play sound for notifications',
          trailing: Switch(
            value: settings.soundEnabled,
            onChanged: settings.notificationsEnabled 
                ? (value) => ref.read(settingsProvider.notifier)
                    .updateSettings(settings.copyWith(soundEnabled: value))
                : null,
          ),
          enabled: settings.notificationsEnabled,
        ),
        
        _SettingsTile(
          icon: Icons.vibration_outlined,
          title: 'Vibration',
          subtitle: 'Vibrate for notifications',
          trailing: Switch(
            value: settings.vibration,
            onChanged: settings.notificationsEnabled 
                ? (value) => ref.read(settingsProvider.notifier)
                    .updateSettings(settings.copyWith(vibration: value))
                : null,
          ),
          enabled: settings.notificationsEnabled,
        ),

        _SettingsTile(
          icon: Icons.tune_outlined,
          title: 'Notification Channels',
          subtitle: 'Customize sounds and behavior per priority',
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const NotificationChannelsScreen(),
            ),
          ),
          enabled: settings.notificationsEnabled,
        ),

        const Divider(height: 32),

        // ========== Sticky Notifications Section ==========
        _SectionHeader(title: 'Sticky Notifications', icon: Icons.push_pin_outlined),
        
        _SettingsTile(
          icon: Icons.push_pin_outlined,
          title: 'Enable Sticky Notifications',
          subtitle: 'Persist important task reminders',
          trailing: Switch(
            value: settings.stickyEnabled,
            onChanged: settings.notificationsEnabled 
                ? (value) => ref.read(settingsProvider.notifier)
                    .updateSettings(settings.copyWith(stickyEnabled: value))
                : null,
          ),
          enabled: settings.notificationsEnabled,
        ),
        
        _SettingsTile(
          icon: Icons.priority_high_outlined,
          title: 'When to Use Sticky',
          subtitle: QuietHoursService.instance.getStickyModeDescription(settings.stickyMode),
          onTap: settings.stickyEnabled 
              ? () => _showStickyModeDialog(context, ref, settings)
              : null,
          enabled: settings.stickyEnabled && settings.notificationsEnabled,
        ),
        


        const Divider(height: 32),

        // ========== Quiet Hours Section ==========
        _SectionHeader(title: 'Quiet Hours', icon: Icons.do_not_disturb_on_outlined),
        
        _SettingsTile(
          icon: Icons.bedtime_outlined,
          title: 'Enable Quiet Hours',
          subtitle: QuietHoursService.instance.getQuietHoursStatus(),
          trailing: Switch(
            value: settings.quietHoursEnabled,
            onChanged: settings.notificationsEnabled 
                ? (value) => ref.read(settingsProvider.notifier)
                    .updateSettings(settings.copyWith(quietHoursEnabled: value))
                : null,
          ),
          enabled: settings.notificationsEnabled,
        ),
        
        _SettingsTile(
          icon: Icons.access_time_outlined,
          title: 'Start Time',
          subtitle: settings.quietHoursStartFormatted,
          onTap: settings.quietHoursEnabled 
              ? () => _showTimePicker(context, ref, settings, 'start')
              : null,
          enabled: settings.quietHoursEnabled && settings.notificationsEnabled,
        ),
        
        _SettingsTile(
          icon: Icons.wb_sunny_outlined,
          title: 'End Time',
          subtitle: settings.quietHoursEndFormatted,
          onTap: settings.quietHoursEnabled 
              ? () => _showTimePicker(context, ref, settings, 'end')
              : null,
          enabled: settings.quietHoursEnabled && settings.notificationsEnabled,
        ),
        
        _SettingsTile(
          icon: Icons.warning_amber_outlined,
          title: 'Allow Urgent Tasks',
          subtitle: 'Show urgent task notifications during quiet hours',
          trailing: Switch(
            value: settings.allowUrgentDuringQuiet,
            onChanged: settings.quietHoursEnabled 
                ? (value) => ref.read(settingsProvider.notifier)
                    .updateSettings(settings.copyWith(allowUrgentDuringQuiet: value))
                : null,
          ),
          enabled: settings.quietHoursEnabled && settings.notificationsEnabled,
        ),

        const Divider(height: 32),

        // ========== Snooze Section ==========
        _SectionHeader(title: 'Snooze', icon: Icons.snooze_outlined),
        
        _SettingsTile(
          icon: Icons.timer_outlined,
          title: 'Default Snooze Duration',
          subtitle: '${settings.defaultSnoozeMinutes} minutes',
          onTap: () => _showSnoozeDurationDialog(context, ref, settings),
        ),
        


        const Divider(height: 32),

        // ========== Reschedule Section ==========
        _SectionHeader(title: 'Reschedule', icon: Icons.edit_calendar_outlined),
        

        
        _SettingsTile(
          icon: Icons.weekend_outlined,
          title: 'Include Weekends',
          subtitle: 'Show weekend options in reschedule suggestions',
          trailing: Switch(
            value: settings.includeWeekendsInSuggestions,
            onChanged: (value) => ref.read(settingsProvider.notifier)
                .updateSettings(settings.copyWith(includeWeekendsInSuggestions: value)),
          ),
        ),

        const Divider(height: 32),



        // ========== Developer Tools ==========
        _SectionHeader(title: 'Developer Tools', icon: Icons.developer_mode),

        _SettingsTile(
          icon: Icons.bug_report_outlined,
          title: 'Notification Testing',
          subtitle: 'Send test notifications and check permissions',
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const NotificationTestingScreen(),
            ),
          ),
        ),

        _SettingsTile(
          icon: Icons.delete_sweep_outlined,
          title: 'Clear All Notifications',
          subtitle: 'Cancel all scheduled reminders',
          onTap: () async {
            final confirm = await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Clear All Notifications?'),
                content: const Text(
                  'This will cancel all scheduled notifications. You may miss reminders. This is intended for debugging or resetting state.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    child: const Text('Clear All'),
                  ),
                ],
              ),
            );
            
            if (confirm == true) {
              await NotificationService.instance.cancelAllNotifications();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('All notifications cleared')),
                );
              }
            }
          },
        ),

        const SizedBox(height: 32),
      ],
    );
  }

  // ========== Dialogs ==========

  void _showReminderTimeDialog(BuildContext context, WidgetRef ref, int current) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Reminder Time'),
        children: [
          _buildRadioOption(context, ref, 'At due time', 0, current),
          _buildRadioOption(context, ref, '5 minutes before', 5, current),
          _buildRadioOption(context, ref, '10 minutes before', 10, current),
          _buildRadioOption(context, ref, '15 minutes before', 15, current),
          _buildRadioOption(context, ref, '30 minutes before', 30, current),
          _buildRadioOption(context, ref, '1 hour before', 60, current),
        ],
      ),
    );
  }

  Widget _buildRadioOption(BuildContext context, WidgetRef ref, String label, int value, int current) {
    return RadioListTile<int>(
      title: Text(label),
      value: value,
      groupValue: current,
      onChanged: (val) {
        if (val != null) {
          ref.read(settingsProvider.notifier).setNotificationMinutes(val);
          Navigator.pop(context);
        }
      },
    );
  }

  void _showStickyModeDialog(BuildContext context, WidgetRef ref, SettingsModel settings) {
    final options = [
      ('urgent', 'Only Urgent Tasks', 'Most important tasks only'),
      ('urgent_high', 'Urgent & High Priority', 'Recommended'),
      ('all_overdue', 'All Overdue Tasks', 'Any task past its due date'),
    ];

    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('When to Use Sticky'),
        children: options.map((option) => RadioListTile<String>(
          value: option.$1,
          groupValue: settings.stickyMode,
          title: Text(option.$2),
          subtitle: Text(option.$3),
          onChanged: (value) {
            if (value != null) {
              ref.read(settingsProvider.notifier).updateSettings(
                settings.copyWith(stickyMode: value),
              );
              Navigator.pop(context);
            }
          },
        )).toList(),
      ),
    );
  }

  void _showMaxStickyDialog(BuildContext context, WidgetRef ref, SettingsModel settings) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Maximum Sticky Notifications'),
        children: [1, 2, 3, 4, 5].map((value) => RadioListTile<int>(
          value: value,
          groupValue: settings.maxSimultaneousSticky,
          title: Text('$value notification${value > 1 ? 's' : ''}'),
          onChanged: (v) {
            if (v != null) {
              ref.read(settingsProvider.notifier).updateSettings(
                settings.copyWith(maxSimultaneousSticky: v),
              );
              Navigator.pop(context);
            }
          },
        )).toList(),
      ),
    );
  }

  Future<void> _showTimePicker(
    BuildContext context, 
    WidgetRef ref, 
    SettingsModel settings,
    String type,
  ) async {
    final currentHour = type == 'start' ? settings.quietHoursStart : settings.quietHoursEnd;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: currentHour, minute: 0),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: child!,
      ),
    );

    if (time != null) {
      if (type == 'start') {
        ref.read(settingsProvider.notifier).updateSettings(
          settings.copyWith(quietHoursStart: time.hour),
        );
      } else {
        ref.read(settingsProvider.notifier).updateSettings(
          settings.copyWith(quietHoursEnd: time.hour),
        );
      }
    }
  }

  void _showSnoozeDurationDialog(BuildContext context, WidgetRef ref, SettingsModel settings) {
    final options = [15, 30, 60];
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Default Snooze Duration'),
        children: options.map((mins) => RadioListTile<int>(
          value: mins,
          groupValue: settings.defaultSnoozeMinutes,
          title: Text(mins == 60 ? '1 hour' : '$mins minutes'),
          onChanged: (v) {
            if (v != null) {
              ref.read(settingsProvider.notifier).updateSettings(
                settings.copyWith(defaultSnoozeMinutes: v),
              );
              Navigator.pop(context);
            }
          },
        )).toList(),
      ),
    );
  }

  void _showMaxSnoozesDialog(BuildContext context, WidgetRef ref, SettingsModel settings) {
    final options = [3, 5, 10, -1];
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Maximum Snoozes Per Task'),
        children: options.map((value) => RadioListTile<int>(
          value: value,
          groupValue: settings.maxSnoozesPerTask,
          title: Text(value == -1 ? 'Unlimited' : '$value times'),
          onChanged: (v) {
            if (v != null) {
              ref.read(settingsProvider.notifier).updateSettings(
                settings.copyWith(maxSnoozesPerTask: v),
              );
              Navigator.pop(context);
            }
          },
        )).toList(),
      ),
    );
  }
}

// ========== Helper Widgets ==========

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;

  const _SectionHeader({required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: colorScheme.primary),
          const SizedBox(width: 8),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool enabled;

  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final opacity = enabled ? 1.0 : 0.5;

    return ListTile(
      leading: Icon(
        icon,
        color: colorScheme.onSurfaceVariant.withOpacity(opacity),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          color: colorScheme.onSurface.withOpacity(opacity),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(
          fontSize: 13,
          color: colorScheme.onSurfaceVariant.withOpacity(opacity),
        ),
      ),
      trailing: trailing,
      onTap: enabled ? onTap : null,
    );
  }
}
