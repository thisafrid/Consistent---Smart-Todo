import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/settings.dart';
import '../../models/project.dart';
import '../../providers/settings_provider.dart';
import '../../providers/project_provider.dart';
import '../../services/settings_service.dart';
import '../../services/cache_service.dart';
import '../../widgets/settings_section.dart';
import '../../widgets/settings_tile.dart';
import '../../utils/smooth_page_route.dart';
import 'about_screen.dart';
import 'ai_settings_screen.dart';
import 'notification_settings_screen.dart';
import 'calendar_settings_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        centerTitle: true,
      ),
      body: settingsAsync.when(
        data: (settings) => ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // Appearance Section
            SettingsSection(
              title: 'Appearance',
              children: [
                SettingsTile(
                  leading: Icons.brightness_6_outlined,
                  title: 'Theme',
                  subtitle: _getThemeName(settings.themeMode),
                  onTap: () => _showThemeDialog(context, ref, settings.themeMode),
                ),
                SettingsTile(
                  leading: Icons.access_time,
                  title: 'Use 24-Hour Format',
                  trailing: Switch(
                    value: settings.use24HourFormat,
                    onChanged: (val) => ref
                        .read(settingsProvider.notifier)
                        .updateSettings(settings.copyWith(use24HourFormat: val)),
                  ),
                  showDivider: false,
                ),
              ],
            ),

            // Notifications Section
            SettingsSection(
              title: 'Notifications',
              children: [
                SettingsTile(
                  leading: Icons.notifications_outlined,
                  title: 'Notification Settings',
                  subtitle: 'Sound, vibration, quiet hours, sticky & more',
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const NotificationSettingsScreen(),
                    ),
                  ),
                  showDivider: false,
                ),
              ],
            ),

            // Calendar Section
            SettingsSection(
              title: 'Calendar',
              children: [
                SettingsTile(
                  leading: Icons.calendar_today_outlined,
                  title: 'Calendar Settings',
                  subtitle: 'Color coding, view preferences',
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CalendarSettingsScreen(),
                    ),
                  ),
                  showDivider: false,
                ),
              ],
            ),

            // Snooze & Reschedule Time Settings
            SettingsSection(
              title: 'Time Preferences',
              children: [
                SettingsTile(
                  leading: Icons.wb_twilight_rounded,
                  title: 'Morning Starts At',
                  subtitle: _formatHour(settings.morningHour),
                  onTap: () => _showHourPicker(context, ref, settings.morningHour, (h) {
                    ref.read(settingsProvider.notifier).updateSettings(
                          settings.copyWith(morningHour: h),
                        );
                  }),
                ),
                SettingsTile(
                  leading: Icons.nights_stay_outlined,
                  title: 'Evening Starts At',
                  subtitle: _formatHour(settings.eveningHour),
                  onTap: () => _showHourPicker(context, ref, settings.eveningHour, (h) {
                    ref.read(settingsProvider.notifier).updateSettings(
                          settings.copyWith(eveningHour: h),
                        );
                  }),
                  showDivider: false,
                ),
              ],
            ),

            // Tasks Section
            SettingsSection(
              title: 'Tasks',
              children: [
                SettingsTile(
                  leading: Icons.low_priority_outlined,
                  title: 'Default Priority',
                  subtitle: _capitalize(settings.defaultPriority),
                  onTap: () => _showPriorityDialog(context, ref, settings.defaultPriority),
                ),
                SettingsTile(
                  leading: Icons.folder_open_outlined,
                  title: 'Default Project',
                  subtitle: _getProjectName(ref, settings.defaultProjectId),
                  onTap: () => _showProjectDialog(context, ref, settings.defaultProjectId),
                  showDivider: false,
                ),
              ],
            ),

            // AI Features Section
            SettingsSection(
              title: 'AI Features',
              children: [
                SettingsTile(
                  leading: Icons.auto_awesome,
                  title: 'AI-Powered Parsing',
                  subtitle: (settings.enableAIParsing ?? false)
                      ? 'Enabled - Uses Gemini AI'
                      : 'Disabled - Uses offline parsing',
                  trailing: Switch(
                    value: settings.enableAIParsing ?? false,
                    onChanged: (val) => ref
                        .read(settingsProvider.notifier)
                        .updateSettings(settings.copyWith(enableAIParsing: val)),
                  ),
                ),
                SettingsTile(
                  leading: Icons.settings,
                  title: 'AI Settings',
                  subtitle: 'Configure API key & test connection',
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    SmoothPageRoute(page: const AISettingsScreen()),
                  ),
                  showDivider: false,
                ),
              ],
            ),


            // Privacy & Data Section
            SettingsSection(
              title: 'Privacy & Data',
              children: [
                SettingsTile(
                  leading: Icons.upload_file_outlined,
                  title: 'Export Tasks',
                  subtitle: 'Save as JSON',
                  onTap: () async {
                    final success = await SettingsService().exportTasks();
                    if (context.mounted && !success) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Export failed')),
                      );
                    }
                  },
                ),
                SettingsTile(
                  leading: Icons.file_download_outlined,
                  title: 'Import Tasks',
                  subtitle: 'Restore from JSON',
                  onTap: () async {
                    final success = await SettingsService().importTasks();
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(success 
                              ? 'Import successful. Please reload.' 
                              : 'Import failed or cancelled'),
                        ),
                      );
                    }
                  },
                ),
                SettingsTile(
                  leading: Icons.cleaning_services_outlined,
                  title: 'Clear Cache',
                  subtitle: 'Tap to see size and clear',
                  onTap: () => _showClearCacheDialog(context),
                ),
                // SettingsTile( // This tile was commented out or intended for a different section
                //   leading: Icons.delete_outline,
                //   title: 'Clear Completed Tasks',
                //   subtitle: 'Remove completed tasks from list',
                //   onTap: () => _showClearCompletedDialog(context, ref),
                // ),
                FutureBuilder<String>(
                  future: SettingsService().getDatabaseSize(),
                  builder: (context, snapshot) {
                    return SettingsTile(
                      leading: Icons.storage_outlined,
                      title: 'Database Size',
                      subtitle: snapshot.data ?? 'Calculating...',
                      showDivider: false,
                    );
                  },
                ),
              ],
            ),

            // About Section
            SettingsSection(
              title: 'About',
              children: [
                SettingsTile(
                  leading: Icons.info_outline,
                  title: 'About App',
                  onTap: () {
                    Navigator.push(
                      context,
                      SmoothPageRoute(page: const AboutScreen()),
                    );
                  },
                  showDivider: false,
                ),
              ],
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }

  String _getThemeName(String mode) {
    switch (mode) {
      case 'light':
        return 'Light';
      case 'dark':
        return 'Dark';
      case 'system':
        return 'System Default';
      default:
        return mode;
    }
  }

  String _capitalize(String s) =>
      s.isEmpty ? '' : '${s[0].toUpperCase()}${s.substring(1)}';

  String _getProjectName(WidgetRef ref, String projectId) {
    if (projectId == 'inbox') return 'Inbox';
    final projects = ref.watch(projectListProvider).asData?.value ?? [];
    return projects
        .firstWhere(
          (p) => p.id == projectId,
          orElse: () => Project(
            id: 'unknown',
            name: 'Unknown Project',
            colorValue: const Color(0xFF000000).value,
            iconCodePoint: Icons.folder.codePoint,
            createdAt: DateTime.now(),
          ),
        )
        .name;
  }

  // --- Dialogs ---

  void _showProjectDialog(BuildContext context, WidgetRef ref, String current) {
    final projects = ref.read(projectListProvider).asData?.value ?? [];

    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Default Project'),
        children: [
          RadioListTile<String>(
            title: const Text('Inbox'),
            value: 'inbox',
            groupValue: current,
            onChanged: (val) {
              ref.read(settingsProvider.notifier).updateSettings(
                    ref.read(settingsProvider).value!.copyWith(defaultProjectId: 'inbox'),
                  );
              Navigator.pop(context);
            },
          ),
          ...projects.map(
            (p) => RadioListTile<String>(
              title: Text(p.name),
              value: p.id,
              groupValue: current,
              onChanged: (val) {
                ref.read(settingsProvider.notifier).updateSettings(
                      ref.read(settingsProvider).value!.copyWith(defaultProjectId: p.id),
                    );
                Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showThemeDialog(BuildContext context, WidgetRef ref, String current) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Choose Theme'),
        children: [
          _buildRadioOption(context, ref, 'System Default', 'system', current, (val) {
            ref.read(settingsProvider.notifier).toggleTheme(val);
            Navigator.pop(context);
          }),
          _buildRadioOption(context, ref, 'Light', 'light', current, (val) {
            ref.read(settingsProvider.notifier).toggleTheme(val);
            Navigator.pop(context);
          }),
          _buildRadioOption(context, ref, 'Dark', 'dark', current, (val) {
            ref.read(settingsProvider.notifier).toggleTheme(val);
            Navigator.pop(context);
          }),
        ],
      ),
    );
  }

  void _showPriorityDialog(BuildContext context, WidgetRef ref, String current) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Default Priority'),
        children: [
          _buildRadioOption(context, ref, 'Low', 'low', current, (val) {
            ref.read(settingsProvider.notifier).updateSettings(
                  ref.read(settingsProvider).value!.copyWith(defaultPriority: 'low'),
                );
            Navigator.pop(context);
          }),
          _buildRadioOption(context, ref, 'Medium', 'medium', current, (val) {
            ref.read(settingsProvider.notifier).updateSettings(
                  ref.read(settingsProvider).value!.copyWith(defaultPriority: 'medium'),
                );
            Navigator.pop(context);
          }),
          _buildRadioOption(context, ref, 'High', 'high', current, (val) {
            ref.read(settingsProvider.notifier).updateSettings(
                  ref.read(settingsProvider).value!.copyWith(defaultPriority: 'high'),
                );
            Navigator.pop(context);
          }),
        ],
      ),
    );
  }



  Widget _buildRadioOption<T>(
    BuildContext context,
    WidgetRef ref,
    String label,
    T value,
    T groupValue,
    Function(T) onChanged,
  ) {
    return RadioListTile<T>(
      title: Text(label),
      value: value,
      groupValue: groupValue,
      onChanged: (val) {
        if (val != null) onChanged(val);
      },
    );
  }

  void _showClearCacheDialog(BuildContext context) {
    // Get cache size first
    CacheService().getCacheSizeInMB().then((cacheSize) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Clear Cache?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cache Size: ${cacheSize.toStringAsFixed(2)} MB',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 16),
              const Text('This will clear:'),
              const SizedBox(height: 8),
              const Text('• Temporary files'),
              const Text('• Search history'),
              const Text('• Hive database fragments'),
              const SizedBox(height: 16),
              Text(
                'Your tasks and settings will NOT be affected.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.green,
                      fontWeight: FontWeight.w500,
                    ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                Navigator.pop(context);
                // Show loading
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Clearing cache...')),
                  );
                }

                // Clear cache
                final cleared = await CacheService().clearCache();

                // Show result
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Cache cleared: ${cleared.toStringAsFixed(2)} MB freed',
                      ),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text('Clear Cache'),
            ),
          ],
        ),
      );
    });
  }

  // --- Snooze Helpers ---

  String _formatHour(int hour) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final h = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    return '$h:00 $period';
  }

  void _showHourPicker(
    BuildContext context, 
    WidgetRef ref, 
    int currentHour,
    Function(int) onSelected,
  ) async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: currentHour, minute: 0),
      initialEntryMode: TimePickerEntryMode.dial,
    );
    
    if (time != null) {
      onSelected(time.hour);
    }
  }

  void _showSnoozeDurationDialog(BuildContext context, WidgetRef ref, int current) {
    showDialog(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Default Snooze Duration'),
        children: [
          _buildRadioOption(context, ref, '15 minutes', 15, current, (val) {
            ref.read(settingsProvider.notifier).updateSettings(
                  ref.read(settingsProvider).value!.copyWith(defaultSnoozeMinutes: val),
                );
            Navigator.pop(context);
          }),
          _buildRadioOption(context, ref, '30 minutes', 30, current, (val) {
            ref.read(settingsProvider.notifier).updateSettings(
                  ref.read(settingsProvider).value!.copyWith(defaultSnoozeMinutes: val),
                );
            Navigator.pop(context);
          }),
          _buildRadioOption(context, ref, '1 hour', 60, current, (val) {
            ref.read(settingsProvider.notifier).updateSettings(
                  ref.read(settingsProvider).value!.copyWith(defaultSnoozeMinutes: val),
                );
            Navigator.pop(context);
          }),
        ],
      ),
    );
  }

}
