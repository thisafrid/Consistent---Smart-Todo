/// Task Details Screen
///
/// Full-screen editor for viewing and editing all task properties.
library;

import 'dart:async';
import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/task.dart';
import '../../models/subtask.dart';
import '../../providers/task_list_provider.dart';
import '../../services/database/subtask_database_service.dart';
import '../../services/notifications/notification_service.dart';
import '../../services/settings_service.dart';
import '../../widgets/priority_selector.dart';
import '../../widgets/tags_input_field.dart';

import '../quick_add/google_recurrence_picker.dart';
import '../../models/recurring_pattern.dart';
import '../../widgets/project_selector_tile.dart';
import '../../widgets/duration_picker.dart';
import '../../widgets/recurrence_icon.dart';
import 'subtasks_section.dart';
import 'recurrence_picker.dart';
import '../../widgets/animations/animated_strikethrough.dart';
import '../../utils/smooth_page_route.dart';
import '../../utils/date_time_formatter.dart';
import '../../services/snooze/snooze_service.dart';
import '../../widgets/snooze/snooze_bottom_sheet.dart';
import '../../widgets/reschedule/reschedule_bottom_sheet.dart';

/// Opens the task details screen
Future<void> openTaskDetails(BuildContext context, Task task) {
  return Navigator.of(context).push(
    SlideUpPageRoute(
      page: TaskDetailsScreen(task: task),
    ),
  );
}

/// Main screen for viewing and editing task details
class TaskDetailsScreen extends ConsumerStatefulWidget {
  final Task task;

  const TaskDetailsScreen({
    super.key,
    required this.task,
  });

