/// Task Item Widget
///
/// Displays a single task with checkbox, title, due date, priority, and swipe actions.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';
import '../../models/project.dart';
import '../../providers/project_provider.dart';
import 'home_theme.dart';
import '../../utils/date_time_formatter.dart';
import '../../widgets/search/highlight_text.dart';
import '../../widgets/recurrence_icon.dart';
import '../../widgets/animations/animated_strikethrough.dart';
import '../../widgets/project_icon_display.dart';
import '../../utils/accessibility_utils.dart';
import '../../services/snooze/snooze_service.dart';

/// A single task item in the task list
class TaskItem extends ConsumerStatefulWidget {
  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onDelete;
  final VoidCallback? onTap;
  final String? highlightQuery;
  final String? completedTime;
  final bool isFlat;

  const TaskItem({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onDelete,
    this.onTap,
    this.highlightQuery,
    this.completedTime,
    this.isFlat = false,
  });

  @override
  ConsumerState<TaskItem> createState() => _TaskItemState();
}

class _TaskItemState extends ConsumerState<TaskItem> with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;
  
  // Checkbox pulse controller
  late AnimationController _checkboxController;
  late Animation<double> _checkboxScaleAnimation;
  
  // Completion animation controllers
  late AnimationController _completionController;
  late Animation<double> _fadeOutAnimation;
  late Animation<Offset> _slideOutAnimation;
  late Animation<double> _heightAnimation;
  
  double _dragProgress = 0.0;
  bool _isAnimatingCompletion = false;

  @override
  void initState() {
    super.initState();
    // Card press scale
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _scaleController, curve: Curves.easeInOut),
    );

    // Checkbox pulse
    _checkboxController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _checkboxScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.2), weight: 50),
      TweenSequenceItem(tween: Tween(begin: 1.2, end: 1.0), weight: 50),
    ]).animate(CurvedAnimation(parent: _checkboxController, curve: Curves.easeInOut));
    
    // Completion animation (600ms total)
    _completionController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    
    // Phase 3-4: Fade + Slide (200-500ms)
    _fadeOutAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _completionController,
      curve: const Interval(0.33, 0.83, curve: Curves.easeInOut),
    ));
    
    _slideOutAnimation = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-1.0, 0.0),
    ).animate(CurvedAnimation(
      parent: _completionController,
      curve: const Interval(0.33, 0.83, curve: Curves.easeInOut),
    ));
    
    // Phase 5: Height collapse (300-600ms)
    _heightAnimation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: _completionController,
      curve: const Interval(0.5, 1.0, curve: Curves.easeInOut),
    ));
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _checkboxController.dispose();
    _completionController.dispose();
    super.dispose();
  }

  void _onToggleWithFeedback() async {
    if (_isAnimatingCompletion) return; // Prevent double-tap during animation
    
    HapticFeedback.mediumImpact();
    
    // Phase 1: Checkbox bounce
    _checkboxController.forward(from: 0.0);
    
    if (!widget.task.isCompleted) {
      // Starting completion animation
      setState(() => _isAnimatingCompletion = true);
      
      // Start completion sequence (Phase 2-5: strikethrough happens automatically)
      await _completionController.forward();
      
      // After animation completes, notify parent to update data
      if (mounted) {
        widget.onToggle();
      }
    } else {
      // Uncompleting - no animation, just toggle immediately
      widget.onToggle();
    }
  }

  @override
  Widget build(BuildContext context) {
    // RepaintBoundary isolates this widget's repaints for better scroll performance
    return RepaintBoundary(
      child: SizeTransition(
        sizeFactor: _heightAnimation,
        child: SlideTransition(
          position: _slideOutAnimation,
          child: FadeTransition(
            opacity: _fadeOutAnimation,
            child: Container(
              margin: EdgeInsets.only(bottom: widget.isFlat ? 0 : HomeSpacing.lg),
              child: ScaleTransition(
                scale: _scaleAnimation,
                child: Dismissible(
            key: Key(widget.task.id),
            direction: DismissDirection.horizontal,
            dismissThresholds: const {
              DismissDirection.startToEnd: 0.4,
              DismissDirection.endToStart: 0.4,
            },
            movementDuration: const Duration(milliseconds: 400),
            onUpdate: (details) {
              setState(() {
                _dragProgress = details.progress;
              });
            },
            confirmDismiss: (direction) async {
              if (direction == DismissDirection.endToStart) {
                // Delete - ask for confirmation
                HapticFeedback.mediumImpact();
                return await _showDeleteConfirmation(context);
              } else {
                // Complete - just toggle
                _onToggleWithFeedback();
                return false; // Don't dismiss, just toggle
              }
            },
            onDismissed: (direction) {
              if (direction == DismissDirection.endToStart) {
                HapticFeedback.heavyImpact();
                widget.onDelete();
              }
            },
            background: _buildSwipeBackground(
              context,
              isDelete: false,
              alignment: Alignment.centerLeft,
            ),
            secondaryBackground: _buildSwipeBackground(
              context,
              isDelete: true,
              alignment: Alignment.centerRight,
            ),
            child: _buildContent(context),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSwipeBackground(
    BuildContext context, {
    required bool isDelete,
    required Alignment alignment,
  }) {
    final color = isDelete ? HomeColors.error : HomeColors.success;
    final darkColor = isDelete 
        ? const Color(0xFFC81E1E) 
        : const Color(0xFF059669);
    
    // Dynamic animations based on swipe progress
    // Fade in quickly for "Fade in behind task" effect
    final opacity = (_dragProgress * 5).clamp(0.0, 1.0);
    // Scale up as you pull
    final scale = 0.5 + (_dragProgress * 0.7).clamp(0.0, 0.7); // 0.5 -> 1.2
    
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: isDelete ? Alignment.centerRight : Alignment.centerLeft,
          end: isDelete ? Alignment.centerLeft : Alignment.centerRight,
          colors: [color, darkColor],
        ),
        borderRadius: HomeRadius.taskItem,
      ),
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: HomeSpacing.xl),
      child: Opacity(
        opacity: opacity,
        child: Transform.scale(
          scale: scale,
          child: Icon(
            isDelete ? Icons.delete_outline_rounded : Icons.check_rounded,
            color: Colors.white,
            size: 32,
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    // Get project color
    final projectMap = ref.watch(projectMapProvider);
    final project = widget.task.projectId != null ? projectMap[widget.task.projectId] : null;
    final projectColor = project?.color;

    // Build semantic label for screen readers
    final semanticLabel = _buildSemanticLabel(project?.name);

    return Semantics(
      label: semanticLabel,
      hint: 'Double tap to view details',
      button: true,
      enabled: true,
      child: AnimatedContainer(
      duration: HomeDurations.fast,
      decoration: BoxDecoration(
        color: widget.isFlat ? Colors.transparent : HomeColors.surface(context),
        borderRadius: widget.isFlat ? BorderRadius.zero : HomeRadius.taskItem,
        boxShadow: widget.isFlat ? null : HomeShadows.card(context),
        border: widget.isFlat 
            ? Border(
                bottom: BorderSide(
                  color: HomeColors.border(context).withOpacity(0.5),
                  width: 1,
                ),
              )
            : (widget.task.isOverdue && !widget.task.isCompleted
                ? Border.all(color: HomeColors.error.withValues(alpha: 0.3), width: 1)
                : null),
      ),
      child: ClipRRect(
        borderRadius: widget.isFlat ? BorderRadius.zero : HomeRadius.taskItem,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Project Color Strip
              if (projectColor != null && !widget.task.isCompleted)
                Container(
                  width: 4,
                  color: projectColor,
                ),

              Expanded(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: widget.onTap,
                    onTapDown: (_) => _scaleController.forward(),
                    onTapUp: (_) => _scaleController.reverse(),
                    onTapCancel: () => _scaleController.reverse(),
                    onLongPress: () {
                      HapticFeedback.mediumImpact();
                      _showDeleteConfirmation(context).then((confirmed) {
                        if (confirmed) widget.onDelete();
                      });
                    },
                    borderRadius: widget.isFlat ? BorderRadius.zero : HomeRadius.taskItem,
                    splashColor: HomeColors.primary.withValues(alpha: 0.1),
                    highlightColor: HomeColors.primary.withValues(alpha: 0.05),
                    child: Padding(
                      padding: HomeSpacing.taskItemPadding,
                      child: Row(
                        children: [
                          // Checkbox
                          _buildCheckbox(context),
                          const SizedBox(width: HomeSpacing.lg),
                          
                          // Content with Opacity Animation
                          Expanded(
                            child: AnimatedOpacity(
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.easeOut,
                              opacity: widget.task.isCompleted ? 0.7 : 1.0,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Title
                                  _buildTitle(context),

                                  // Subtitle row
                                  if (_hasSubtitle || project != null) ...[
                                    const SizedBox(height: HomeSpacing.sm),
                                    _buildSubtitle(context, project),
                                  ],
                                ],
                              ),
                            ),
                          ),

                          // Priority indicator
                          if (_showPriorityBadge) ...[
                            const SizedBox(width: HomeSpacing.md),
                            _buildPriorityBadge(context),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  String _buildSemanticLabel(String? projectName) {
    final parts = <String>[widget.task.title];
    
    if (widget.task.dueDate != null) {
      parts.add('due ${DateTimeFormatter.formatTaskDateTime(widget.task.dueDate, widget.task.dueTime)}');
    }
    
    if (widget.task.priority != TaskPriority.none && widget.task.priority != TaskPriority.low) {
      parts.add('${widget.task.priority.name} priority');
    }
    
    if (projectName != null) {
      parts.add('in $projectName');
    }
    
    parts.add(widget.task.isCompleted ? 'completed' : 'not completed');
    
    return parts.join(', ');
  }

  Widget _buildCheckbox(BuildContext context) {
    final isCompleted = widget.task.isCompleted;
    final borderColor = isCompleted
        ? HomeColors.success
        : HomeColors.border(context);
    
    // ExcludeSemantics since parent Semantics handles announcement
    return ExcludeSemantics(
      child: GestureDetector(
        onTap: _onToggleWithFeedback,
        behavior: HitTestBehavior.opaque, 
        child: Container(
          // Ensure minimum 48dp touch target for accessibility
          constraints: const BoxConstraints(
            minWidth: AccessibilityUtils.minTouchTarget,
            minHeight: AccessibilityUtils.minTouchTarget,
          ),
          alignment: Alignment.center,
          child: Container(
            padding: const EdgeInsets.all(10),
        child: ScaleTransition(
          scale: _checkboxScaleAnimation,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200), 
            curve: Curves.easeInOut,
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted
                  ? HomeColors.success
                  : Colors.transparent,
              border: Border.all(
                color: isCompleted ? HomeColors.success : borderColor,
                width: 2.5,
              ),
            ),
            child: isCompleted
                ? TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.0, end: 1.0),
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.elasticOut,
                  builder: (context, value, child) {
                    return Transform.scale(
                      scale: value,
                      child: const Icon(
                        Icons.check,
                        size: 18,
                        color: Colors.white,
                      ),
                    );
                  }
                )
                : null,
          ),
        ),
        ),
      ),
    ),
    );
  }

  Widget _buildTitle(BuildContext context) {
    // Determine the text style based on state
    final textColor = widget.task.isCompleted
        ? HomeColors.textSecondary(context).withOpacity(0.7)
        : HomeColors.textPrimary(context);

    Widget textWidget;
    
    if (widget.highlightQuery != null && widget.highlightQuery!.isNotEmpty) {
      textWidget = HighlightText(
        text: widget.task.title,
        query: widget.highlightQuery!,
        style: HomeTypography.taskTitle.copyWith(
          color: textColor,
          decoration: null, // We handle strikethrough manually
        ),
        highlightStyle: HomeTypography.taskTitle.copyWith(
          color: HomeColors.primary,
          backgroundColor: HomeColors.primary.withValues(alpha: 0.2),
          fontWeight: FontWeight.bold,
        ),
      );
    } else {
      textWidget = Text(
        widget.task.title,
        style: HomeTypography.taskTitle.copyWith(
          color: textColor,
          decoration: null, // We handle strikethrough manually
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      );
    }

    // Wrap with AnimatedStrikethrough
    return AnimatedStrikethrough(
      isCompleted: widget.task.isCompleted,
      color: HomeColors.textSecondary(context),
      child: textWidget,
    );
  }

  bool get _hasSubtitle => widget.task.dueDate != null || widget.task.tags.isNotEmpty || widget.completedTime != null || widget.task.isRecurring || widget.task.isSnoozed;

  Widget _buildSubtitle(BuildContext context, Project? project) {
    // If snoozed, show ONLY snooze info (hides overdue/due date warnings)
    if (widget.task.isSnoozed) {
      return Row(
        children: [
          Icon(
            Icons.snooze_rounded,
            size: 14,
            color: HomeColors.textSecondary(context),
          ),
          const SizedBox(width: 6),
          Text(
            'Snoozed ${SnoozeService.formatSnoozeTime(widget.task.snoozedUntil!)}',
            style: HomeTypography.taskSubtitle.copyWith(
              color: HomeColors.textSecondary(context),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        // Project Name
        if (project != null && !widget.task.isCompleted) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: project.color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ProjectIconDisplay(
                  project: project,
                  size: 10,
                ),
                const SizedBox(width: 4),
                Text(
                  project.name,
                  style: TextStyle(
                    color: project.color,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: HomeSpacing.md),
        ],

        // Recurring Icon
        if (widget.task.isRecurring && !widget.task.isCompleted && widget.task.recurringPattern != null) ...[
          RecurrenceIcon(
            pattern: widget.task.recurringPattern!,
            size: 14,
            color: HomeColors.textSecondary(context).withOpacity(0.8),
          ),
          const SizedBox(width: HomeSpacing.lg),
        ],

        // Completed Time
        if (widget.completedTime != null) ...[
          Icon(
            Icons.access_time_rounded,
            size: 14,
            color: HomeColors.textSecondary(context).withOpacity(0.7),
          ),
          const SizedBox(width: 6),
          Text(
            widget.completedTime!,
            style: HomeTypography.taskSubtitle.copyWith(
              color: HomeColors.textSecondary(context).withOpacity(0.7),
              fontWeight: FontWeight.w500,
            ),
          ),
        ] else if (widget.task.dueDate != null) ...[
          // Standard Due Date logic
          Icon(
            Icons.calendar_today_rounded,
            size: 14,
            color: _getDueDateColor(context),
          ),
          const SizedBox(width: 6),
          Text(
            DateTimeFormatter.formatTaskDateTime(widget.task.dueDate, widget.task.dueTime),
            style: HomeTypography.taskSubtitle.copyWith(
              color: _getDueDateColor(context),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],

        // Tags
        if (widget.task.tags.isNotEmpty) ...[
          if (widget.task.dueDate != null || project != null || widget.completedTime != null) const SizedBox(width: HomeSpacing.lg),
          ...widget.task.tags.take(2).map((tag) => _buildTag(context, tag)),
        ],
      ],
    );
  }

  Widget _buildTag(BuildContext context, String tag) {
    return Container(
      margin: const EdgeInsets.only(right: HomeSpacing.sm),
      child: Text(
        '#$tag',
        style: HomeTypography.tagText.copyWith(
          color: widget.isFlat 
              ? HomeColors.textSecondary(context).withOpacity(0.8) 
              : HomeColors.primary,
        ),
      ),
    );
  }

  bool get _showPriorityBadge =>
      !widget.task.isCompleted &&
      widget.task.priority != TaskPriority.none;

  Widget _buildPriorityBadge(BuildContext context) {
    final color = widget.task.priorityColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: HomeRadius.badge,
      ),
      child: Text(
        widget.task.priority.name.toUpperCase(),
        style: HomeTypography.badgeText.copyWith(
          color: color,
          fontSize: 10,
        ),
      ),
    );
  }

  Color _getDueDateColor(BuildContext context) {
    if (widget.task.isCompleted) {
      return HomeColors.textSecondary(context);
    }

    final now = DateTime.now();
    final dueDate = widget.task.dueDate!;

    // Overdue
    if (dueDate.isBefore(now.subtract(const Duration(days: 1)))) {
      return HomeColors.error;
    }

    // Due today
    if (dueDate.day == now.day &&
        dueDate.month == now.month &&
        dueDate.year == now.year) {
      return HomeColors.warning; // Amber for today
    }

    return HomeColors.textSecondary(context);
  }



  Future<bool> _showDeleteConfirmation(BuildContext context) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: const Text('Delete task?'),
            content: Text('Are you sure you want to delete "${widget.task.title}"?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                style: TextButton.styleFrom(
                  foregroundColor: HomeColors.error,
                ),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
  }
}

