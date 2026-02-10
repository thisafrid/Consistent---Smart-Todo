/// Subtasks Section Widget
///
/// Displays and manages subtasks/checklist items for a task.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/subtask.dart';

/// Section widget for managing subtasks
class SubtasksSection extends StatefulWidget {
  final List<Subtask> subtasks;
  final String parentTaskId;
  final ValueChanged<Subtask> onSubtaskAdded;
  final ValueChanged<Subtask> onSubtaskUpdated;
  final ValueChanged<String> onSubtaskDeleted;
  final void Function(int oldIndex, int newIndex)? onReorder;

  const SubtasksSection({
    super.key,
    required this.subtasks,
    required this.parentTaskId,
    required this.onSubtaskAdded,
    required this.onSubtaskUpdated,
    required this.onSubtaskDeleted,
    this.onReorder,
  });

  @override
  State<SubtasksSection> createState() => _SubtasksSectionState();
}

class _SubtasksSectionState extends State<SubtasksSection> {
  final TextEditingController _newSubtaskController = TextEditingController();
  final FocusNode _newSubtaskFocus = FocusNode();
  bool _isAddingSubtask = false;

  @override
  void dispose() {
    _newSubtaskController.dispose();
    _newSubtaskFocus.dispose();
    super.dispose();
  }

  int get _completedCount => widget.subtasks.where((s) => s.isCompleted).length;
  int get _totalCount => widget.subtasks.length;

  void _addSubtask() {
    final title = _newSubtaskController.text.trim();
    if (title.isEmpty) return;

    HapticFeedback.selectionClick();
    
    final subtask = Subtask.create(
      title: title,
      parentTaskId: widget.parentTaskId,
      sortOrder: widget.subtasks.length,
    );
    
    widget.onSubtaskAdded(subtask);
    _newSubtaskController.clear();
    
    // Keep focus for adding more
    _newSubtaskFocus.requestFocus();
  }

  void _toggleSubtask(Subtask subtask) {
    HapticFeedback.selectionClick();
    
    final updated = subtask.isCompleted 
        ? subtask.uncomplete() 
        : subtask.complete();
    widget.onSubtaskUpdated(updated);
  }

  void _deleteSubtask(String id) {
    HapticFeedback.mediumImpact();
    widget.onSubtaskDeleted(id);
  }

  void _onReorder(int oldIndex, int newIndex) {
    HapticFeedback.selectionClick();
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }
    widget.onReorder?.call(oldIndex, newIndex);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header with progress
        Row(
          children: [
            Icon(
              Icons.checklist_rounded,
              color: primaryColor,
              size: 22,
            ),
            const SizedBox(width: 10),
            Text(
              'Subtasks',
              style: TextStyle(
                color: isDark ? Colors.white : Colors.black87,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (_totalCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: primaryColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$_completedCount/$_totalCount',
                  style: TextStyle(
                    color: primaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
            const Spacer(),
            // Add button
            if (!_isAddingSubtask)
              IconButton(
                onPressed: () {
                  setState(() {
                    _isAddingSubtask = true;
                  });
                  Future.delayed(const Duration(milliseconds: 100), () {
                    _newSubtaskFocus.requestFocus();
                  });
                },
                icon: Icon(
                  Icons.add_circle_outline,
                  color: primaryColor,
                ),
                tooltip: 'Add subtask',
              ),
          ],
        ),
        
        // Progress bar
        if (_totalCount > 0) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _totalCount > 0 ? _completedCount / _totalCount : 0,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.grey.shade200,
              valueColor: AlwaysStoppedAnimation(primaryColor),
              minHeight: 4,
            ),
          ),
        ],
        
        const SizedBox(height: 12),
        
        // Subtask list with reorder
        if (_totalCount > 0)
          ReorderableListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            buildDefaultDragHandles: false,
            itemCount: widget.subtasks.length,
            onReorder: _onReorder,
            proxyDecorator: (child, index, animation) {
              return AnimatedBuilder(
                animation: animation,
                builder: (context, child) {
                  return Material(
                    elevation: animation.value * 4,
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: child,
                  );
                },
                child: child,
              );
            },
            itemBuilder: (context, index) {
              final subtask = widget.subtasks[index];
              return _SubtaskItem(
                key: Key(subtask.id),
                index: index,
                subtask: subtask,
                onToggle: () => _toggleSubtask(subtask),
                onDelete: () => _deleteSubtask(subtask.id),
              );
            },
          ),
        
        // Add subtask input
        if (_isAddingSubtask) ...[
          const SizedBox(height: 8),
          _AddSubtaskInput(
            controller: _newSubtaskController,
            focusNode: _newSubtaskFocus,
            onSubmit: _addSubtask,
            onCancel: () {
              setState(() {
                _isAddingSubtask = false;
              });
              _newSubtaskController.clear();
            },
          ),
        ],
        
        // Empty state
        if (_totalCount == 0 && !_isAddingSubtask)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: Text(
                'No subtasks yet',
                style: TextStyle(
                  color: isDark ? Colors.white54 : Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SubtaskItem extends StatelessWidget {
  final int index;
  final Subtask subtask;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _SubtaskItem({
    super.key,
    required this.index,
    required this.subtask,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Dismissible(
      key: Key('dismissible_${subtask.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      onDismissed: (_) => onDelete(),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.05)
              : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            // Drag handle
            ReorderableDragStartListener(
              index: index,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, right: 4),
                child: Icon(
                  Icons.drag_indicator,
                  color: isDark ? Colors.white38 : Colors.grey.shade400,
                  size: 20,
                ),
              ),
            ),
            
            // Main content
            Expanded(
              child: InkWell(
                onTap: onToggle,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                  child: Row(
                    children: [
                      // Checkbox
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: subtask.isCompleted
                              ? const Color(0xFF22C55E)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: subtask.isCompleted
                                ? const Color(0xFF22C55E)
                                : isDark
                                    ? Colors.white38
                                    : Colors.grey.shade400,
                            width: 2,
                          ),
                        ),
                        child: subtask.isCompleted
                            ? const Icon(
                                Icons.check,
                                size: 16,
                                color: Colors.white,
                              )
                            : null,
                      ),
                      const SizedBox(width: 12),
                      
                      // Title
                      Expanded(
                        child: Text(
                          subtask.title,
                          style: TextStyle(
                            color: subtask.isCompleted
                                ? (isDark ? Colors.white54 : Colors.grey.shade500)
                                : (isDark ? Colors.white : Colors.black87),
                            fontSize: 14,
                            decoration: subtask.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddSubtaskInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final VoidCallback onSubmit;
  final VoidCallback onCancel;

  const _AddSubtaskInput({
    required this.controller,
    required this.focusNode,
    required this.onSubmit,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = Theme.of(context).primaryColor;
    
    return Container(
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: primaryColor.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(
            Icons.add_circle_outline,
            color: primaryColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              decoration: const InputDecoration(
                hintText: 'Add a subtask...',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => onSubmit(),
            ),
          ),
          IconButton(
            onPressed: onCancel,
            icon: const Icon(Icons.close, size: 20),
            color: Colors.grey,
          ),
        ],
      ),
    );
  }
}