  @override
  ConsumerState<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends ConsumerState<TaskDetailsScreen> {
  late TextEditingController _titleController;
  late TextEditingController _notesController;
  late Task _editedTask;
  late List<Subtask> _subtasks;
  bool _isDirty = false;
  Timer? _debounceTimer;

  @override
  void initState() {
    super.initState();
    _editedTask = widget.task;
    _titleController = TextEditingController(text: widget.task.title);
    _notesController = TextEditingController(text: widget.task.description ?? '');
    _subtasks = [];
    _loadSubtasks();
    
    // Listen for changes
    _titleController.addListener(_onTextChanged);
    _notesController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    _isDirty = true;
    _debounceSave();
  }

  void _debounceSave() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) {
        _saveTask();
      }
    });
  }

  void _loadSubtasks() {
    try {
      final subtaskService = SubtaskDatabaseService.instance;
      final subtasks = subtaskService.getSubtasksByParentId(widget.task.id);
      setState(() {
        _subtasks = subtasks;
      });
    } catch (e) {
      developer.log('Failed to load subtasks: $e', name: 'TaskDetailsScreen');
    }
  }



  @override
  void dispose() {
    _debounceTimer?.cancel();
    // Save any unsaved changes immediately without using async _saveTask
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Unified save method
  Future<void> _saveTask() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return; 

    // Update the local task object with current text values
    final taskToSave = _editedTask.copyWith(
      title: title,
      description: _notesController.text.trim(),
    );

    try {
      await ref.read(taskListProvider).updateTask(taskToSave);
      
      if (mounted) {
        setState(() {
          _isDirty = false;
          _editedTask = taskToSave; // Update source of truth
        });
      }
      
      developer.log('Task saved: ${taskToSave.id}', name: 'TaskDetailsScreen');

      // Reschedule notification if needed
      if (taskToSave.dueDate != null && !taskToSave.isCompleted) {
         try {
          final settings = SettingsService().settings;
          await NotificationService.instance.scheduleTaskNotification(
            taskToSave,
            vibrationEnabled: settings.vibration,
            soundEnabled: true,
          );
        } catch (e) {
          developer.log('Failed to reschedule notification', error: e);
        }
      }
    } catch (e) {
      developer.log('Failed to save task', error: e);
    }
  }

  Future<void> _deleteTask() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: const Text(
          'This will permanently delete this task and all its subtasks. '
          'Any scheduled notifications will be cancelled.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    
    if (confirmed == true) {
      HapticFeedback.heavyImpact();
      
      try {
        // Delete subtasks first
        await SubtaskDatabaseService.instance.deleteSubtasksByParentId(widget.task.id);
        
        // Delete task
        await ref.read(taskListProvider).removeTask(widget.task.id);
        
        if (mounted) {
          Navigator.pop(context);
        }
      } catch (e) {
        developer.log('Failed to delete task', error: e);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Failed to delete: $e'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  void _handleMenuAction(String action) {
    switch (action) {
      case 'duplicate':
        _duplicateTask();
        break;
      case 'share':
        _shareTask();
        break;
      case 'delete':
        _deleteTask();
        break;
    }
  }

  Future<void> _duplicateTask() async {
    HapticFeedback.mediumImpact();
    
    try {
      // Create a new task with the same properties
      final newTask = Task(
        id: '${DateTime.now().millisecondsSinceEpoch}',
        title: '${_editedTask.title} (copy)',
        description: _editedTask.description,
        createdAt: DateTime.now(),
        dueDate: _editedTask.dueDate,
        dueTime: _editedTask.dueTime,
        priority: _editedTask.priority,
        status: TaskStatus.pending,
        tags: List.from(_editedTask.tags),
        estimatedDuration: _editedTask.estimatedDuration,
        recurringPattern: null,
        projectId: _editedTask.projectId,
      );
      
      await ref.read(taskListProvider).addTask(newTask);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Task duplicated'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      developer.log('Failed to duplicate task', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to duplicate: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _shareTask() {
    final buffer = StringBuffer();
    buffer.writeln('📋 ${_editedTask.title}');
    
    if (_editedTask.description?.isNotEmpty ?? false) {
      buffer.writeln();
      buffer.writeln(_editedTask.description);
    }
    
    if (_editedTask.dueDate != null) {
      buffer.writeln();
      buffer.writeln('📅 Due: ${DateTimeFormatter.formatTaskDateTime(_editedTask.dueDate, _editedTask.dueTime)}');
    }
    
    if (_editedTask.priority != TaskPriority.none) {
      buffer.writeln('🚩 Priority: ${_editedTask.priority.name.toUpperCase()}');
    }
    
    if (_subtasks.isNotEmpty) {
      buffer.writeln();
      buffer.writeln('Subtasks:');
      for (final subtask in _subtasks) {
        final checkbox = subtask.isCompleted ? '☑️' : '⬜';
        buffer.writeln('$checkbox ${subtask.title}');
      }
    }
    
    if (_editedTask.tags.isNotEmpty) {
      buffer.writeln();
      buffer.writeln(_editedTask.tags.map((t) => '#$t').join(' '));
    }
    
    SharePlus.instance.share(ShareParams(text: buffer.toString(), title: _editedTask.title));
  }

  void _toggleComplete() {
    HapticFeedback.mediumImpact();
    setState(() {
      if (_editedTask.isCompleted) {
        _editedTask = _editedTask.copyWith(
          status: TaskStatus.pending,
          completedAt: null,
        );
      } else {
        _editedTask = _editedTask.copyWith(
          status: TaskStatus.completed,
          completedAt: DateTime.now(),
        );
      }
      _saveTask();
    });
  }

  void _updatePriority(TaskPriority priority) {
    setState(() {
      _editedTask = _editedTask.copyWith(priority: priority);
      _saveTask();
    });
  }

  void _updateProject(String? projectId) {
    setState(() {
      _editedTask = _editedTask.copyWith(projectId: projectId);
      _saveTask();
    });
  }

  void _updateTags(List<String> tags) {
    setState(() {
      _editedTask = _editedTask.copyWith(tags: tags);
      _saveTask();
    });
  }

  void _updateDuration(Duration? duration) {
    setState(() {
      _editedTask = _editedTask.copyWith(estimatedDuration: duration);
      _saveTask();
    });
  }

  void _onSubtasksReordered(int oldIndex, int newIndex) async {
    final subtask = _subtasks.removeAt(oldIndex);
    _subtasks.insert(newIndex, subtask);
    
    // Update sort orders
    for (int i = 0; i < _subtasks.length; i++) {
      final updated = _subtasks[i].copyWith(sortOrder: i);
      _subtasks[i] = updated;
      await SubtaskDatabaseService.instance.updateSubtask(updated);
    }
    setState(() {});
  }

  List<String> _getExistingTags() {
    // Get all unique tags from existing tasks
    final taskState = ref.read(taskListProvider).state;
    final allTags = <String>{};
    for (final task in taskState.tasks) {
      allTags.addAll(task.tags);
    }
    return allTags.toList()..sort();
  }

  Future<void> _selectDueDate() async {
    final now = DateTime.now();
    final initialDate = _editedTask.dueDate ?? now;
    
    final date = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    
    if (date != null) {
      TimeOfDay? time;
      
      // Only ask for time if user wants to set one
      if (mounted) {
        final shouldSetTime = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Set a specific time?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('No, all day'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Yes'),
              ),
            ],
          ),
        );
        
        if (shouldSetTime == true && mounted) {
          time = await showTimePicker(
            context: context,
            initialTime: _editedTask.dueTime ?? TimeOfDay.now(),
          );
        }
      }
      
      setState(() {
        _editedTask = _editedTask.copyWith(
          dueDate: date,
          dueTime: time ?? _editedTask.dueTime,
        );
        _saveTask();
      });
    }
  }

  void _clearDueDate() {
    setState(() {
      _editedTask = Task(
        id: _editedTask.id,
        title: _editedTask.title,
        description: _editedTask.description,
        createdAt: _editedTask.createdAt,
        dueDate: null,
        dueTime: null,
        priority: _editedTask.priority,
        status: _editedTask.status,
        tags: _editedTask.tags,
        estimatedDuration: _editedTask.estimatedDuration,
        recurringPattern: _editedTask.recurringPattern,
        parentTaskId: _editedTask.parentTaskId,
        sortOrder: _editedTask.sortOrder,
        completedAt: _editedTask.completedAt,
        sourceText: _editedTask.sourceText,
        projectId: _editedTask.projectId,
      );
      _saveTask();
    });
  }

  // Subtask handlers
  void _onSubtaskAdded(Subtask subtask) async {
    try {
      await SubtaskDatabaseService.instance.addSubtask(subtask);
      setState(() {
        _subtasks = [..._subtasks, subtask];
      });
    } catch (e) {
      developer.log('Failed to add subtask', error: e);
    }
  }

  void _onSubtaskUpdated(Subtask subtask) async {
    try {
      await SubtaskDatabaseService.instance.updateSubtask(subtask);
      setState(() {
        _subtasks = _subtasks.map((s) => s.id == subtask.id ? subtask : s).toList();
      });
    } catch (e) {
      developer.log('Failed to update subtask', error: e);
    }
  }

  void _onSubtaskDeleted(String id) async {
    try {
      await SubtaskDatabaseService.instance.deleteSubtask(id);
      setState(() {
        _subtasks = _subtasks.where((s) => s.id != id).toList();
      });
    } catch (e) {
      developer.log('Failed to delete subtask', error: e);
    }
  }

  Future<void> _showSnoozeOptions() async {
    await showSnoozeBottomSheet(context, _editedTask);
    // Refresh task after bottom sheet closes (it updates provider directly)
    if (mounted) {
      final updatedTask = ref.read(taskListProvider).state.tasks
          .firstWhere((t) => t.id == _editedTask.id, orElse: () => _editedTask);
      setState(() {
        _editedTask = updatedTask;
      });
    }
  }

  Future<void> _cancelSnooze() async {
    try {
      final updatedTask = await SnoozeService.instance.cancelSnooze(widget.task);
      if (mounted) {
        setState(() {
          _editedTask = updatedTask;
        });
        // Update provider
        ref.read(taskListProvider).updateTask(updatedTask);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Snooze cancelled'),
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 2),
            margin: EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      developer.log('Failed to cancel snooze', error: e);
    }
  }

  Widget _buildSnoozeSection(bool isDark) {
    if (!_editedTask.isSnoozed) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark 
            ? const Color(0xFF1E1E1E) 
            : const Color(0xFFFFF3E0), // Light orange background for light mode
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark 
              ? Colors.orange.withOpacity(0.3) 
              : Colors.orange.withOpacity(0.3),
        ),
      ),
      child: Row(
        children: [
          const Icon(Icons.snooze_rounded, color: Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Snoozed',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.orange[200] : Colors.orange[900],
                  ),
                ),
                Text(
                  'Until ${SnoozeService.formatSnoozeTime(_editedTask.snoozedUntil!)}',
                  style: TextStyle(
                    color: isDark ? Colors.orange[100] : Colors.orange[800],
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              _cancelSnooze();
            },
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return Scaffold(
        backgroundColor: isDark ? const Color(0xFF121212) : Colors.grey.shade50,
        appBar: _buildAppBar(context, isDark, primaryColor),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Snooze status
              _buildSnoozeSection(isDark),

              // Title section
              _buildTitleSection(isDark),
              
              const SizedBox(height: 24),
              
              // Due date section
              _buildDueDateSection(isDark, primaryColor),
              
              const SizedBox(height: 20),
              
              // Recurrence section
              _buildRecurrenceSection(isDark, primaryColor),
              
              const SizedBox(height: 20),
              
              // Priority section
              _buildSection(
                title: 'Priority',
                icon: Icons.flag_outlined,
                child: PrioritySelector(
                  selectedPriority: _editedTask.priority,
                  onPriorityChanged: _updatePriority,
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Project section
              _buildSection(
                title: 'Project',
                icon: Icons.folder_outlined,
                child: ProjectSelectorTile(
                  selectedProjectId: _editedTask.projectId,
                  onProjectChanged: _updateProject,
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Tags section
              _buildSection(
                title: 'Tags',
                icon: Icons.label_outlined,
                child: TagsInputField(
                  tags: _editedTask.tags,
                  onTagsChanged: _updateTags,
                  suggestions: _getExistingTags(),
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Duration section
              _buildSection(
                title: 'Estimated Duration',
                icon: Icons.timer_outlined,
                child: DurationPicker(
                  selectedDuration: _editedTask.estimatedDuration,
                  onDurationChanged: _updateDuration,
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Notes section
              _buildNotesSection(isDark),
              
              const SizedBox(height: 20),
              
              // Subtasks section
              _buildSection(
                title: '',
                icon: Icons.checklist,
                showHeader: false,
                child: SubtasksSection(
                  subtasks: _subtasks,
                  parentTaskId: widget.task.id,
                  onSubtaskAdded: _onSubtaskAdded,
                  onSubtaskUpdated: _onSubtaskUpdated,
                  onSubtaskDeleted: _onSubtaskDeleted,
                  onReorder: _onSubtasksReordered,
                ),
              ),
              
              const SizedBox(height: 24),
              
              const SizedBox(height: 100),
            ],
          ),
        ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context, bool isDark, Color primaryColor) {
    return AppBar(
      backgroundColor: isDark ? const Color(0xFF1E1E1E) : Colors.white,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.pop(context),
      ),
      title: _editedTask.isCompleted
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle,
                    color: Color(0xFF22C55E),
                    size: 16,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Completed',
                    style: TextStyle(
                      color: Color(0xFF22C55E),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            )
          : null,
      actions: [
        // Snooze action
        if (!_editedTask.isCompleted)
          IconButton(
            icon: const Icon(Icons.snooze_rounded),
            tooltip: 'Snooze',
            onPressed: _showSnoozeOptions,
          ),
        
        // Reschedule action
        if (!_editedTask.isCompleted)
          IconButton(
            icon: const Icon(Icons.edit_calendar_outlined),
            tooltip: 'Reschedule',
            onPressed: () => showRescheduleBottomSheet(context, _editedTask),
          ),
          
        // Actions menu
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          tooltip: 'More actions',
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 4,
          onSelected: (value) => _handleMenuAction(value),
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'duplicate',
              child: Row(
                children: [
                  Icon(Icons.copy_outlined, size: 20),
                  SizedBox(width: 12),
                  Text('Duplicate'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'share',
              child: Row(
                children: [
                  Icon(Icons.share_outlined, size: 20),
                  SizedBox(width: 12),
                  Text('Share'),
                ],
              ),
            ),
            const PopupMenuDivider(),
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  const SizedBox(width: 12),
                  Text('Delete', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTitleSection(bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Completion checkbox
        GestureDetector(
          onTap: _toggleComplete,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 28,
            height: 28,
            margin: const EdgeInsets.only(top: 4),
            decoration: BoxDecoration(
              color: _editedTask.isCompleted
                  ? const Color(0xFF22C55E)
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: Border.all(
                color: _editedTask.isCompleted
                    ? const Color(0xFF22C55E)
                    : isDark
                        ? Colors.white38
                        : Colors.grey.shade400,
                width: 2,
              ),
            ),
            child: _editedTask.isCompleted
                ? const Icon(
                    Icons.check,
                    size: 18,
                    color: Colors.white,
                  )
                : null,
          ),
        ),
        const SizedBox(width: 16),
        
        // Title field
        Expanded(
          child: AnimatedBuilder(
            animation: _titleController,
            builder: (context, child) {
              final textStyle = TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: _editedTask.isCompleted
                    ? (isDark ? Colors.white54 : Colors.grey.shade500)
                    : (isDark ? Colors.white : Colors.black87),
                decoration: null, // Handled by AnimatedStrikethrough
              );

              return AnimatedStrikethrough(
                isCompleted: _editedTask.isCompleted,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
                text: _titleController.text,
                textStyle: textStyle,
                child: TextField(
                  controller: _titleController,
                  style: textStyle,
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: 'Task title',
                    contentPadding: EdgeInsets.zero,
                  ),
                  maxLines: null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDueDateSection(bool isDark, Color primaryColor) {
    final hasDueDate = _editedTask.dueDate != null;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        children: [
          // Main due date row
          InkWell(
            onTap: _selectDueDate,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    color: hasDueDate
                        ? (_editedTask.isOverdue ? Colors.red : primaryColor)
                        : Colors.grey,
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasDueDate
                              ? DateTimeFormatter.formatDate(_editedTask.dueDate!)
                              : 'Set due date',
                          style: TextStyle(
                            color: hasDueDate
                                ? (_editedTask.isOverdue
                                    ? Colors.red
                                    : (isDark ? Colors.white : Colors.black87))
                                : Colors.grey,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (_editedTask.dueTime != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            DateTimeFormatter.formatTime(_editedTask.dueTime!),
                            style: TextStyle(
                              color: isDark ? Colors.white54 : Colors.grey.shade600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (hasDueDate)
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _clearDueDate,
                      color: Colors.grey,
                    ),
                ],
              ),
            ),
          ),
          
          // Quick date options
          if (!hasDueDate) ...[
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _QuickDateChip(
                    label: 'Today',
                    icon: Icons.today,
                    onTap: () {
                      setState(() {
                        _editedTask = _editedTask.copyWith(dueDate: DateTime.now());
                        _isDirty = true;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _QuickDateChip(
                    label: 'Tomorrow',
                    icon: Icons.upcoming,
                    onTap: () {
                      setState(() {
                        _editedTask = _editedTask.copyWith(
                          dueDate: DateTime.now().add(const Duration(days: 1)),
                        );
                        _isDirty = true;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  _QuickDateChip(
                    label: 'Next Week',
                    icon: Icons.date_range,
                    onTap: () {
                      setState(() {
                        _editedTask = _editedTask.copyWith(
                          dueDate: DateTime.now().add(const Duration(days: 7)),
                        );
                        _isDirty = true;
                      });
                    },
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNotesSection(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Row(
              children: [
                Icon(
                  Icons.notes_rounded,
                  color: Theme.of(context).primaryColor,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  'Notes',
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              controller: _notesController,
              maxLines: null,
              minLines: 3,
              style: TextStyle(
                color: isDark ? Colors.white70 : Colors.black87,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                hintText: 'Add notes...',
                hintStyle: TextStyle(
                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                ),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required Widget child,
    bool showHeader = true,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            Row(
              children: [
                Icon(
                  icon,
                  color: Theme.of(context).primaryColor,
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }

  Widget _buildRecurrenceSection(bool isDark, Color primaryColor) {
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: RecurrenceTile(
          pattern: _editedTask.recurringPattern,
          onTap: () => _showRecurrencePicker(),
          onClear: () => _clearRecurrence(),
        ),
      ),
    );
  }

  Future<void> _showRecurrencePicker() async {
    developer.log(
      'Opening picker with pattern: ${_editedTask.recurringPattern?.toHumanReadable() ?? "none"}',
      name: 'TaskDetailsScreen',
    );
    
    final result = await GoogleRecurrencePicker.show(
      context,
      initialPattern: _editedTask.recurringPattern,
      startDate: _editedTask.dueDate ?? DateTime.now(),
    );

    if (result != null) {
      final pattern = result['pattern'] as RecurringPattern?;
      
      setState(() {
        _editedTask = _editedTask.copyWith(
          recurringPattern: pattern,
          dueDate: result['startDate'] as DateTime? ?? _editedTask.dueDate,
          dueTime: result['time'] as TimeOfDay? ?? _editedTask.dueTime,
        );
        _isDirty = true;
      });
      
      developer.log(
        'Updated _editedTask with pattern: ${_editedTask.recurringPattern?.toHumanReadable()}',
        name: 'TaskDetailsScreen',
      );
      
      // Immediately save the task so recurrence is persisted
      await _saveRecurrenceChange();
    }
  }
  
  /// Save just the recurrence change immediately (don't wait for dispose)
  Future<void> _saveRecurrenceChange() async {
    try {
      await ref.read(taskListProvider).updateTask(_editedTask);
      developer.log(
        'Recurrence saved immediately: ${_editedTask.recurringPattern?.toHumanReadable()}',
        name: 'TaskDetailsScreen',
      );
    } catch (e) {
      developer.log('Failed to save recurrence change', error: e);
    }
  }

  void _clearRecurrence() {
    setState(() {
      // Create a new Task without recurringPattern
      _editedTask = Task(
        id: _editedTask.id,
        title: _editedTask.title,
        description: _editedTask.description,
        createdAt: _editedTask.createdAt,
        dueDate: _editedTask.dueDate,
        dueTime: _editedTask.dueTime,
        priority: _editedTask.priority,
        status: _editedTask.status,
        tags: _editedTask.tags,
        estimatedDuration: _editedTask.estimatedDuration,
        recurringPattern: null,
        parentTaskId: _editedTask.parentTaskId,
        sortOrder: _editedTask.sortOrder,
        completedAt: _editedTask.completedAt,
        sourceText: _editedTask.sourceText,
        projectId: _editedTask.projectId,
        seriesId: null,
        seriesCompletionCount: 0,
        originalTaskId: null,
      );
      _saveTask();
    });
  }


}

class _QuickDateChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _QuickDateChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: primaryColor.withValues(alpha: isDark ? 0.2 : 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: primaryColor),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: primaryColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
