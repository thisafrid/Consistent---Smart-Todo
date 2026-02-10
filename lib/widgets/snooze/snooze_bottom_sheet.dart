/// Snooze Bottom Sheet
/// 
/// Beautiful bottom sheet for selecting snooze duration.
/// Shows 6 options with icons and progressive limits.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/task.dart';
import '../../providers/task_list_provider.dart';
import '../../services/snooze/snooze_service.dart';

/// Show snooze options bottom sheet
Future<void> showSnoozeBottomSheet(
  BuildContext context,
  Task task,
) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => SnoozeBottomSheet(task: task),
  );
}

/// Snooze bottom sheet widget
class SnoozeBottomSheet extends ConsumerStatefulWidget {
  final Task task;

  const SnoozeBottomSheet({
    super.key,
    required this.task,
  });

  @override
  ConsumerState<SnoozeBottomSheet> createState() => _SnoozeBottomSheetState();
}

class _SnoozeBottomSheetState extends ConsumerState<SnoozeBottomSheet> {
  bool _isLoading = false;
  late Future<List<SnoozeDuration>> _optionsFuture;

  @override
  void initState() {
    super.initState();
    _optionsFuture = SnoozeService.instance.getAvailableOptions(widget.task.snoozeCount);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isMaxed = widget.task.isSnoozeMaxed;

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: SafeArea(
        child: Padding(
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

              // Title
              Row(
                children: [
                  Icon(
                    Icons.snooze_rounded,
                    color: colorScheme.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Snooze Task',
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
                ],
              ),
              const SizedBox(height: 8),

              // Snooze count warning
              if (widget.task.snoozeCount > 0)
                _buildSnoozeWarning(colorScheme),

              const SizedBox(height: 16),

              // Max snooze reached message or options
              if (isMaxed)
                _buildMaxSnoozeMessage(colorScheme)
              else
                FutureBuilder<List<SnoozeDuration>>(
                  future: _optionsFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    
                    if (snapshot.hasError) {
                      return Center(
                        child: Text('Error loading options: ${snapshot.error}'),
                      );
                    }
                    
                    final options = snapshot.data ?? SnoozeDuration.values.toList();
                    return _buildSnoozeOptions(options, colorScheme);
                  },
                ),

              // Loading overlay
              if (_isLoading)
                const Center(
                  child: CircularProgressIndicator(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSnoozeWarning(ColorScheme colorScheme) {
    final count = widget.task.snoozeCount;
    Color bgColor;
    String message;
    IconData icon;

    if (count >= 3) {
      bgColor = colorScheme.errorContainer;
      message = 'Snoozed $count times! Time to take action.';
      icon = Icons.warning_amber_rounded;
    } else if (count >= 2) {
      bgColor = colorScheme.tertiaryContainer;
      message = 'Snoozed $count times. Options limited.';
      icon = Icons.info_outline_rounded;
    } else {
      bgColor = colorScheme.surfaceContainerHighest;
      message = 'Snoozed $count time.';
      icon = Icons.snooze_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 8),
          Text(
            message,
            style: TextStyle(
              fontSize: 13,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMaxSnoozeMessage(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.timer_off_outlined,
            size: 48,
            color: colorScheme.error,
          ),
          const SizedBox(height: 12),
          Text(
            'Maximum snoozes reached!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onErrorContainer,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This task has been snoozed ${widget.task.snoozeCount} times.\nTime to complete, reschedule, or delete it.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colorScheme.onErrorContainer,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _completeTask(),
                  icon: const Icon(Icons.check),
                  label: const Text('Complete'),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    // TODO: Open reschedule dialog
                  },
                  icon: const Icon(Icons.edit_calendar),
                  label: const Text('Reschedule'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: TextButton.icon(
              onPressed: () => _deleteTask(),
              icon: Icon(Icons.delete_outline, color: colorScheme.error),
              label: Text(
                'Not Important',
                style: TextStyle(color: colorScheme.error),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteTask() async {
    // Confirm deletion
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Task?'),
        content: Text('Delete "${widget.task.title}"? This cannot be undone.'),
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
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _isLoading = true);
      try {
        await ref.read(taskListProvider).removeTask(widget.task.id);
        
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Row(
                children: [
                  Icon(Icons.delete, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('Task deleted'),
                ],
              ),
              duration: Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e'),
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
          );
          setState(() => _isLoading = false);
        }
      }
    }
  }

  Widget _buildSnoozeOptions(List<SnoozeDuration> options, ColorScheme colorScheme) {
    return Column(
      children: [
        // First row - short durations
        Row(
          children: [
            if (options.contains(SnoozeDuration.fifteenMinutes))
              Expanded(child: _buildOptionButton(SnoozeDuration.fifteenMinutes, colorScheme)),
            if (options.contains(SnoozeDuration.thirtyMinutes)) ...[
              const SizedBox(width: 12),
              Expanded(child: _buildOptionButton(SnoozeDuration.thirtyMinutes, colorScheme)),
            ],
          ],
        ),
        const SizedBox(height: 12),
        // Second row - medium durations
        Row(
          children: [
            if (options.contains(SnoozeDuration.oneHour))
              Expanded(child: _buildOptionButton(SnoozeDuration.oneHour, colorScheme)),
            if (options.contains(SnoozeDuration.twoHours)) ...[
              const SizedBox(width: 12),
              Expanded(child: _buildOptionButton(SnoozeDuration.twoHours, colorScheme)),
            ],
          ],
        ),
        if (options.contains(SnoozeDuration.thisEvening) || 
            options.contains(SnoozeDuration.tomorrowMorning)) ...[
          const SizedBox(height: 12),
          // Third row - time-based durations
          Row(
            children: [
              if (options.contains(SnoozeDuration.thisEvening))
                Expanded(child: _buildOptionButton(SnoozeDuration.thisEvening, colorScheme)),
              if (options.contains(SnoozeDuration.tomorrowMorning)) ...[
                const SizedBox(width: 12),
                Expanded(child: _buildOptionButton(SnoozeDuration.tomorrowMorning, colorScheme)),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildOptionButton(SnoozeDuration duration, ColorScheme colorScheme) {
    final snoozeUntil = SnoozeService.instance.calculateSnoozeTime(duration);
    final timeLabel = SnoozeService.formatSnoozeTime(snoozeUntil);

    return Material(
      color: colorScheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: _isLoading ? null : () => _snoozeFor(duration),
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                duration.icon,
                style: const TextStyle(fontSize: 28),
              ),
              const SizedBox(height: 8),
              Text(
                duration.label,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
                textAlign: TextAlign.center,
              ),
              Text(
                timeLabel,
                style: TextStyle(
                  fontSize: 12,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _snoozeFor(SnoozeDuration duration) async {
    setState(() => _isLoading = true);

    try {
      final snoozedTask = await SnoozeService.instance.snoozeTask(
        widget.task,
        duration,
      );

      // Update provider state
      ref.read(taskListProvider).updateTask(snoozedTask);

      if (mounted) {
        Navigator.pop(context);
        
        // Show confirmation
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.snooze, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Text('Snoozed ${SnoozeService.formatSnoozeTime(snoozedTask.snoozedUntil!)}'),
              ],
            ),
            duration: const Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to snooze: $e'),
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

  Future<void> _completeTask() async {
    setState(() => _isLoading = true);

    try {
      await ref.read(taskListProvider).toggleComplete(widget.task.id);
      
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Task completed!'),
              ],
            ),
            duration: Duration(seconds: 2),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to complete: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
        setState(() => _isLoading = false);
      }
    }
  }
}
