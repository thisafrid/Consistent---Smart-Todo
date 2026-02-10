import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../providers/calendar_color_provider.dart';
import '../../providers/calendar_settings_provider.dart';
import '../../services/calendar/calendar_color_service.dart';

/// Calendar-specific settings screen
class CalendarSettingsScreen extends ConsumerWidget {
  const CalendarSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentMode = ref.watch(calendarColorModeProvider);

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('Calendar Settings'),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
      ),
      body: ListView(
        children: [
          // Color coding section
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Color Coding',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          
          // Color mode selector
          ListTile(
            leading: Icon(
              Icons.palette_outlined,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Color Tasks By'),
            subtitle: Text(CalendarColorService.getModeName(currentMode)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _showColorModeDialog(context, ref, currentMode),
          ),
          
          const Divider(height: 1),
          
          // Display options section
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              'Display Options',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey,
              ),
            ),
          ),
          
          // Show completed tasks toggle
          SwitchListTile(
            secondary: Icon(
              Icons.check_circle_outline,
              color: Theme.of(context).colorScheme.primary,
            ),
            title: const Text('Show Completed Tasks'),
            subtitle: const Text('Display completed tasks in calendar views'),
            value: ref.watch(showCompletedTasksProvider),
            onChanged: (value) {
              ref.read(showCompletedTasksProvider.notifier).toggleShowCompleted(value);
            },
          ),
          
          const Divider(height: 1),
          
          // Preview section
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Preview',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 12),
                _buildPreview(context, currentMode),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Show dialog to select color mode
  void _showColorModeDialog(
    BuildContext context,
    WidgetRef ref,
    CalendarColorMode currentMode,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Color Tasks By'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: CalendarColorMode.values.map((mode) {
            return RadioListTile<CalendarColorMode>(
              title: Text(CalendarColorService.getModeName(mode)),
              subtitle: Text(
                CalendarColorService.getModeDescription(mode),
                style: const TextStyle(fontSize: 12),
              ),
              value: mode,
              groupValue: currentMode,
              onChanged: (value) {
                if (value != null) {
                  ref.read(calendarColorModeProvider.notifier).setColorMode(value);
                  Navigator.pop(context);
                }
              },
            );
          }).toList(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  /// Build preview of current color mode
  Widget _buildPreview(BuildContext context, CalendarColorMode mode) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey[900] : Colors.grey[100],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            CalendarColorService.getModeName(mode),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          _buildPreviewChips(mode),
        ],
      ),
    );
  }

  /// Build preview chips for the selected mode
  Widget _buildPreviewChips(CalendarColorMode mode) {
    switch (mode) {
      case CalendarColorMode.priority:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildChip('Urgent Task', CalendarColorService.urgentColor),
            _buildChip('High Priority', CalendarColorService.highColor),
            _buildChip('Medium Priority', CalendarColorService.mediumColor),
            _buildChip('Low Priority', CalendarColorService.lowColor),
          ],
        );
      case CalendarColorMode.project:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildChip('Work Project', CalendarColorService.projectPalette[0]),
            _buildChip('Personal', CalendarColorService.projectPalette[1]),
            _buildChip('Fitness', CalendarColorService.projectPalette[2]),
            _buildChip('Learning', CalendarColorService.projectPalette[3]),
          ],
        );
      case CalendarColorMode.tag:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildChip('Work', CalendarColorService.projectPalette[0]),
            _buildChip('Personal', CalendarColorService.projectPalette[1]),
            _buildChip('Urgent', CalendarColorService.projectPalette[2]),
            _buildChip('Meeting', CalendarColorService.projectPalette[3]),
          ],
        );
    }
  }

  /// Build individual preview chip
  Widget _buildChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border(
          left: BorderSide(color: color, width: 3),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: CalendarColorService.getTextColor(color),
        ),
      ),
    );
  }
  
  /// Get show completed tasks setting from Hive
  Future<bool> _getShowCompletedSetting() async {
    final box = await Hive.openBox('preferences');
    return box.get('show_completed_in_calendar', defaultValue: true) as bool;
  }
  
  /// Set show completed tasks setting in Hive
  Future<void> _setShowCompletedSetting(bool value) async {
    final box = await Hive.openBox('preferences');
    await box.put('show_completed_in_calendar', value);
  }
}
