/// Reschedule Bottom Sheet
/// 
/// Beautiful bottom sheet for selecting reschedule date/time.
/// Shows smart suggestions with icons and exact time previews.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/task.dart';
import '../../providers/task_list_provider.dart';
import '../../services/reschedule/reschedule_service.dart';
import '../../services/settings_service.dart';
import '../../services/settings_service.dart';
import '../../utils/date_time_formatter.dart';

/// Show reschedule options bottom sheet
Future<void> showRescheduleBottomSheet(
  BuildContext context,
  Task task,
) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => RescheduleBottomSheet(task: task),
  );
}

/// Reschedule bottom sheet widget
class RescheduleBottomSheet extends ConsumerStatefulWidget {
  final Task task;

  const RescheduleBottomSheet({
    super.key,
    required this.task,
  });

  @override
  ConsumerState<RescheduleBottomSheet> createState() => _RescheduleBottomSheetState();
}

class _RescheduleBottomSheetState extends ConsumerState<RescheduleBottomSheet> {
  bool _isLoading = false;
  String? _smartTip;
  List<TimeSuggestion> _adaptiveSuggestions = [];

  @override
  void initState() {
    super.initState();
    _loadSmartTip();
  }

  Future<void> _loadSmartTip() async {
    // Check if smart tips are enabled in settings
    final settings = SettingsService().settings;
    
    // Legacy string tip
    final tip = await RescheduleService.instance.getSmartSuggestion(widget.task);
    
    // New adaptive suggestions
    final adaptive = await RescheduleService.instance.getAdaptiveSuggestions(widget.task);

    if (mounted) {
      setState(() {
        _smartTip = tip;
        _adaptiveSuggestions = adaptive;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final options = RescheduleService.instance.getAvailableOptions();

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.outline.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Header
              _buildHeader(theme, colorScheme),
              const SizedBox(height: 8),

              // Current due date
              if (widget.task.dueDate != null)
                _buildCurrentDueDate(colorScheme),

              // Smart tip
              if (_smartTip != null) ...[
                const SizedBox(height: 12),
                _buildSmartTip(colorScheme),
              ],
              
              // Adaptive Suggestions
              if (_adaptiveSuggestions.isNotEmpty) ...[
                const SizedBox(height: 12),
                ..._adaptiveSuggestions.map((s) => _buildAdaptiveSuggestion(colorScheme, s)),
              ],

              const SizedBox(height: 16),

              // Quick options
              _buildQuickOptions(options, colorScheme),

              const SizedBox(height: 16),

              // Custom date/time button
              _buildCustomPickerButton(colorScheme),

              // Loading overlay
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme, ColorScheme colorScheme) {
    return Row(
      children: [
        Icon(
          Icons.edit_calendar_rounded,
          color: colorScheme.primary,
          size: 28,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reschedule Task',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                widget.task.title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }

  Widget _buildCurrentDueDate(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.schedule,
            size: 16,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 8),
          Text(
            'Currently due: ${DateTimeFormatter.formatTaskDateTime(widget.task.dueDate, widget.task.dueTime)}',
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmartTip(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer.withOpacity(0.5),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: colorScheme.primary.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          const Text('💡', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _smartTip!,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 16),
            onPressed: () => setState(() => _smartTip = null),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
          ),
        ],
      ),
    );
  }

  Widget _buildAdaptiveSuggestion(ColorScheme colorScheme, TimeSuggestion suggestion) {
    // Helper to format date for display
    final now = DateTime.now();
    // Assuming suggestion.time implies "Tomorrow at time" as per logic, 
    // or we should store the date in suggestion. But TimeSuggestion only has TimeOfDay.
    // In RescheduleService, we assumed "Tomorrow". 
    // Ideally TimeSuggestion should support full DateTime or we infer/pass it.
    // For now, let's assume specific "tomorrow" context or we need to update TimeSuggestion to support date.
    // Wait, TimeSuggestion has TimeOfDay. 
    // We'll hardcode "Tomorrow" for the text since logic uses tomorrow.
    
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () async {
          final tomorrow = DateTime.now().add(const Duration(days: 1));
          final target = DateTime(
            tomorrow.year, tomorrow.month, tomorrow.day,
            suggestion.time.hour, suggestion.time.minute
          );
          await _rescheduleTask(target, 'adaptive');
        },
        borderRadius: BorderRadius.circular(8),
        child: Container(
         padding: const EdgeInsets.all(12),
         decoration: BoxDecoration(
           color: colorScheme.tertiaryContainer.withOpacity(0.4),
           borderRadius: BorderRadius.circular(8),
           border: Border.all(color: colorScheme.tertiary.withOpacity(0.3)),
         ),
         child: Row(
           children: [
             const Icon(Icons.auto_awesome, size: 18),
             const SizedBox(width: 12),
             Expanded(
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   Text(
                     'Suggestion: Tomorrow at ${suggestion.time.format(context)}',
                     style: TextStyle(
                       fontWeight: FontWeight.bold,
                       color: colorScheme.onTertiaryContainer,
                       fontSize: 13,
                     ),
                   ),
                   Text(
                     suggestion.reason,
                     style: TextStyle(
                       color: colorScheme.onTertiaryContainer.withOpacity(0.8),
                       fontSize: 12,
                     ),
                   ),
                 ],
               ),
             ),
             Text('Apply', style: TextStyle(
               fontWeight: FontWeight.bold,
               color: colorScheme.tertiary,
               fontSize: 12,
             )),
           ],
         ),
        ),
      ),
    );
  }

