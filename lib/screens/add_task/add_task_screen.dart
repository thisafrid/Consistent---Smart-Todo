import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../models/task.dart';
import '../../models/project.dart';
import '../../providers/project_provider.dart';
import '../../widgets/selection_dialog.dart';

/// Full-page Add Task screen inspired by WhatTodo's approach.
/// 
/// Provides a clean, distraction-free form for detailed task creation.
/// Accessible via FAB long-press as an alternative to Quick Add sheet.
class AddTaskScreen extends ConsumerStatefulWidget {
  const AddTaskScreen({super.key});

  @override
  ConsumerState<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends ConsumerState<AddTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  
  String? _selectedProjectId;
  DateTime? _dueDate;
  TimeOfDay? _dueTime;
  TaskPriority _priority = TaskPriority.none;
  final List<String> _tags = [];
  final _tagController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final projectsAsync = ref.watch(projectListProvider);
    
    return projectsAsync.when(
      loading: () => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      error: (error, stack) => Scaffold(
        appBar: AppBar(title: const Text('Add Task')),
        body: Center(child: Text('Error loading projects: $error')),
      ),
      data: (projects) => _buildContent(context, theme, projects),
    );
  }

  Widget _buildContent(BuildContext context, ThemeData theme, List<Project> projects) {
    final selectedProject = _selectedProjectId != null
        ? projects.firstWhere(
            (p) => p.id == _selectedProjectId,
            orElse: () => projects.first,
          )
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Task'),
        elevation: 0,
        backgroundColor: theme.colorScheme.surface,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // Title Input
            Padding(
              padding: const EdgeInsets.all(16),
              child: TextFormField(
                controller: _titleController,
                autofocus: true,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: 'What needs to be done?',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                ),
                style: theme.textTheme.titleMedium,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Please enter a task title';
                  }
                  return null;
                },
              ),
            ),

            const Divider(height: 1),

            // Project Selection
            ListTile(
              leading: Icon(
                Icons.folder_outlined,
                color: selectedProject != null
                    ? selectedProject.color
                    : theme.colorScheme.onSurfaceVariant,
              ),
              title: const Text('Project'),
              subtitle: Text(
                selectedProject?.name ?? 'Inbox',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showProjectDialog(context, projects),
            ),

            // Due Date Selection
            ListTile(
              leading: Icon(
                Icons.calendar_today_outlined,
                color: _dueDate != null
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              title: const Text('Due Date'),
              subtitle: Text(
                _dueDate != null
                    ? _formatDate(_dueDate!)
                    : 'No due date',
                style: TextStyle(
                  color: _dueDate != null
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showDatePicker(context),
            ),

            if (_dueDate != null) ...[
               ListTile(
                leading: Icon(
                  Icons.access_time,
                  color: _dueTime != null
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
                title: const Text('Due Time'),
                subtitle: Text(
                  _dueTime != null ? _dueTime!.format(context) : 'No time set',
                  style: TextStyle(
                    color: _dueTime != null
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _showTimePicker(context),
              ),
            ],

            // Priority Selection
            ListTile(
              leading: Icon(
                Icons.flag_outlined,
                color: _priorityColor(_priority),
              ),
              title: const Text('Priority'),
              subtitle: Text(
                _priorityLabel(_priority),
                style: TextStyle(
                  color: _priorityColor(_priority),
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showPriorityDialog(context),
            ),

            // Tags
            ListTile(
              leading: Icon(
                Icons.label_outline,
                color: _tags.isNotEmpty
                    ? theme.colorScheme.primary
                    : theme.colorScheme.onSurfaceVariant,
              ),
              title: const Text('Tags'),
              subtitle: Text(
                _tags.isNotEmpty ? _tags.join(', ') : 'No tags',
                style: TextStyle(
                  color: _tags.isNotEmpty
                      ? theme.colorScheme.primary
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _showTagsDialog(context),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _saveTask,
        icon: const Icon(Icons.check_rounded),
        label: const Text('Save Task'),
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Future<void> _showProjectDialog(BuildContext context, List<Project> projects) async {
    final selected = await SelectionDialog.show<String>(
      context,
      title: 'Select Project',
      selectedValue: _selectedProjectId,
      options: projects.map((p) => SelectionOption(
        value: p.id,
        label: p.name,
        leading: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: p.color,
            shape: BoxShape.circle,
          ),
        ),
      )).toList(),
    );

    if (selected != null) {
      setState(() => _selectedProjectId = selected);
    }
  }

  Future<void> _showDatePicker(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
    );

    if (picked != null) {
      setState(() => _dueDate = picked);
    }
  }

  Future<void> _showPriorityDialog(BuildContext context) async {
    final selected = await SelectionDialog.show<TaskPriority>(
      context,
      title: 'Select Priority',
      selectedValue: _priority,
      options: [
        SelectionOption(
          value: TaskPriority.urgent,
          label: 'Urgent',
          leading: Icon(Icons.flag, color: Colors.red.shade400, size: 20),
        ),
        SelectionOption(
          value: TaskPriority.high,
          label: 'High',
          leading: Icon(Icons.flag, color: Colors.orange.shade400, size: 20),
        ),
        SelectionOption(
          value: TaskPriority.medium,
          label: 'Medium',
          leading: Icon(Icons.flag, color: Colors.blue.shade400, size: 20),
        ),
        SelectionOption(
          value: TaskPriority.low,
          label: 'Low',
          leading: Icon(Icons.flag, color: Colors.grey.shade400, size: 20),
        ),
        const SelectionOption(
          value: TaskPriority.none,
          label: 'None',
          leading: Icon(Icons.flag_outlined, color: Colors.grey, size: 20),
        ),
      ],
    );

    if (selected != null) {
      setState(() => _priority = selected);
    }
  }

  Future<void> _showTagsDialog(BuildContext context) async {
    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Tags'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _tagController,
                decoration: InputDecoration(
                  hintText: 'Enter tag name',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.add),
                    onPressed: () {
                      final tag = _tagController.text.trim();
                      if (tag.isNotEmpty && !_tags.contains(tag)) {
                        setDialogState(() {
                          _tags.add(tag);
                          _tagController.clear();
                        });
                      }
                    },
                  ),
                ),
                onSubmitted: (value) {
                  final tag = value.trim();
                  if (tag.isNotEmpty && !_tags.contains(tag)) {
                    setDialogState(() {
                      _tags.add(tag);
                      _tagController.clear();
                    });
                  }
                },
              ),
              const SizedBox(height: 16),
              if (_tags.isNotEmpty)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _tags.map((tag) => Chip(
                    label: Text(tag),
                    onDeleted: () {
                      setDialogState(() => _tags.remove(tag));
                    },
                  )).toList(),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );

    // Refresh main state after dialog closes
    setState(() {});
  }

  void _saveTask() {
    if (!_formKey.currentState!.validate()) return;

    final task = Task(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      projectId: _selectedProjectId,
      dueDate: _dueDate,
      dueTime: _dueTime,
      priority: _priority,
      tags: _tags,
      createdAt: DateTime.now(),
    );

    Navigator.pop(context, task);
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final dateOnly = DateTime(date.year, date.month, date.day);

    if (dateOnly == today) return 'Today';
    if (dateOnly == tomorrow) return 'Tomorrow';
    return DateFormat('MMM d, y').format(date);
  }

  Future<void> _showTimePicker(BuildContext context) async {
    final now = TimeOfDay.now();
    final picked = await showTimePicker(
      context: context,
      initialTime: _dueTime ?? now,
    );

    if (picked != null) {
      setState(() {
        _dueTime = picked;
      });
    }
  }

  Color _priorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
        return Colors.red.shade400;
      case TaskPriority.high:
        return Colors.orange.shade400;
      case TaskPriority.medium:
        return Colors.blue.shade400;
      case TaskPriority.low:
        return Colors.grey.shade400;
      case TaskPriority.none:
        return Colors.grey;
    }
  }

  String _priorityLabel(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
        return 'Urgent';
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.none:
        return 'None';
    }
  }
}
