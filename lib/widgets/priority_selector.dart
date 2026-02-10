/// Priority Selector Widget
///
/// Visual priority picker with color-coded badges for task priority selection.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/task.dart';

/// A horizontal selector for task priority levels
class PrioritySelector extends StatelessWidget {
  final TaskPriority selectedPriority;
  final ValueChanged<TaskPriority> onPriorityChanged;
  final bool showLabels;

  const PrioritySelector({
    super.key,
    required this.selectedPriority,
    required this.onPriorityChanged,
    this.showLabels = true,
  });

  @override
  Widget build(BuildContext context) {
    // Only show High, Medium, and None options
    final availablePriorities = [
      TaskPriority.high,
      TaskPriority.medium,
      TaskPriority.none,
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: availablePriorities.map((priority) {
        final isSelected = priority == selectedPriority;
        // Map legacy urgent to high for selection state check
        final effectiveSelected = selectedPriority == TaskPriority.urgent 
            ? TaskPriority.high 
            : (selectedPriority == TaskPriority.low ? TaskPriority.none : selectedPriority);
            
        return _PriorityChip(
          priority: priority,
          isSelected: priority == effectiveSelected,
          showLabel: showLabels,
          onTap: () {
            HapticFeedback.selectionClick();
            onPriorityChanged(priority);
          },
        );
      }).toList(),
    );
  }
}

class _PriorityChip extends StatefulWidget {
  final TaskPriority priority;
  final bool isSelected;
  final bool showLabel;
  final VoidCallback onTap;

  const _PriorityChip({
    required this.priority,
    required this.isSelected,
    required this.showLabel,
    required this.onTap,
  });

  @override
  State<_PriorityChip> createState() => _PriorityChipState();
}

class _PriorityChipState extends State<_PriorityChip> 
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    
    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween(begin: 1.0, end: 1.15).chain(CurveTween(curve: Curves.easeOut)),
        weight: 40,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 1.15, end: 0.95).chain(CurveTween(curve: Curves.easeInOut)),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween(begin: 0.95, end: 1.0).chain(CurveTween(curve: Curves.easeOut)),
        weight: 30,
      ),
    ]).animate(_controller);
  }

  @override
  void didUpdateWidget(_PriorityChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isSelected && widget.isSelected) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = _getPriorityColor(widget.priority);
    final label = _getPriorityLabel(widget.priority);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Semantics(
      label: '$label priority',
      selected: widget.isSelected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onTap,
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.showLabel ? 16 : 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: widget.isSelected
                      ? color.withOpacity(isDark ? 0.3 : 0.2)
                      : isDark
                          ? Colors.white.withOpacity(0.05)
                          : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.isSelected
                        ? color
                        : isDark
                            ? Colors.white.withOpacity(0.1)
                            : Colors.grey.shade300,
                    width: widget.isSelected ? 2 : 1,
                  ),
                  boxShadow: widget.isSelected
                      ? [
                          BoxShadow(
                            color: color.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Animated priority dot with pulse
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: widget.isSelected ? 14 : 12,
                      height: widget.isSelected ? 14 : 12,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        boxShadow: widget.isSelected
                            ? [
                                BoxShadow(
                                  color: color.withOpacity(0.5),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                    ),
                    if (widget.showLabel) ...[
                      const SizedBox(width: 8),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: TextStyle(
                          color: widget.isSelected
                              ? color
                              : isDark
                                  ? Colors.white70
                                  : Colors.grey.shade700,
                          fontWeight: widget.isSelected ? FontWeight.w600 : FontWeight.w500,
                          fontSize: 13,
                        ),
                        child: Text(label),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
      case TaskPriority.high:
        return const Color(0xFFE53935);
      case TaskPriority.medium:
        return const Color(0xFFF97316);
      case TaskPriority.low:
      case TaskPriority.none:
        return Colors.grey;
    }
  }

  String _getPriorityLabel(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.low:
      case TaskPriority.none:
        return 'None';
    }
  }
}

/// Compact priority badge for display (read-only)
class PriorityBadge extends StatelessWidget {
  final TaskPriority priority;
  final bool compact;

  const PriorityBadge({
    super.key,
    required this.priority,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    if (priority == TaskPriority.none || priority == TaskPriority.low) {
      return const SizedBox.shrink();
    }

    final color = _getPriorityColor(priority);
    final label = _getPriorityLabel(priority);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.3 : 0.15),
        borderRadius: BorderRadius.circular(compact ? 4 : 8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 6 : 8,
            height: compact ? 6 : 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: color,
              fontSize: compact ? 10 : 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }

  Color _getPriorityColor(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
      case TaskPriority.high:
        return const Color(0xFFE53935); // Red
      case TaskPriority.medium:
        return const Color(0xFFF97316); // Orange
      case TaskPriority.low:
      case TaskPriority.none:
        return Colors.grey;
    }
  }

  String _getPriorityLabel(TaskPriority priority) {
    switch (priority) {
      case TaskPriority.urgent:
      case TaskPriority.high:
        return 'High';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.low:
      case TaskPriority.none:
        return 'None';
    }
  }
}