  Widget _buildQuickOptions(List<RescheduleOption> options, ColorScheme colorScheme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Options',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: colorScheme.onSurfaceVariant,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 12),
        ...options.map((option) => _buildOptionTile(option, colorScheme)),
      ],
    );
  }

  Widget _buildOptionTile(RescheduleOption option, ColorScheme colorScheme) {
    final dateTime = RescheduleService.instance.calculateRescheduleTime(option);
    final timeLabel = dateTime != null 
        ? RescheduleService.formatRescheduleTime(dateTime) 
        : 'Remove due date';

    final isNoDate = option == RescheduleOption.noDate;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isNoDate 
            ? colorScheme.errorContainer.withOpacity(0.3)
            : colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: _isLoading ? null : () => _selectOption(option),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            child: Row(
              children: [
                Text(
                  option.icon,
                  style: const TextStyle(fontSize: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        option.label,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isNoDate ? colorScheme.error : colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        timeLabel,
                        style: TextStyle(
                          fontSize: 12,
                          color: isNoDate 
                              ? colorScheme.error.withOpacity(0.7)
                              : colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomPickerButton(ColorScheme colorScheme) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isLoading ? null : _showCustomPicker,
        icon: const Icon(Icons.calendar_month),
        label: const Text('Pick Custom Date & Time'),
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
        ),
      ),
    );
  }

  Future<void> _selectOption(RescheduleOption option) async {
    HapticFeedback.mediumImpact();

    if (option == RescheduleOption.noDate) {
      await _confirmRemoveDate();
      return;
    }

    final newDate = RescheduleService.instance.calculateRescheduleTime(option);
    if (newDate != null) {
      await _rescheduleTask(newDate, option.name);
    }
  }

  Future<void> _confirmRemoveDate() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Due Date?'),
        content: Text(
          'Remove due date from "${widget.task.title}"?\n\nYou won\'t receive reminders for this task.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Remove Date'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _rescheduleTask(null, 'no_date');
    }
  }

  Future<void> _showCustomPicker() async {
    // Pick date first
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: widget.task.dueDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );

    if (pickedDate == null || !mounted) return;

    // Then pick time
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: widget.task.dueTime ?? const TimeOfDay(hour: 9, minute: 0),
    );

    if (pickedTime == null || !mounted) return;

    final newDateTime = DateTime(
      pickedDate.year,
      pickedDate.month,
      pickedDate.day,
      pickedTime.hour,
      pickedTime.minute,
    );

    await _rescheduleTask(newDateTime, 'custom');
  }

  Future<void> _rescheduleTask(DateTime? newDate, String optionUsed) async {
    setState(() => _isLoading = true);

    try {
      final rescheduledTask = await RescheduleService.instance.rescheduleTask(
        widget.task,
        newDate,
        optionUsed: optionUsed,
      );

      // Update provider
      ref.read(taskListProvider).updateTask(rescheduledTask);

      if (mounted) {
        Navigator.pop(context);

        // Show confirmation
        final message = newDate != null 
            ? '📅 Rescheduled to ${RescheduleService.formatRescheduleTime(newDate)}'
            : '📅 Due date removed';

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to reschedule: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }
}
